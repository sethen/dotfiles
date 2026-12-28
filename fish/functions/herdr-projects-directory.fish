#!/usr/bin/env fish

function herdr-projects-directory
    # symlinked from the dotfiles by symlink-herdr-config. herdr keeps its config
    # under ~/.config on every platform, macOS included, so this is not XDG-aware.
    echo $HOME/.config/herdr/projects
end
