#!/usr/bin/env fish

function theme-color --argument-names name
    # usage: theme-color <name>. prints a colour from theme/colors.toml as #rrggbb
    if test -z "$name"
        error-message "usage: theme-color <name>"

        return 1
    end

    # not jq or a toml parser: setup prompts use this before mise has installed any
    set -l colors (theme-directory)/colors.toml
    set -l color (string match -rg "^$name = \"(#[0-9a-f]{6})\"" <$colors)

    if test -z "$color"
        error-message "theme-color: no $name in theme/colors.toml"

        return 1
    end

    echo $color
end
