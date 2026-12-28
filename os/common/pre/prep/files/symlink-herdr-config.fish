#!/usr/bin/env fish

function symlink-herdr-config
    running-message symlink-herdr-config

    set -l HOME_HERDR_DIRECTORY $HOME_CONFIG_DIRECTORY/herdr

    create-directory-if-not-exists $HOME_HERDR_DIRECTORY

    # files rather than the whole directory: herdr writes its sockets, logs and
    # session state beside its config, and none of that belongs in the repo.
    make-symlink $DOTFILES_DIRECTORY/herdr/config.toml $HOME_HERDR_DIRECTORY/config.toml

    # the project layouts herdr-project builds. The directory is linked whole, so a
    # project file added later, the gitignored work ones included, needs no rerun.
    make-symlink $DOTFILES_DIRECTORY/herdr/projects $HOME_HERDR_DIRECTORY/projects
end
