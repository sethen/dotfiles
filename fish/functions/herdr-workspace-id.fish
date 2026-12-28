#!/usr/bin/env fish

function herdr-workspace-id --argument label
    if test -z "$label"
        error-message "usage: herdr-workspace-id <label>"

        return 1
    end

    # labels are how projects are found again after a restart: workspace ids are
    # reissued, labels are restored as they were.
    herdr workspace list 2>/dev/null \
        | jq -r --arg label $label '.result.workspaces[] | select(.label == $label) | .workspace_id' \
        | head -n 1
end
