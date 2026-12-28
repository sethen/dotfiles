#!/usr/bin/env fish

function symlink-kitty-config-files
    running-message symlink-kitty-config-files

    # files rather than the whole directory: os-local.conf has to be a
    # per-machine symlink living beside the shared files, which is not possible
    # if ~/.config/kitty is itself a link into the repo.
    create-directory-if-not-exists $HOME_CONFIG_DIRECTORY/kitty

    make-symlink $DOTFILES_DIRECTORY/kitty/kitty.conf $HOME_CONFIG_DIRECTORY/kitty/kitty.conf
    make-symlink $DOTFILES_DIRECTORY/kitty/tab_bar.py $HOME_CONFIG_DIRECTORY/kitty/tab_bar.py

    # what every window opens: herdr. kitty.conf names it as startup_session.
    make-symlink $DOTFILES_DIRECTORY/kitty/herdr.kitty-session $HOME_CONFIG_DIRECTORY/kitty/herdr.kitty-session

    # kitty has no conditional include, so the platform picks the file and
    # kitty.conf includes it under a fixed name. One script for every OS rather
    # than one per platform prep directory.
    switch $SYSTEM_OS
        case darwin
            make-symlink $DOTFILES_DIRECTORY/kitty/os/darwin.conf $HOME_CONFIG_DIRECTORY/kitty/os-local.conf
        case '*'
            make-symlink $DOTFILES_DIRECTORY/kitty/os/linux.conf $HOME_CONFIG_DIRECTORY/kitty/os-local.conf
    end
end
