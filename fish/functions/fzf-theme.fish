#!/usr/bin/env fish

function fzf-theme
    # the value for fzf's --color, shared by the herdr pickers
    set -l colors \
        bg+:(theme-color surface0) \
        fg+:(theme-color text) \
        hl:(theme-color blue) \
        hl+:(theme-color blue) \
        prompt:(theme-color teal) \
        pointer:(theme-color pink) \
        border:(theme-color surface1)

    string join , $colors
end
