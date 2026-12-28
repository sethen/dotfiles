#!/usr/bin/env fish

function run-common-main
    running-message run-common-main

    # install
    #-> bun
    install-typescript
    # mason has this one too, but only for nvim. claude code's typescript-lsp plugin
    # (claude/settings.json) looks for it on PATH
    install-typescript-language-server
    #-> git
    clone-dotfiles-repo
    clone-wallpapers-repo
end
