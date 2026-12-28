#!/usr/bin/env fish

function brew-cask-install-package
    running-message brew-cask-install-package

    set CASK $argv[1]

    # the whole name: -w also matches inside a longer one, so having
    # font-jetbrains-mono-nerd-font would pass for font-jetbrains-mono
    if not brew list --cask | grep -Fx -- $CASK >/dev/null
        information-message "installing $CASK"
        brew install --cask $CASK
    else
        success-message "$CASK already installed"
    end
end
