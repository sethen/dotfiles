#!/usr/bin/env fish

function symlink-colima-template
    running-message symlink-colima-template

    # colima copies _templates/default.yaml into a profile's colima.yaml the
    # first time that profile starts, so this sizes a new vm and leaves an
    # existing one alone. cpu, memory and disk can be raised later with
    # `colima start --edit`; arch, runtime, vmType and mountType are fixed at
    # creation
    set -l TEMPLATES_DIRECTORY $HOME/.colima/_templates

    create-directory-if-not-exists $TEMPLATES_DIRECTORY

    make-symlink $DOTFILES_DIRECTORY/colima/default.yaml $TEMPLATES_DIRECTORY/default.yaml
end
