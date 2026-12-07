#!/usr/bin/env fish

function install-vlc
    running-message install-vlc

    brew-cask-install-package vlc
end
