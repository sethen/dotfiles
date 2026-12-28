#!/usr/bin/env fish

function herdr-focused-pane
    # the pane you are looking at, as compact JSON. Worked out from the focused
    # workspace's active tab rather than `herdr pane current`, because the
    # keybinding commands run as popups and background shells, and whether those
    # count as the calling pane is not something herdr documents.
    set -l ws (
        herdr workspace list 2>/dev/null \
        | jq -r '.result.workspaces[] | select(.focused) | .workspace_id' \
        | head -n 1
    )

    if test -z "$ws"
        error-message "herdr-focused-pane: no focused workspace"

        return 1
    end

    set -l tab (herdr workspace get $ws | jq -r .result.workspace.active_tab_id)

    herdr pane list --workspace $ws \
        | jq -c --arg tab $tab '[.result.panes[] | select(.tab_id == $tab)] | (map(select(.focused)) + .)[0]'
end
