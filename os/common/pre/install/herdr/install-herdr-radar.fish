#!/usr/bin/env fish

function install-herdr-radar
    running-message install-herdr-radar

    if not type -q herdr
        error-message "herdr not found in PATH, skipping herdr-radar"

        return 1
    end

    # herdr/config.toml draws the spaces from what this plugin and the hook below
    # publish; without them the sidebar has rows with no names in them.
    set -l config_directory (herdr plugin config-dir hhdebb.herdr-radar 2>/dev/null)

    if herdr plugin list 2>/dev/null | string match -q '*hhdebb.herdr-radar*'
        success-message "herdr-radar already installed"
    else
        # no --yes: herdr shows what a plugin runs before it installs it
        herdr plugin install hhdebb/herdr-radar
        or return 1

        set config_directory (herdr plugin config-dir hhdebb.herdr-radar)
    end

    if test -z "$config_directory"
        error-message "herdr-radar: no config directory, so render_hook is not set"

        return 1
    end

    set -l config $config_directory/config.toml

    set -l hook "render_hook = \"$DOTFILES_DIRECTORY/herdr/radar-hook.js\""
    set -l lines
    test -f $config; and set lines (cat $config)

    if contains -- $hook $lines
        success-message "herdr-radar render_hook already set"

        return
    end

    # drop one that points at an older copy of the repo, and put ours first: below a
    # [table] it would belong to that table
    create-directory-if-not-exists $config_directory
    printf '%s\n' $hook (string match -rv '^\s*render_hook\s*=' -- $lines) >$config
    information-message "herdr-radar render_hook set to $DOTFILES_DIRECTORY/herdr/radar-hook.js"
end
