'use strict';

// Loaded by herdr-radar's daemon (render_hook in its config), and does two things
// to the list of spaces:
//
//   $row_<state>   an icon and the space's name as one piece: a stack at the top
//                  level, and below that the icon of the agent in it, or a
//                  terminal when there is none. It has a branch in front when
//                  its project has a "parent" (projects/<name>.json).
//                  The space is also kept right below that parent, with a
//                  shell last. One piece,
//                  because herdr puts a dot between cells, which would come
//                  between the branch and the icon; one token per state, because
//                  a cell has one colour.
//
// herdr nests worktrees under their repo by itself, and those are left to it; this
// is for spaces that belong together without sharing a repo. Nothing is renamed:
// the row in config.toml draws these instead of the space's own name.
//
// workspace() is only here because radar calls it at startup, which starts the rest.

const fs = require('node:fs');
const net = require('node:net');
const os = require('node:os');
const path = require('node:path');

const CONFIG = path.join(os.homedir(), '.config/herdr');
const SOCKET = process.env.HERDR_SOCKET_PATH || path.join(CONFIG, 'herdr.sock');
const EVERY_MS = 1000;
const STATES = ['blocked', 'working', 'done', 'idle', 'none'];

// from SethensSuperCode: stack for a space at the top level, and terminal for one below
// it that has no agent. Not a folder, because these groups do not collapse.
const STACK = '\uf048';
const TERMINAL = '\uf035';

// herdr trims leading blanks, but not after a zero-width space
const INDENT = '\u200b  ';

let timer;
let busy = false;

// One request to herdr: its result, or null when that fails for whatever reason.
function call(method, params = {}) {
  return new Promise((resolve) => {
    const socket = net.connect({ path: SOCKET });
    let body = '';
    // or a character split over two chunks comes out garbled
    socket.setEncoding('utf8');

    const finish = (value) => {
      socket.destroy();
      resolve(value);
    };

    socket.setTimeout(4000, () => finish(null));
    socket.on('error', () => finish(null));
    socket.on('close', () => resolve(null));
    socket.on('connect', () => socket.write(`${JSON.stringify({ id: 'radar-hook', method, params })}\n`));
    socket.on('data', (chunk) => {
      body += chunk;
      if (!body.includes('\n')) return;

      try {
        finish(JSON.parse(body.slice(0, body.indexOf('\n'))).result ?? null);
      } catch {
        finish(null);
      }
    });
  });
}

// the state radar gives the space, from the name of the mark it publishes
function stateOf(tokens) {
  const name = Object.keys(tokens).find((key) => /^space_(blocked|working|done|idle|unknown|none)/.test(key));
  const state = name?.split('_')[1];

  return STATES.includes(state) ? state : 'none';
}

// radar publishes these with the agent's name attached
function icons(tokens) {
  return Object.keys(tokens)
    .filter((name) => name.startsWith('space_logo_'))
    .flatMap((name) => tokens[name].split(' '))
    // an icon is a word outside ASCII; the rest is the agent's name
    .filter((word) => word && !/^[\x21-\x7e]/.test(word))
    .join(' ');
}

// label of a space -> label of the space it goes under
function readParents() {
  const directory = path.join(CONFIG, 'projects');
  const projects = new Map();
  let files = [];

  try {
    files = fs.readdirSync(directory);
  } catch {
    // no projects: the spaces still need their names
  }

  for (const file of files) {
    if (!file.endsWith('.json')) continue;

    try {
      const name = path.basename(file, '.json');
      const { label = name, parent } = JSON.parse(fs.readFileSync(path.join(directory, file), 'utf8'));
      projects.set(name, { label, parent });
    } catch {
      // being edited, or broken: herdr-project reports that when it is opened
    }
  }

  const parents = new Map();
  for (const { label, parent } of projects.values()) {
    if (parent) parents.set(label, projects.get(parent)?.label ?? parent);
  }

  return parents;
}

function isShell({ label }) {
  return label === 'shell' || label.endsWith('-shell');
}

// Every space in the order it should have, each with its branch.
function arrange(spaces, parents) {
  const byLabel = new Map(spaces.map((space) => [space.label, space]));
  const children = new Map();
  const nested = new Set();

  for (const space of spaces) {
    // a linked worktree already has a place, which herdr will not let go of
    if (space.worktree?.is_linked_worktree) continue;

    const parent = byLabel.get(parents.get(space.label));
    // one level: a parent that is itself nested does not count
    if (!parent || parent === space || parents.has(parent.label)) continue;

    // herdr draws a repo's worktrees right below it wherever they are in the list,
    // so directly after the repo is below all of them
    const repo = parent.worktree?.is_linked_worktree ? parent.worktree.repo_key : null;
    const main = repo && spaces.find(({ worktree }) => worktree?.repo_key === repo && !worktree.is_linked_worktree);
    const anchor = main || parent;
    // the same one level: a nested anchor draws no children, and would lose this one
    if (parents.has(anchor.label)) continue;

    children.set(anchor, [...(children.get(anchor) ?? []), space]);
    nested.add(space);
  }

  // the shell goes last in its group, whenever it was opened. The rest stay in order
  for (const [anchor, group] of children) {
    children.set(anchor, [...group.filter((space) => !isShell(space)), ...group.filter(isShell)]);
  }

  const rows = [];

  for (const space of spaces) {
    if (nested.has(space)) continue;

    rows.push({ space, branch: '', name: space.label });

    (children.get(space) ?? []).forEach((child, index, all) => {
      const branch = `${INDENT}${index === all.length - 1 ? '└─' : '├─'} `;
      // labels have to be unique, so two projects can each have a <parent>-lazygit
      const prefix = `${parents.get(child.label)}-`;
      const name = child.label.startsWith(prefix) ? child.label.slice(prefix.length) : child.label;

      rows.push({ space: child, branch, name });
    });
  }

  return rows;
}

async function sync() {
  const spaces = (await call('workspace.list'))?.workspaces;
  if (!spaces) return;

  const rows = arrange(spaces, readParents());
  const order = rows.map(({ space }) => space.workspace_id);

  if (order.some((id, index) => id !== spaces[index].workspace_id)) {
    await call('workspace.move_block', { workspace_ids: order });
  }

  for (const { space, branch, name } of rows) {
    const { workspace_id, tokens = {} } = space;
    const state = stateOf(tokens);
    const top = !branch && !space.worktree?.is_linked_worktree;
    const icon = top ? STACK : icons(tokens) || TERMINAL;
    const want = {};
    for (const other of STATES) want[`row_${other}`] = other === state ? `${branch}${icon} ${name}` : null;

    const changed = Object.entries(want).filter(([name, value]) => value !== (tokens[name] ?? null));
    if (changed.length === 0) continue;

    await call('workspace.report_metadata', {
      workspace_id,
      source: 'radar-hook',
      tokens: Object.fromEntries(changed),
    });
  }
}

async function tick() {
  if (busy) return;
  busy = true;

  try {
    await sync();
  } catch {
    // left to escape, it would take radar's daemon down
  } finally {
    busy = false;
  }
}

module.exports = {
  workspace(label) {
    timer ??= setInterval(tick, EVERY_MS).unref();

    return label;
  },
};
