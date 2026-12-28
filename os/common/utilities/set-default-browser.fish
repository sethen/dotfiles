#!/usr/bin/env fish

function set-default-browser
    # usage: set-default-browser <desktop file>, linux only
    if test (count $argv) -ne 1
        error-message "usage: set-default-browser <desktop file>"

        return 1
    end

    # web links and html files are separate handlers. xdg-mime only writes
    # mimeapps.list, so this is safe to run before a queued browser is installed
    for type in x-scheme-handler/http x-scheme-handler/https text/html
        if test "$(xdg-mime query default $type)" = $argv[1]
            success-message "$argv[1] already opens $type"
        else
            information-message "setting $argv[1] to open $type"

            xdg-mime default $argv[1] $type
        end
    end
end
