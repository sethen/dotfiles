#!/usr/bin/env fish

function herdr-agent-start
    if test (count $argv) -lt 3
        error-message "usage: herdr-agent-start <name> <kind> <pane> [agent args...]"

        return 1
    end

    set -l name $argv[1]
    set -l kind $argv[2]
    set -l pane $argv[3]
    set -l start_args agent start $name --kind $kind --pane $pane

    if test (count $argv) -gt 3
        set -a start_args -- $argv[4..-1]
    end

    # agent_pane_busy is the only failure worth retrying: the pane's shell has not
    # reached its prompt yet. Anything else, a timeout included, may mean the agent
    # did launch, and a retry would start a second copy in a busy pane.
    for attempt in (seq 1 20)
        set -l reply (herdr $start_args 2>&1)
        set -l code (printf '%s\n' $reply | jq -r '.error.code // .result.type // empty' 2>/dev/null)

        switch "$code"
            case agent_started agent_not_ready
                # agent_not_ready: it launched and stopped at a startup question,
                # such as Claude Code's folder trust check. That shows up as
                # blocked in the inbox, which is where it should be answered.
                return 0
            case agent_pane_busy
                sleep 0.5
            case '*'
                error-message "herdr-agent-start: $name: $reply"

                return 1
        end
    end

    error-message "herdr-agent-start: $name: pane $pane never reached a shell prompt"

    return 1
end
