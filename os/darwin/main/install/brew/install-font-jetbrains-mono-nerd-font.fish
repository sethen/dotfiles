#!/usr/bin/env fish

function install-font-jetbrains-mono-nerd-font
    running-message install-font-jetbrains-mono-nerd-font

    # what kitty.conf's symbol_map routes the nerd font ranges to. without it kitty
    # falls back to whatever it finds, and icons render as boxes or the wrong glyph
    brew-cask-install-package font-jetbrains-mono-nerd-font
end
