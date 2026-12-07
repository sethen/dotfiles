#!/usr/bin/env fish

function install-btop
    running-message install-btop

    # mise's aqua backend only ships btop for linux, so mise.toml limits it
    # to linux and macos takes it from homebrew instead
    brew-install-package btop
end
