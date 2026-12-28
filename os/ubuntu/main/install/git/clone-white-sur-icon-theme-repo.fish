#!/usr/bin/env fish

function clone-white-sur-icon-theme-repo
    running-message install-white-sur-icon-theme-repo

    if test -z (dconf read /org/gnome/desktop/interface/icon-theme | grep "'WhiteSur-dark'")
        information-message "cloning white sur icon theme repo"

        # a directory of its own, and no cd: the steps after this run from wherever
        # this leaves the shell
        set -l clone (mktemp -d)

        if not git clone --depth 1 git@github.com:vinceliuice/WhiteSur-icon-theme.git $clone
            error-message "failed to clone white sur icon theme"
            rm -rf $clone

            return 1
        end

        env -C $clone ./install.sh

        rm -rf $clone
    else
        success-message "white sur icon theme repo already cloned"
    end
end
