#!/usr/bin/env fish

function install-firefox
    running-message install-firefox

    brew-cask-install-package firefox
end
