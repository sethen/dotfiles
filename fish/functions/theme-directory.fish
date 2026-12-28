#!/usr/bin/env fish

function theme-directory
    # beside this file in the repo, found through wherever fish loaded it from, so
    # it works in a shell, during setup, and in another checkout
    set -l here (path resolve (functions --details theme-directory))

    path normalize (path dirname $here)/../../theme
end
