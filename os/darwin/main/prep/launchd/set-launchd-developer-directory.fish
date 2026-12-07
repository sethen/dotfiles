#!/usr/bin/env fish

function set-launchd-developer-directory
    running-message set-launchd-developer-directory

    set -l LABEL dotfiles.developer-directory
    set -l PLIST $HOME/Library/LaunchAgents/$LABEL.plist
    set -l VALUE (fish -c 'echo $DEVELOPER_DIRECTORY')

    if test -z "$VALUE"
        error-message "DEVELOPER_DIRECTORY is not set by config.fish"
        return 1
    end

    # the agent sets it at every login; setenv covers this one
    create-directory-if-not-exists (dirname $PLIST)
    make-symlink $DOTFILES_OS_DISTRO_DIRECTORY/main/prep/launchd/$LABEL.plist $PLIST
    launchctl setenv DEVELOPER_DIRECTORY $VALUE

    success-message "DEVELOPER_DIRECTORY set for gui apps"
end
