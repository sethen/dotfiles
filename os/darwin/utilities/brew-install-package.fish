#!/usr/bin/env fish

function brew-install-package
    running-message brew-install-package

    set PACKAGE $argv[1]

    # the whole name: -w also matches inside a longer one, git in git-lfs
    if not brew list --formula | grep -Fx -- $PACKAGE >/dev/null
        information-message "installing $PACKAGE"

        brew install $PACKAGE
    else
        success-message "$PACKAGE already installed"
    end
end
