#!/usr/bin/env fish

function install-firefox
    running-message install-firefox

    brew-cask-install-package firefox

    # macOS only lets a person change the default browser, never a script
    information-message "to make firefox the default: System Settings > Desktop & Dock > Default web browser"
end
