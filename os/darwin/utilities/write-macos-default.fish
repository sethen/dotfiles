#!/usr/bin/env fish

function write-macos-default
    # usage: write-macos-default <domain> <key> <-bool|-int|-float|-string> <value>
    # sets MACOS_DEFAULTS_CHANGED when it writes, so the caller restarts the
    # apps that read these only when something actually moved
    if test (count $argv) -ne 4
        error-message "usage: write-macos-default <domain> <key> <type> <value>"
        return 1
    end

    set -l domain $argv[1]
    set -l key $argv[2]
    set -l type $argv[3]
    set -l value $argv[4]

    # `defaults read` prints booleans as 1/0, so compare in that form
    set -l expected $value
    if test "$type" = -bool
        switch $value
            case true yes 1
                set expected 1
            case '*'
                set expected 0
        end
    end

    if test "$(defaults read $domain $key 2>/dev/null)" = "$expected"
        success-message "$domain $key already $value"
        return
    end

    information-message "setting $domain $key to $value"
    defaults write $domain $key $type $value
    or begin
        error-message "failed to write $domain $key"
        return 1
    end

    set -g MACOS_DEFAULTS_CHANGED true
end
