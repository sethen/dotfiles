#!/usr/bin/env fish

function herdr-agent-layout --argument pane
    if test -z "$pane"
        error-message "usage: herdr-agent-layout <pane>"

        return 1
    end

    # an agent tab is the agent and nothing else, at full size. Claude Code has its
    # own diff panel, /diff, so there is no pane for one here.
    herdr pane rename $pane agent >/dev/null
end
