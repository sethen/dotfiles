#!/usr/bin/env fish

function run-common-main
    running-message run-common-main

    # install
    #-> bun
    install-typescript
    #-> git
    clone-dotfiles-repo
    clone-wallpapers-repo
end
