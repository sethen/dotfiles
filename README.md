# Sethen's Dotfiles

> One Fish-powered installer that bootstraps a complete development environment on macOS, CachyOS (Arch/Hyprland), and Ubuntu.

These are my personal dotfiles. They take a bare machine and turn it into a fully configured development environment: shell, prompt, terminal, editor, language toolchains, and desktop apps. Everything is driven by a single `run.fish` entry point that detects your OS and runs the right steps. Take and use anything you want.

## Table of Contents

- [Highlights](#highlights)
- [Supported Platforms](#supported-platforms)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [How It Works](#how-it-works)
- [What Gets Installed](#what-gets-installed)
- [Configuration Tour](#configuration-tour)
- [Symlink Map](#symlink-map)
- [Desktop Environment (CachyOS/Hyprland)](#desktop-environment-cachyoshyprland)
- [Custom Fish Functions](#custom-fish-functions)
- [Environment Variables](#environment-variables)
- [Advanced Usage](#advanced-usage)
- [Customization](#customization)
- [Project Structure](#project-structure)
- [Troubleshooting](#troubleshooting)

## Highlights

- **One installer, three operating systems.** A single `fish run.fish` detects macOS, CachyOS (Arch/Hyprland), or Ubuntu and runs the matching scripts. Shared steps live in `os/common`; platform-specific steps live under `os/darwin`, `os/cachyos`, and `os/ubuntu`.
- **Phase-based and idempotent.** Setup runs in `pre`, `main`, and `post` phases. Re-running is safe: a correct symlink is left alone, a real file or directory in the way is moved to `<name>.backup-<timestamp>` first, and installers check before reinstalling.
- **One toolchain manager.** Almost every CLI tool and language runtime is listed in `mise/mise.toml` and installed by [mise](https://mise.jdx.dev), so every machine gets the same set. Most are `latest`, so versions depend on when a machine last ran with `--update`.
- **Catppuccin Mocha everywhere.** Kitty, Starship, Neovim, Yazi, and Opencode all share the same palette.
- **A custom Nerd Font.** `SethensSuperCode.ttf` carries the icon glyphs used across the terminal, prompt, and editor.
- **Interactive or hands-off.** Run the whole thing automatically, or use `--launcher` to pick individual steps from a filterable menu.

## Supported Platforms

| Platform | Base requirement |
|----------|------------------|
| **macOS (Darwin)** | A working macOS install. Homebrew is installed for you if missing. |
| **CachyOS (Hyprland)** | A CachyOS install with the Hyprland desktop (Noctalia shell). |
| **Ubuntu** | Ubuntu 24.10+ with an internet connection. |

## Prerequisites

| Requirement | Installation |
|------------|--------------|
| **Fish Shell** | Arch: `sudo pacman -S fish` <br> macOS: `brew install fish` <br> Ubuntu: `sudo apt install fish` |
| **Git** | Usually pre-installed; otherwise use your package manager. |

## Quick Start

```bash
# 1. Clone the repository
git clone <your-repo-url> ~/Developer/dotfiles
cd ~/Developer/dotfiles

# 2. Set your git identity (required for commits)
git config user.name "Your Name"
git config user.email "your.email@example.com"

# 3. Run the setup
fish run.fish              # Full automated setup
fish run.fish --launcher   # Interactive menu (pick individual steps)
```

Flags can be combined:

| Flag | Effect |
|------|--------|
| `-l`, `--launcher` | Open the interactive `gum` menu instead of running everything. |
| `-u`, `--update` | Run an update pass: the system package manager plus `mise upgrade`. That means `brew update && brew upgrade` on macOS and `apt-get update && apt-get upgrade` on Ubuntu, and `yay -Syu --noconfirm` on CachyOS, all followed by `mise upgrade`. Without it, tools are only installed when missing, never bumped. |
| `-r`, `--reboot` | Reboot after setup completes. |

## How It Works

### Entry point: `run.fish`

`run.fish` is the single entry point. It:

1. **Detects the OS** and sets `SYSTEM_OS` to `darwin`, `cachyos`, or `ubuntu`. macOS and Ubuntu come from `uname`; CachyOS is recognized by `ID=cachyos` in `/etc/os-release`.
2. **Sets global paths** (`DOTFILES_DIRECTORY`, `HOME_CONFIG_DIRECTORY`, and friends).
3. **Loads Fish functions** by adding every `os/<platform>` and `os/common` subdirectory to `fish_function_path`, so each `install-*` / `symlink-*` / helper function becomes callable.
4. **Runs the phases** for your platform.

### Setup phases

The installer is organized into three phases so that prerequisites are always in place before the things that depend on them:

```
run.fish
├── Pre Phase (os/common/pre, os/<platform>/pre)
│   ├── Switch the login shell to fish
│   ├── Create directories (~/.config, ~/Developer, ~/.config/mise, ...)
│   ├── Symlink every config file/directory into place
│   ├── Install mise (curl) and add it to PATH for the run
│   ├── mise self-update → only a self-managed mise
│   ├── mise install   → installs all tools from mise/mise.toml
│   ├── mise upgrade   → only with --update; bumps `latest` specs to newest
│   ├── verify-mise-tools → fails loudly if a requested tool never installed
│   ├── Install herdr agent integrations (claude, opencode)
│   └── Authenticate with GitHub (ssh key check, else `gh auth login`)
├── Main Phase (os/common/main, os/<platform>/main)
│   ├── Install OS packages (brew / pacman / apt / snap / flatpak)
│   ├── Install typescript and its language server (via bun)
│   └── Clone repositories (dotfiles, wallpapers)
└── Post Phase (os/common/post)
    └── Final configuration
```

Why this shape? The phase split keeps ordering correct (mise exists before `mise install`, configs are symlinked before tools read them), and the `common` vs per-platform split means a tool only needs documenting once while platform quirks stay isolated.

## What Gets Installed

### Development tools (via mise)

`mise/mise.toml` is the source of truth for tool versions. `mise install` reads it and installs everything below.

Note that `mise install` is not an upgrade: a tool that is already installed satisfies a `latest` spec indefinitely, so re-running setup will never move it forward. Pass `-u` / `--update` (or run `mise upgrade` yourself) to bump versions. `mise outdated` shows what is behind.

`mise self-update` runs before anything installs through mise, but only when mise lives under `$HOME`. This is not cosmetic: mise's tool registry is compiled into the mise binary, so a mise older than a tool's registry entry cannot resolve that tool by name and `mise install` fails identically on every run. A mise from a system package manager is built with self-update compiled out and only prints errors when asked, so those installs move with the platform upgrade instead. `verify-mise-tools` runs after the install pass and reports anything in `mise.toml` that never landed, since `mise install` exits 0 even when a tool is missing.

**Languages & runtimes**

| Tool | Description |
|------|-------------|
| bun | JavaScript/TypeScript runtime |
| node | Node.js (LTS) |
| python | Python |
| ruby | Ruby (uses precompiled binaries; `compile = false`) |
| go | Go toolchain |
| rust | Rust toolchain with cargo |
| java | Java JDK |
| dotnet | .NET SDK |
| zig | Zig compiler |
| clojure | Clojure |
| erlang | Erlang/OTP |

**Build & parsing**

| Tool | Description |
|------|-------------|
| cmake | Cross-platform build system |
| colima | Docker engine in a lightweight VM (macOS only) |
| tree-sitter | Incremental parser toolkit |

**Containers & infrastructure**

| Tool | Description |
|------|-------------|
| docker-cli | Docker CLI |
| docker-compose | Docker Compose |
| doppler | Secrets CLI, needs `doppler login` once |
| kubectl | Kubernetes CLI |
| terraform | Infrastructure as code |

**CLI utilities**

| Tool | Description |
|------|-------------|
| fd | Fast file finder |
| fzf | Fuzzy finder |
| ripgrep | Fast line-oriented search |
| mkcert | Locally trusted HTTPS certificates |
| jq | JSON processor (required by `herdr-start`, `herdr-project` and the other `herdr-*` functions) |
| gum | Pretty interactive shell scripts |
| starship | Shell prompt |
| yazi | Terminal file manager |
| neovim | Modern Vim editor |
| gh | GitHub CLI |
| herdr | Agent session manager (installed via mise on every platform) |

**Terminal UIs & AI**

| Tool | Description |
|------|-------------|
| btop | TUI for system resources (Linux only; macOS gets it from Homebrew, aqua ships no macOS build) |
| lazygit | TUI for Git |
| lazydocker | TUI for Docker |
| lazyssh | SSH manager |
| lima | VM manager colima runs on (macOS only) |
| crush | AI coding agent |
| opencode | AI coding assistant |
| claude | Anthropic's official CLI for Claude (registry alias of `claude-code`; declare only one of the two) |

### TypeScript (via bun)

`typescript`, for the `tsc` command, and `typescript-language-server`, which Claude Code's `typescript-lsp` plugin needs on `PATH`. Every other language server comes from Mason, inside Neovim.

### Platform packages

Cross-platform apps appear in more than one table on purpose: each OS installs them through its native package manager.

**macOS (Homebrew)**

| CLI (`brew`) | GUI (`brew --cask`) |
|--------------|---------------------|
| btop, ffmpeg, fortune, git, gnupg, libpq, mysql-client, nginx | discord, firefox, font-jetbrains-mono, font-jetbrains-mono-nerd-font, kitty, spotify, virtualbox, visual-studio-code, vlc, zoom |

> `libpq` and `mysql-client` are keg-only (client tools, no server), so `config.fish` adds their `bin` directories to `PATH`. On Linux the postgres server is installed too; on macOS run it in Docker.

> Docker on macOS is colima, not Docker Desktop. mise installs `colima`, `lima`, `docker-cli` and `docker-compose`. `enable-docker-service` (the systemd step on Linux) links `colima/default.yaml` to `~/.colima/_templates/default.yaml`, which sizes a new VM (4 CPU, 8 GB, vz), and loads the `dotfiles.colima` launch agent, which starts colima at login. `symlink-docker-compose-plugin` links compose into `~/.docker/cli-plugins` the same as on Linux.

> `run-darwin-main` also loads the `dotfiles.developer-directory` launch agent, which hands `$DEVELOPER_DIRECTORY` to GUI apps so kitty session files can expand it, and runs `set-macos-defaults` (dark mode, fast key repeat, Dock autohide, Finder showing hidden files and extensions, screenshots in `~/Pictures/Screenshots`). Key repeat changes need a logout.

**CachyOS (pacman / yay)**

> The MySQL client is `mariadb-clients` rather than a mise tool. mise installs MySQL's official glibc2.28 tarball, which links against `libncurses.so.6`; Arch ships only the wide-char `libncursesw.so.6`, so that binary cannot start at all. Ubuntu gets `mariadb-client` for the same reason of consistency, even though the tarball does work there.

firefox, vlc, virtualbox, postgresql, mariadb-clients, nginx, ffmpeg, gparted, gpick, font-manager, mdadm, openssh, fortune-mod, spotify-launcher, discord, ttf-jetbrains-mono, cups, cups-filters, system-config-printer

> Printing uses CUPS with no vendor driver. `run-cachyos-main` installs `cups`, `cups-filters` and `system-config-printer` and enables `cups.service`; network printers that support IPP Everywhere / AirPrint are then added from `system-config-printer` or `lpadmin -m everywhere`.

> `virtualbox` is queued with `virtualbox-host-dkms`, because the `linux-cachyos` kernel needs DKMS-built modules. `run-cachyos-pre` also installs `yay` from the CachyOS repo, plus `docker` and `docker-buildx`.

> CachyOS packages install in one transaction per stage, not one per package. Each `install-*` function calls `yay-queue-package`, which skips anything already installed (`pacman -Q`, exact name) and adds the rest to `DOTFILES_YAY_QUEUE`. `yay-install-queued-packages` then installs the whole queue with a single `yay -S`, once at the end of `run-cachyos-pre` and once at the end of `run-cachyos-main`. The reason is snapper: CachyOS takes a pre and post snapshot for every pacman transaction and waits on `limine-snapper-sync` each time, so installing package by package produced about 36 snapshots per run and buried the useful rollback points in the boot menu. The tradeoff is all or nothing: one package that fails to resolve aborts the transaction, and nothing in that stage installs until it is fixed. New CachyOS packages should use `yay-queue-package`; `pacman-install-package` is kept only for bootstrapping `yay` itself.

> Kitty is a system package rather than a mise tool on purpose: it is a GUI application with an OpenGL renderer and a desktop entry, none of which mise's backends install. A real package also supplies the terminfo and the icon.
>
> On CachyOS it is not installed here at all: CachyOS ships kitty preinstalled as its default terminal. On macOS it comes from Homebrew. On Ubuntu it comes from upstream's installer into `~/.local/kitty.app` instead of apt, because the apt build lags well behind upstream.

**Ubuntu (apt / snap / flatpak)**

| Source | Packages |
|--------|----------|
| apt | docker.io, vlc, virtualbox, postgresql, nginx, gparted, gpick, font-manager, fonts-jetbrains-mono, autoconf, bison, build-essential, ca-certificates, gnupg, gnome-tweaks, lsb-release, mdadm, ncurses, fortune-mod |
| snap | discord, firefox, spotify |
| flatpak | flatpak |
| custom | kitty (upstream installer), JetBrainsMono Nerd Font (GitHub release), White Sur icon theme (git) |

> The GitHub CLI (`gh`) is installed through mise, not a system package manager, so it is the same version on every platform.

## Configuration Tour

### Colors

`theme/colors.toml` holds every shared color: the 26 Catppuccin Mocha colors, plus the six bright ones only a terminal uses. To change one, edit it there and run `render-theme`.

- **Read directly:** fish, with `theme-color <name>` (the `gum` prompts and the `fzf` pickers use it), and Neovim, through `color_overrides` in `plugins/catppuccin.lua`, so `get_palette('mocha')` returns the shared values.
- **Written by `render-theme`:** kitty, starship, btop, yazi, opencode, herdr's sidebar background, the hyprland border and the login screen. None of them can read a shared file, so each has a template under `theme/templates/`, at the same path as the file it fills in. `{{blue}}` becomes `#89b4fa` and `{{blue.hex}}` becomes `89b4fa`.

In kitty, starship, herdr, hyprland and the greeter only the block between the `>>> render-theme` and `<<< render-theme` marks is generated; edit the rest of the file as usual. The btop, yazi and opencode theme files are generated whole, yazi's icon table included, so edit their templates. `render-theme --check` reports anything out of date without writing it.

The agent logo and status colors in `herdr/config.toml` are herdr-radar's, not part of this palette. The login screen is a copy, so it also needs `copy-noctalia-greeter-config`.

### Fish shell

`config.fish` sets up the interactive shell:

- Exports `DEVELOPER_DIRECTORY` and `BUN_INSTALL`, and puts `~/.bun/bin`, `~/.local/bin`, and Homebrew on `PATH`.
- Activates mise when present (`if type -q mise`).
- For interactive sessions, initializes `starship` (guarded by `type -q`).
- Greeting comes from `fortune`.

### Starship prompt

Minimal, fast prompt using the Catppuccin Mocha palette. Shows user, directory, language versions (c, dotnet, golang, nodejs, python, ruby, rust), and git branch/status.

### Kitty terminal

The primary terminal, and only a terminal: it draws, herdr multiplexes (see [Herdr](#herdr)). Kitty stays for its rendering and for `symbol_map`, which pins each icon range to a font explicitly and is what keeps the nerd-font and nonicons glyphs right. Every kitty window opens straight into herdr through `startup_session`, and kitty's own tab bar only appears if a second kitty tab is opened by hand.

Keybindings are Kitty's defaults, kept as a fallback for anything that should live outside herdr. The only default shadowed is `shift+insert`, which is deliberately the clipboard rather than the selection. `ctrl+tab`, `ctrl+shift+tab`, `ctrl+shift+1..9` and `ctrl+shift` with `j`, `k`, `up` or `down` are unmapped, because herdr uses them. Run `kitty +list-keybinds` for the rest.

- `kitty/kitty.conf`: fonts, the pinned Catppuccin Mocha palette, chrome and keys. Ends with `include os-local.conf`.
- `kitty/herdr.kitty-session`: what every window opens. Runs `herdr-start` through a login `fish` so mise is on `PATH`, then `exec fish -l`, so detaching from herdr (`ctrl+b q`) leaves a plain shell. Kitty ignores `startup_session` when given a command to run, so hyprland's `kitty fish -c nvim` is unaffected; `kitty --session=none` opens a plain shell.
- `kitty/os/linux.conf`, `kitty/os/darwin.conf`: the per-platform handful, window decorations and macOS's option key. `symlink-kitty-config-files` links one of them to `~/.config/kitty/os-local.conf` based on `$SYSTEM_OS`, because Kitty has no conditional include.
- `kitty/tab_bar.py`: `tab_bar_style custom`, for when kitty's bar does show. Bar at the bottom, tabs centered. The centering is done here rather than with `tab_bar_align center`: Kitty centers in `align_with_factor()`, which runs after every tab is drawn and shifts the line with `insert_characters()`, which would carry a right-pinned badge off the edge.

`kitty-restart` kills kitty. herdr's server is not kitty's child, so the agents, servers and logs keep running and the next window reattaches.

### Yazi file manager

Config in `yazi/`:

- `yazi.toml`: manager settings (permission line mode, show hidden, show symlinks)
- `theme.toml`: selects the `catppuccin-mocha` flavor and defines a large icon table (per-extension glyphs and colors)
- `flavors/catppuccin-mocha.yazi/`: the installed flavor package: `flavor.toml` (UI colors) and `tmtheme.xml` (syntax highlighting for the preview pane)

### btop system monitor

Config in `btop/`:

- `btop.conf`: btop's settings, with `color_theme = "catppuccin_mocha"` to match kitty. `save_config_on_exit` is off: btop otherwise rewrites the whole file on every quit, which would undo edits made here. Change settings in this file, not btop's options menu.
- `themes/catppuccin_mocha.theme`: the official theme from [catppuccin/btop](https://github.com/catppuccin/btop)

### Neovim

A full Lua configuration under `nvim/lua/sethen/` using `lazy.nvim`:

- **Core** (`core/`): options, keymaps, LSP setup, autocommands, constants.
- **Plugins** (`plugins/`): one file per plugin area.

Highlights: catppuccin theme, lualine, nvim-tree, telescope (+ fzf-native), treesitter (on `main`, the rewrite, since `master` stops at Neovim 0.11), blink-cmp completion, mason, gitsigns, oil, which-key, and todo-comments. The agents run in herdr beside nvim rather than as nvim plugins, so there is no copilot or opencode integration in here.

On first launch, Mason installs the language servers listed under `ensure_installed` in `plugins/nvim-lspconfig.lua`.

### Opencode

AI coding assistant config in `opencode/`:

| Setting | Value |
|---------|-------|
| Theme | catppuccin-mocha |
| Model | opencode/big-pickle |
| Auto-update | enabled |

`opencode/opencode.json`, `opencode/cli.json` and `opencode/themes/` are symlinked into `~/.config/opencode/`. Since opencode 2, terminal client settings, the theme among them, live in `cli.json`; `theme` in `opencode.json` and the old `tui.json` are not read. opencode only migrates `tui.json` when `cli.json` is absent, and the herdr integration creates `cli.json` with its plugin first, so the theme has to be set here directly. `cli.json` therefore also carries the `./herdr-opencode` plugin entry. `catppuccin-mocha` uses Mocha for dark terminals and Latte for light ones. See [opencode.ai](https://opencode.ai).

### Claude Code

`claude/settings.json` holds the settings to share between machines: theme, plugins, voice and auto-compact. `merge-claude-settings` merges it into `~/.claude/settings.json` during setup. It is not a symlink because Claude and herdr write to that file too, including a hook with a machine-specific path. Where both set the same thing, the repo wins, so change shared settings there.

### Herdr

The multiplexer, set up to work like [Rex](https://flaviocopes.com/rex/) (whose desktop app is macOS-only for now): one persistent server that every kitty window attaches to, a clickable sidebar of projects and agents, and agents that come back into their conversations after a restart or a reboot.

```
+-----------------+-----------------------------------------------+
| projects        | agents | stack | server | logs | ...          |
|  ● dotfiles     +-----------------------------------------------+
|    my-app       | agent (claude / opencode)                     |
|    my-api       |                                               |
|-----------------|                                               |
| inbox           |                                               |
|  ◆ blocked ...  |                                               |
|  ✓ done ...     |                                               |
+-----------------+-----------------------------------------------+
```

- **Left**, herdr's sidebar: every project with its branch and git status, and under it the agents. The agent list is ordered by herdr-radar, grouped by project with the latest activity first. For an inbox instead, with blocked and finished agents first, turn that order off (radar's `bin/agent-view.js --off`) and `agent_panel_sort = "priority"` takes over. Each row shows the project, the tab and the conversation's topic. Click any of it.
- **Right**, the project's workspace. One tab per job: `agents` (the agent alone, full size; Claude Code's `/diff` opens its own diff panel in fullscreen mode), then whatever the project declares, such as a shell or a server. Servers and logs are tiled together in a `servers` tab. `btop` has its own workspace, grouped under `computer-health`, since it covers the whole machine.

Keys (prefix is `ctrl+b`; herdr's defaults otherwise, see `prefix+?`):

| Key | Does |
|-----|------|
| `ctrl+shift+j` / `ctrl+shift+k` (or the arrows, or `alt` with the arrows) | next / previous project in the sidebar |
| `ctrl+shift+1..9` | jump to project N |
| `ctrl+tab` / `ctrl+shift+tab` | next / previous tab in this project |
| `prefix+f` | open or jump to a project, fuzzy-filtered (`herdr-project-pick`) |
| `prefix+a` | another agent in this project, in its own tab: new, continue the last conversation, or pick an earlier one (`herdr-agent-pick`) |
| `prefix+i` / `prefix+shift+i` | next / previous agent in the list |
| `prefix+;` | back to the last pane |
| `prefix+z` | zoom the focused pane |
| `prefix+shift+g` | new git worktree, as its own workspace, for a parallel agent on its own branch |
| `prefix+q` | detach; everything keeps running |

**Projects** are `herdr/projects/<name>.json`, opened by `herdr-project <name>` or the picker:

```json
{
  "label": "my-app",
  "path": "my-app",
  "agent": "claude",
  "tabs": [
    { "label": "server", "stage": "pnpm dev" },
    { "label": "logs", "stage": "pnpm logs" },
    { "label": "nvim", "run": "nvim -c NvimTreeToggle" }
  ]
}
```

`path` is relative to `$DEVELOPER_DIRECTORY` unless absolute or under `~`. `agent` is any `herdr agent` kind; leave it out for a workspace with no agent (`main`). In a tab, `run` runs a command and `stage` types one without pressing enter, for servers you start when you mean to. `panes` in place of either tiles up to four in one tab, two by two, which is how a `servers` tab keeps every server and log on screen at once. All of it goes through the pane's fish, so a stopped command leaves a prompt in the project rather than closing the tab. A git repo under `$DEVELOPER_DIRECTORY` with no file still opens from the picker, as an agent (`$HERDR_DEFAULT_AGENT`, default `claude`) and nothing else. The repo is public, so `projects/` is allow-listed in `.gitignore`: `main`, `dotfiles` and `gem`, with the `-nvim`, `-lazygit` and `-shell` spaces under them, are committed; work projects stay local.

**Groups.** The sidebar is styled by [herdr-radar](https://github.com/hhdebb/herdr-radar), a herdr plugin: agents sit indented under their project, git worktrees nest under their repo, and the busiest project comes first. `install-herdr-radar` installs it and points it at `herdr/radar-hook.js`, once per machine; without both, the spaces have no names. It writes the marked `herdr-radar` blocks in `kitty/kitty.conf`, so leave those alone, and it installs an icon font. The tab bar and the `[ui.sidebar.*]` tables in `herdr/config.toml` are radar's too, but moved out of its blocks so that it does not overwrite them: each space has one icon before its name instead of a second line: a stack at the top level, and below that its agent's icon, or a terminal without one. A project goes under another one with `"parent": "<name>"` in its file, one level deep, and is shown without the parent's name when its label starts with it (`dotfiles-lazygit` is `lazygit` under `dotfiles`); a worktree opened with `prefix+shift+g` nests under its repo by itself, but herdr draws that line and it does not join up with the others. Nesting is only how the list is drawn, so closing the parent leaves the rest open. Both come from `herdr/radar-hook.js`. After a radar update, compare the tables with the ones it ships. To remove it, run `herdr plugin action invoke hhdebb.herdr-radar.unconfigure` and `hhdebb.herdr-radar.uninstall-font`, then `herdr plugin uninstall hhdebb.herdr-radar`.

**Watchers.** A tab can hold a live Claude agent that checks something on a timer: its `run` starts `claude` with a `/loop 1m ...` prompt that points at an instructions file, and a settings file that limits which tools it has. It keeps checking until you close it, and you can ask it questions in the tab. Keep both files in `herdr/projects/watch/`, which git ignores.

**Persistence.** herdr saves the layout continuously. After a server restart or a reboot every workspace, tab and pane comes back with its labels, and `[session] resume_agents_on_restore` types `claude --resume <id>` / `opencode --session <id>` into each agent pane, so conversations pick up where they stopped. An agent that was never sent a message has no conversation to resume, so `herdr-agent-revive` starts a new one in its place. Nothing else that was running comes back by itself; `herdr-start` (and opening a project) re-runs each restored tab's `run`/`stage`. That happens once per server lifetime, tracked with a workspace metadata token that herdr deliberately does not persist, so a server you stopped on purpose stays stopped. `herdr-start` never prunes or recreates workspaces; the old one did, which is what multiplied the agent tabs and threw the restored conversations away.

Files:

- `herdr/config.toml`: theme, sidebar rows, the keys above, session resume.
- `herdr/projects/*.json`: the projects.
- `fish/functions/herdr-*.fish`: `herdr-start` (what kitty runs), `herdr-project`, `herdr-project-pick`, `herdr-agent-pick`, and the helpers they share (`herdr-project-spec`, `herdr-agent-layout`, `herdr-agent-start`, `herdr-agent-name`, `herdr-focused-pane`, `herdr-workspace-id`, `herdr-projects-directory`).

`herdr/config.toml` and `herdr/projects/` are symlinked into `~/.config/herdr/`. Validate the config with `herdr config check` and apply it with `herdr server reload-config`. The `claude` and `opencode` integrations are installed automatically by `install-herdr-integrations` during setup. They are what report agent state and conversation ids back to herdr; without them the inbox stays empty and nothing resumes. The claude integration writes a hook to `~/.claude/hooks/` and registers a `SessionStart` entry in `~/.claude/settings.json`. Check with `herdr integration status`. See [herdr.dev](https://herdr.dev).

### Fonts

| Font | Description |
|------|-------------|
| `SethensSuperCode.ttf` | Custom Nerd Font-style font with icon glyphs (`U+F000-U+F1B2`) |

Installed to `~/.local/share/fonts/` (CachyOS), `~/.fonts/` (Ubuntu) or `~/Library/Fonts/` (macOS), and used by Kitty, Starship, and Neovim for symbols. The font is [nonicons](https://github.com/ya2s/nonicons) (MIT, (c) ya2s); `kitty/kitty.conf` maps `f000-f1b2` to it with `JetBrainsMono Nerd Font Mono` in the fallback chain, so it answers for that range and nothing else.

## Symlink Map

Config lives in this repo and is symlinked into place, so edits here are live everywhere.

| Source | Destination | Platforms |
|--------|-------------|-----------|
| `config.fish` | `~/.config/fish/config.fish` | all |
| `fish/functions/` | `~/.config/fish/functions/` | all |
| `nvim/` | `~/.config/nvim/` | all |
| `starship/starship.toml` | `~/.config/starship.toml` | all |
| `kitty/kitty.conf` | `~/.config/kitty/kitty.conf` | all |
| `kitty/tab_bar.py` | `~/.config/kitty/tab_bar.py` | all |
| `kitty/herdr.kitty-session` | `~/.config/kitty/herdr.kitty-session` | all |
| `kitty/os/{linux,darwin}.conf` | `~/.config/kitty/os-local.conf` | all |
| `yazi/` | `~/.config/yazi/` | all |
| `btop/` | `~/.config/btop/` (per file) | all |
| `colima/default.yaml` | `~/.colima/_templates/default.yaml` | macOS |
| `opencode/opencode.json` | `~/.config/opencode/opencode.json` | all |
| `opencode/cli.json` | `~/.config/opencode/cli.json` | all |
| `opencode/themes/` | `~/.config/opencode/themes/` | all |
| `herdr/config.toml` | `~/.config/herdr/config.toml` | all |
| `herdr/projects/` | `~/.config/herdr/projects/` | all |
| `mise/mise.toml` | `~/.config/mise/mise.toml` | all |
| `mise/.default-gems` | `~/.default-gems` | all |
| `.gitconfig` | `~/.gitconfig` | all |
| `.gitignore_global` | `~/.gitignore_global` | all |
| `hypr/monitors.lua` | `~/.config/hypr/config/monitors.lua` | CachyOS |
| `hypr/decorations.lua` | `~/.config/hypr/config/decorations.lua` | CachyOS |
| `hypr/variables.lua` | `~/.config/hypr/config/variables.lua` | CachyOS |
| `hypr/workspaces.lua` | `~/.config/hypr/config/workspaces.lua` | CachyOS |
| `hypr/keybinds.lua` | `~/.config/hypr/config/keybinds.lua` | CachyOS |
| `hypr/hyprland.lua` | `~/.config/hypr/hyprland.lua` | CachyOS |
| `noctalia/config.toml` | `~/.config/noctalia/config.toml` | CachyOS |
| `noctalia/greeter.toml` | `/var/lib/noctalia-greeter/greeter.toml` (copied, not linked) | CachyOS |
| `avatars/$USER.jpg` | `/var/lib/AccountsService/icons/$USER` (via AccountsService) | CachyOS |

## Desktop Environment (CachyOS/Hyprland)

On CachyOS, the base Wayland desktop is Hyprland with the [Noctalia](https://github.com/noctalia-dev/noctalia) shell, as shipped by CachyOS. Keybindings and window rules come from CachyOS itself (`~/.config/hypr/config/*.lua`). This repo owns the monitor layout, in `hypr/monitors.lua`, window decorations, in `hypr/decorations.lua` (CachyOS's stock file with square corners, wider gaps between windows, and Omarchy's Catppuccin border colors), the monitor names and per-monitor workspaces, in `hypr/variables.lua` and `hypr/workspaces.lua` (workspaces 1–5 on `HDMI-A-1`, 6–10 on `DP-2`), your own keybinds, in `hypr/keybinds.lua` (loaded last by `hypr/hyprland.lua`, CachyOS's stock file plus one `require`, so CachyOS's `binds.lua` stays stock and these add to it), and the Noctalia config, in `noctalia/config.toml`. It replaces the `config.toml` CachyOS installs; the stock copy stays in `/etc/skel/.config/noctalia/config.toml`.

**Login screen.** CachyOS logs in through greetd and [noctalia-greeter](https://github.com/noctalia-dev/noctalia-greeter). `noctalia/greeter.toml` sets it to a wallpaper, the Catppuccin palette, JetBrains Mono, and the password box, with the logo, power buttons and scheme picker hidden. The greeter runs as its own user and cannot read the home directory, so `copy-noctalia-greeter-config` and `copy-noctalia-greeter-wallpaper` copy the file and the wallpaper into `/var/lib/noctalia-greeter/` with `sudo` rather than linking them; rerun `copy-noctalia-greeter-config` after editing `greeter.toml`. **If you are not me, edit `greeter.toml` first:** `[user] default` is my username and `[output] name` is my monitor.

**Avatar.** `set-user-avatar` sets the login avatar from `avatars/$USER.jpg` through AccountsService. The only image in the repo is `avatars/sethen.jpg`, which is my face; a different username skips the step and keeps its current avatar. To use your own, add a square image named after your username (`avatars/<username>.jpg`). Greeter 1.5.0 renders avatars slightly soft on scaled monitors; 1.6.0 fixes it.

**Keyring.** greetd's PAM file, unlike SDDM's or GDM's, does not pass the login password to gnome-keyring, so the keyring asks for a password on every login. `enable-greetd-keyring-unlock` adds `pam_gnome_keyring.so` to `/etc/pam.d/greetd` (as `optional`, so it cannot block login), which unlocks the keyring named `login` when you sign in. A keyring an app created before this ran (usually `Default_keyring`) is not unlocked; give it your login password and rename it to `login`, or delete it and let the next login create one.

`run-cachyos-pre` symlinks it to `~/.config/hypr/config/monitors.lua`, replacing CachyOS's stock catch-all monitor rule. CachyOS's `hyprland.lua` requires `config.monitors`, so the file has to live at that path. Hyprland reads Lua, so a legacy `monitors.conf` is never loaded.

### Interactive launcher

`dot-launcher` (run via `fish run.fish --launcher`) uses `gum` to present a filterable list of every available function, so you can run individual steps instead of the full install.

## Environment Variables

Set in `config.fish`:

| Variable | Default | Description |
|----------|---------|-------------|
| `DEVELOPER_DIRECTORY` | `$HOME/Developer` | Working directory for projects |
| `BUN_INSTALL` | `$HOME/.bun` | Bun installation directory |

Set in `run.fish` during setup: `SYSTEM_OS`, `DOTFILES_DIRECTORY`, `DOTFILES_OS_DISTRO_DIRECTORY`, `DOTFILES_OS_COMMON_DIRECTORY`, `HOME_CONFIG_DIRECTORY`, `HOME_FISH_DIRECTORY`, plus `RUN_DOTFILES_REBOOT` / `RUN_DOTFILES_UPDATE` when the matching flags are passed.

## Advanced Usage

### Run individual phases

```bash
fish run.fish run-darwin-pre    # or run-cachyos-pre / run-ubuntu-pre
fish run.fish run-darwin-main   # or run-cachyos-main / run-ubuntu-main
fish run.fish run-common-post
```

### Run a specific function

```bash
fish run.fish --launcher                     # pick from the menu
fish run.fish install-kitty                   # or call directly
```

### Update or reboot

```bash
fish run.fish --update    # update pass
fish run.fish --reboot    # reboot when done
```

### Check the repo

```bash
fish tests/check.fish
```

Parses every fish, Lua, JSON and TOML file, checks that the generated theme files are up to date, and tests the helpers that touch existing files, all in a temporary home directory. GitHub Actions runs it on Linux and macOS on every push.

## Customization

### Add a mise tool

Edit `mise/mise.toml`:

```toml
[tools]
your-tool = "latest"  # or a specific version
```

Then run `mise install`.

### Add a Neovim plugin

Add a file (or entry) under `nvim/lua/sethen/plugins/`:

```lua
return {
  "owner/repo",
  event = "VeryLazy",
  config = function()
    -- your config
  end,
}
```

### Add a platform package

- **CachyOS:** add an `install-*` function that calls `yay-queue-package`, and call it in `os/cachyos/main/run-cachyos-main.fish` before `yay-install-queued-packages`.
- **Ubuntu:** add it to `os/ubuntu/main/run-ubuntu-main.fish` (apt, snap, or flatpak).
- **macOS:** add it to `os/darwin/main/run-darwin-main.fish`.

## Project Structure

```
dotfiles/
├── run.fish                    # Main entry point
├── config.fish                 # Fish shell configuration
├── .gitconfig                  # Git configuration
├── .gitignore_global           # Global gitignore
├── AGENTS.md                   # Agent coding guidelines
├── fish/
│   └── functions/              # Shared Fish functions
├── os/
│   ├── common/                 # Cross-platform steps
│   │   ├── pre/ main/ post/    # Phase scripts
│   │   └── utilities/          # Shared helpers (dot-launcher)
│   ├── darwin/                 # macOS (pre, main, utilities)
│   ├── cachyos/                # Arch/Hyprland (pre, main, utilities)
│   └── ubuntu/                 # Ubuntu (pre, main, utilities)
├── mise/
│   ├── mise.toml               # Tool versions (source of truth)
│   └── .default-gems           # Default Ruby gems
├── nvim/
│   └── lua/sethen/
│       ├── core/               # Options, keymaps, LSP, autocmds
│       ├── plugins/            # Plugin configs
│       └── lazy.lua            # lazy.nvim bootstrap
├── noctalia/
│   └── config.toml             # Noctalia shell config (CachyOS)
├── opencode/
│   ├── opencode.json           # Opencode config
│   ├── cli.json                # Opencode terminal client config (theme, plugins)
│   └── themes/                 # Opencode themes
├── herdr/
│   ├── config.toml             # Herdr: sidebar, inbox, keys, session resume
│   └── projects/               # one JSON layout per project (work ones gitignored)
├── starship/
│   └── starship.toml           # Prompt configuration
├── kitty/
│   ├── kitty.conf              # Shared terminal config
│   ├── os/                     # linux.conf, darwin.conf (one is os-local.conf)
│   ├── herdr.kitty-session     # startup_session: every window opens herdr
│   └── tab_bar.py              # Custom status bar, shown with 2+ kitty tabs
├── yazi/
│   ├── yazi.toml               # Manager settings
│   ├── theme.toml              # Flavor selection + icon table
│   └── flavors/                # Installed flavor package(s)
├── btop/
│   ├── btop.conf               # Settings, theme selection
│   └── themes/                 # Catppuccin Mocha theme
├── hypr/
│   ├── hyprland.lua            # CachyOS's entry file plus require("config.keybinds")
│   ├── keybinds.lua            # Your keybinds, on top of CachyOS's binds.lua
│   ├── decorations.lua         # Window borders, rounding, gaps, blur (CachyOS)
│   ├── monitors.lua            # Monitor configuration (CachyOS)
│   ├── variables.lua           # Default apps and monitor names (CachyOS)
│   └── workspaces.lua          # Workspaces 1-5 and 6-10 pinned per monitor (CachyOS)
└── assets/
    ├── fonts/                  # SethensSuperCode.ttf
    ├── images/                 # Screenshots
    └── videos/                 # Demos
```

## Troubleshooting

**Symlink already exists.** Steps are idempotent and overwrite their own symlinks. To force a clean target, delete it first.

**`mise` not found after install.** Open a new shell so `config.fish` runs, or confirm `~/.local/bin` is on `PATH`. `config.fish` only activates mise when it is present.

**Neovim plugins not loading.** Run `:Lazy sync`.

**Language servers not starting.** Check Mason with `:Mason`, and ensure the servers installed on first launch.

### Verification commands

```bash
fish -n run.fish                                   # syntax-check the installer
nvim --headless -c "lua require('sethen')" -c "qa" # Neovim loads cleanly
mise doctor                                         # mise health
mise ls                                             # installed tools
starship config validate                            # prompt config
```

---

**Made with care by [Sethen](https://github.com/sethen)**
