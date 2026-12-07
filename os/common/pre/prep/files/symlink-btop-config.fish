#!/usr/bin/env fish

function symlink-btop-config
    running-message symlink-btop-config

    set -l HOME_BTOP_DIRECTORY $HOME_CONFIG_DIRECTORY/btop

    # file by file rather than the whole directory, the same as herdr, so btop's
    # own runtime files never land in the repo
    #
    # an older version linked the whole directory. Remove that link (only the
    # link, never what it points to) before anything below, or every
    # destination path resolves into the repo and make-symlink deletes the
    # tracked file it is about to link to
    if test -L $HOME_BTOP_DIRECTORY
        information-message "replacing $HOME_BTOP_DIRECTORY directory link with per-file links"
        rm $HOME_BTOP_DIRECTORY
        or begin
            error-message "failed to remove $HOME_BTOP_DIRECTORY link"
            return 1
        end
    end

    create-directory-if-not-exists $HOME_BTOP_DIRECTORY/themes

    make-symlink $DOTFILES_DIRECTORY/btop/btop.conf $HOME_BTOP_DIRECTORY/btop.conf
    make-symlink $DOTFILES_DIRECTORY/btop/themes/catppuccin_mocha.theme $HOME_BTOP_DIRECTORY/themes/catppuccin_mocha.theme
end
