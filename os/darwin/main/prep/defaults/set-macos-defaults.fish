#!/usr/bin/env fish

function set-macos-defaults
    running-message set-macos-defaults

    set -g MACOS_DEFAULTS_CHANGED false

    #-> appearance
    write-macos-default NSGlobalDomain AppleInterfaceStyle -string Dark

    #-> keyboard
    # fast repeat for holding hjkl in nvim; press-and-hold shows the accent
    # popup instead of repeating. key repeat takes effect after a logout
    write-macos-default NSGlobalDomain KeyRepeat -int 2
    write-macos-default NSGlobalDomain InitialKeyRepeat -int 15
    write-macos-default NSGlobalDomain ApplePressAndHoldEnabled -bool false

    #-> trackpad / mouse
    write-macos-default NSGlobalDomain com.apple.swipescrolldirection -bool false

    #-> dock
    write-macos-default com.apple.dock tilesize -int 52
    write-macos-default com.apple.dock autohide -bool true
    write-macos-default com.apple.dock show-recents -bool false

    #-> finder
    write-macos-default NSGlobalDomain AppleShowAllExtensions -bool true
    write-macos-default com.apple.finder AppleShowAllFiles -bool true
    write-macos-default com.apple.finder ShowPathbar -bool true
    write-macos-default com.apple.finder FXPreferredViewStyle -string Nlsv
    # no .DS_Store files on network shares
    write-macos-default com.apple.desktopservices DSDontWriteNetworkStores -bool true

    #-> screenshots
    set -l SCREENSHOTS_DIRECTORY $HOME/Pictures/Screenshots
    create-directory-if-not-exists $SCREENSHOTS_DIRECTORY
    write-macos-default com.apple.screencapture location -string $SCREENSHOTS_DIRECTORY

    if test "$MACOS_DEFAULTS_CHANGED" = true
        information-message "restarting Dock, Finder and SystemUIServer to apply defaults"
        killall Dock Finder SystemUIServer >/dev/null 2>&1
    else
        success-message "macos defaults already set"
    end
end
