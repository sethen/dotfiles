#!/usr/bin/env fish

function make-symlink
    set -l src $argv[1]
    set -l dest $argv[2]

    if test -z "$src"; or test -z "$dest"
        error-message "make-symlink: requires source and destination arguments"
        return 1
    end

    if not test -e $src
        error-message "make-symlink: source does not exist: $src"
        return 1
    end

    # leave a link that is already right alone. deleting and recreating it on
    # every run leaves a moment where the file is missing, and hyprland, which
    # reloads when a config file changes, reloads in that gap and reports the
    # file as not found
    if test -L $dest; and test (readlink $dest) = $src
        success-message "$dest already linked"
        return
    end

    if test -L $dest
        # a link holds nothing of its own, so it can just go
        if not rm $dest
            error-message "failed to remove old link $dest"
            return 1
        end
    else if test -e $dest
        # a parent directory that is itself a link into the repo makes dest the
        # very file it should link to, and moving that would take it out of git
        if test (path resolve $dest) = (path resolve $src)
            error-message "make-symlink: $dest is already $src, through a linked parent directory"
            return 1
        end

        # a real file or directory was here before the dotfiles were. move it aside
        # rather than deleting it: on a first run it is the only copy
        set -l backup $dest.backup-(date +%Y%m%d-%H%M%S)

        if test -e $backup; or not mv $dest $backup
            error-message "failed to back up $dest, leaving it alone"
            return 1
        end

        information-message "moved existing $dest to $backup"
    end

    if not ln -sfnv $src $dest
        error-message "failed to symlink $src -> $dest"
        return 1
    end
end
