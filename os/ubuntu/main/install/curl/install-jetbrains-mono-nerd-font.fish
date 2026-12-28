#!/usr/bin/env fish

function install-jetbrains-mono-nerd-font
    running-message install-jetbrains-mono-nerd-font

    # what kitty.conf's symbol_map routes the nerd font ranges to. without it kitty
    # falls back to whatever it finds, and icons render as boxes or the wrong glyph.
    # ubuntu does not package it, so it comes from the nerd fonts release
    set -l FONT_DIRECTORY $HOME/.local/share/fonts/JetBrainsMonoNerdFont

    if test -f $FONT_DIRECTORY/JetBrainsMonoNerdFont-Regular.ttf
        success-message "jetbrains mono nerd font already installed"

        return
    end

    information-message "installing jetbrains mono nerd font"

    set -l archive (mktemp)

    if not curl -fsSL -o $archive https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
        error-message "failed to download jetbrains mono nerd font"
        rm -f $archive

        return 1
    end

    create-directory-if-not-exists $FONT_DIRECTORY

    if not tar -xJf $archive -C $FONT_DIRECTORY
        error-message "failed to unpack jetbrains mono nerd font"
        rm -f $archive

        return 1
    end

    rm -f $archive
    fc-cache -f $FONT_DIRECTORY
end
