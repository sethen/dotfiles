#!/usr/bin/env fish

# start a project's agent again if herdr's restore left its pane without one.
#
# herdr resumes an agent by its conversation. One that was opened but never sent a
# message has no conversation saved, so the resume fails, herdr forgets the agent,
# and the pane would be a bare shell after every restart from then on.
#
# herdr-project runs this in the background, because it has to wait for that.
function herdr-agent-revive --argument-names label kind pane
    if test (count $argv) -ne 3
        error-message "usage: herdr-agent-revive <label> <kind> <pane>"

        return 1
    end

    # until its resume has failed, herdr reports the agent it is about to resume. So
    # no agent means that none is coming, and there is nothing to race
    for attempt in (seq 1 40)
        set -l info (herdr pane get $pane 2>/dev/null)
        or return 1

        if printf '%s' $info | jq -e '.result.pane.agent == null' >/dev/null
            herdr-agent-start (herdr-agent-name $label) $kind $pane

            return
        end

        sleep 0.5
    end

    # still there after 20 seconds, so it was resumed
    return 0
end
