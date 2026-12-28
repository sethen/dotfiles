#!/usr/bin/env fish

function run-cachyos-main
    running-message run-cachyos-main

    # install
    #-> pacman
    install-cups
    install-discord
    install-ffmpeg
    install-firefox
    install-font-manager
    install-fortune-mod
    install-gparted
    install-gpick
    install-mariadb-clients
    install-mdadm
    install-nautilus
    install-nginx
    install-openssh
    install-postgresql
    install-spotify
    install-ttf-jetbrains-mono
    install-virtualbox
    install-vlc
    yay-install-queued-packages

    # prep
    #-> permissions
    add-user-to-vboxusers-group
    #-> services
    enable-cups-service
end
