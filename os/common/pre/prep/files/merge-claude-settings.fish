#!/usr/bin/env fish

function merge-claude-settings
    running-message merge-claude-settings

    # merged in rather than linked: claude and herdr both write to this file, and
    # herdr's hook has this machine's home directory in it. what is in the repo wins,
    # everything else in the file stays
    set -l shared $DOTFILES_DIRECTORY/claude/settings.json
    set -l settings $HOME/.claude/settings.json

    if not type -q jq
        error-message "jq not found in PATH, skipping claude settings"

        return 1
    end

    create-directory-if-not-exists $HOME/.claude

    if not test -s $settings
        cp $shared $settings
        and success-message "wrote $settings"

        return
    end

    set -l merged (mktemp)

    if not jq -s '.[0] * .[1]' $settings $shared >$merged
        error-message "$settings is not valid json, leaving it alone"
        rm -f $merged

        return 1
    end

    if test "$(jq -S . $settings | string collect)" = "$(jq -S . $merged | string collect)"
        success-message "claude settings already up to date"
    else
        # cat, not mv: it keeps the file's permissions, and a link if it is one
        cat $merged >$settings
        and information-message "updated $settings"
    end

    rm -f $merged
end
