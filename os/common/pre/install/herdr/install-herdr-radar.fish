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

    if not test -f $config; or not string match -qr '^\s*render_hook\s*=' <$config
        create-directory-if-not-exists $config_directory
        printf 'render_hook = "%s"\n' $DOTFILES_DIRECTORY/herdr/radar-hook.js >>$config
    end
end
