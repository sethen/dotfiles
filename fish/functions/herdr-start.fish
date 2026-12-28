#!/usr/bin/env fish

# start herdr's server if it is not running, put back what a restart lost, and
# attach. kitty runs this in its first window (see kitty/herdr.kitty-session).
#
# herdr keeps its own state now: a restart or a reboot brings back every
# workspace, tab and pane, and resumes claude and opencode into the conversation
# they were in. So unlike the older version of this function, nothing here prunes
# or recreates workspaces; that is what used to multiply the agent tabs and throw
# the restored conversations away.
function herdr-start
    # one window at a time: two opened together would each set the same workspaces up,
    # and type every staged command twice. mkdir, because it either makes the
    # directory or fails, and macOS has no flock. A lock this old was left behind by a
    # window that was closed half way.
    set -l lock (string trim -r -c / -- (set -q XDG_RUNTIME_DIR; and echo $XDG_RUNTIME_DIR; or echo /tmp))/herdr-start-(id -u).lock
    set -l locked

    for attempt in (seq 1 60)
        if mkdir $lock 2>/dev/null
            set locked yes

            break
        end

        set -l age (path mtime --relative $lock 2>/dev/null)
        test -n "$age"; and test $age -gt 120; and rmdir $lock 2>/dev/null

        sleep 0.25
    end

    # without the lock another window is still at it, so just attach to what there is
    if test -n "$locked"
        _herdr-start-setup
        set -l ready $status

        rmdir $lock

        test $ready -eq 0; or return 1
    end

    # the sidebar's grouping and indenting come from the herdr-radar plugin
    herdr
end

function _herdr-start-setup
    if not herdr workspace list >/dev/null 2>&1
        # out of kitty's reach, so closing kitty leaves the server, and every agent in
        # it, running. macOS has no setsid.
        if type -q setsid
            setsid herdr server >/dev/null 2>&1 &
        else
            nohup herdr server >/dev/null 2>&1 &
            disown
        end

        for attempt in (seq 1 40)
            herdr workspace list >/dev/null 2>&1; and break

            sleep 0.25
        end
    end

    set -l workspaces (herdr workspace list 2>/dev/null)
    or begin
        error-message "herdr-start: the server did not start; see ~/.config/herdr/herdr-server.log"

        return 1
    end

    set -l open (printf '%s' $workspaces | jq -r '.result.workspaces[].label')

    if test (count $open) -eq 0
        # first run, or every workspace was closed: start from main
        herdr-project main
    else
        # restored workspaces get their servers and logs back. Only
        # the ones with a project file: anything else was opened by hand.
        for label in $open
            set -l project (herdr-project-name $label)
            and herdr-project --no-focus $project
        end
    end

    # a project that did not open is no reason not to attach
    return 0
end
