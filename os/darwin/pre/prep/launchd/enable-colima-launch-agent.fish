#!/usr/bin/env fish

function enable-colima-launch-agent
    running-message enable-colima-launch-agent

    set -l LABEL dotfiles.colima
    set -l JOB gui/(id -u)/$LABEL
    set -l PLIST $HOME/Library/LaunchAgents/$LABEL.plist

    if not type -q colima
        error-message "colima not found; check mise.toml and run `mise install`"
        return 1
    end

    create-directory-if-not-exists (dirname $PLIST)
    make-symlink $DOTFILES_OS_DISTRO_DIRECTORY/pre/prep/launchd/$LABEL.plist $PLIST

    # launchd keeps the plist path a job was loaded from. A job loaded from
    # anywhere else (an older location in this repo) keeps running the old
    # definition until it is booted out, so swap it for the one linked above.
    # This stops colima once; the bootstrap below starts it again
    set -l LOADED_PATH (launchctl print $JOB 2>/dev/null | string match -rg '^\s*path = (.+)$')
    if test -n "$LOADED_PATH"; and test "$LOADED_PATH" != $PLIST
        information-message "reloading colima launch agent from $PLIST"
        launchctl bootout $JOB

        # bootout returns before the job is gone, and bootstrapping over a
        # job that is still there fails with "service already loaded"
        for i in (seq 50)
            launchctl print $JOB >/dev/null 2>&1; or break
            sleep 0.2
        end
    end

    if not launchctl print $JOB >/dev/null 2>&1
        # loading starts colima (RunAtLoad), and launchd repeats it every login
        information-message "loading colima launch agent"
        launchctl bootstrap gui/(id -u) $PLIST
        or begin
            error-message "failed to load colima launch agent"
            return 1
        end
    else if not colima status >/dev/null 2>&1
        # `colima stop` leaves the agent's process running, so only -k restarts it
        information-message "restarting colima"
        launchctl kickstart -k $JOB
    end

    # docker answers a few seconds after the vm is up, and a first start
    # downloads the vm image, so wait on docker itself
    for i in (seq 300)
        if docker --context colima info >/dev/null 2>&1
            # `colima stop` switches the cli back to the default context
            docker context use colima >/dev/null 2>&1
            success-message "colima running"
            return
        end

        sleep 1
    end

    error-message "colima did not start; see ~/Library/Logs/colima.log"
    return 1
end
