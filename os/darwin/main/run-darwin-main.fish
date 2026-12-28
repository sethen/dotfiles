#!/usr/bin/env fish

function run-darwin-main
    running-message run-darwin-main

    ## install
    #-> homebrew
    install-homebrew
    #-> brew
    install-btop
    install-ffmpeg
    install-fortune
    install-git
    install-gnupg
    install-libpq
    install-mysql-client
    install-nginx
    #-> brew cask
    install-brave-browser
    install-discord
    install-font-jetbrains-mono
    install-font-jetbrains-mono-nerd-font
    install-kitty
    install-spotify
    install-virtualbox
    install-visual-studio-code
    install-vlc
    install-zoom

    ## prep
    #-> launchd
    set-launchd-developer-directory
    #-> defaults
    set-macos-defaults
end
