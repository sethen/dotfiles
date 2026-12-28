#!/usr/bin/env fish

# start another agent in the focused project, in a tab of its own, or pick an
# earlier conversation back up there. Bound to prefix+a in herdr/config.toml, where it runs in a popup.
#
# the agent is run as a command rather than through `herdr agent start`: start
# waits for the agent's prompt, and claude --resume opens a picker instead, so the
# popup would sit there until start timed out. herdr recognises the agent either
# way; it just goes unnamed.
function herdr-agent-pick
    set -l current (herdr-focused-pane)
    or return 1

    set -l ws (printf '%s' $current | jq -r .workspace_id)
    set -l label (herdr workspace get $ws | jq -r .result.workspace.label)

    # the project's root when the workspace is a project, so a new agent does not
    # start in whatever subdirectory the focused pane wandered into.
    set -l project (herdr-project-name $label; or echo $label)
    set -l cwd (herdr-project-spec $project 2>/dev/null | jq -r '.path // empty')
    test -n "$cwd"; or set cwd (printf '%s' $current | jq -r '.foreground_cwd // .cwd')

    set -l choices \
        "claude\t\tclaude     new conversation" \
        "claude\t--continue\tclaude     continue the last conversation here" \
        "claude\t--resume\tclaude     pick an earlier conversation" \
        "opencode\t\topencode   new session" \
        "opencode\t--continue\topencode   continue the last session here"

    set -l selection (
        printf '%b\n' $choices \
        | fzf --delimiter='\t' --with-nth=3 \
              --prompt="agent in $label  " --pointer='▸' \
              --height=100% --layout=reverse --info=hidden \
              --color='bg+:#313244,fg+:#cdd6f4,hl:#89b4fa,hl+:#89b4fa,prompt:#94e2d5,pointer:#f5c2e7,border:#45475a' \
              --border=rounded
    )
    or return 0

    set -l kind (string split -f1 \t -- $selection)
    set -l flags (string split -f2 \t -- $selection)

    # claude, claude-2, claude-3 ... within this workspace
    set -l tabs (herdr tab list --workspace $ws | jq -r '.result.tabs[].label')
    set -l tab_label $kind
    set -l n 2

    while contains -- $tab_label $tabs
        set tab_label $kind-$n
        set n (math $n + 1)
    end

    set -l pane (
        herdr tab create --workspace $ws --cwd $cwd --label $tab_label --focus \
        | jq -r .result.root_pane.pane_id
    )

    herdr-agent-layout $pane
    herdr pane run $pane (string trim -- "$kind $flags") >/dev/null
end
