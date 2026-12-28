#!/usr/bin/env fish

function herdr-agent-name --argument base
    if test -z "$base"
        error-message "usage: herdr-agent-name <base>"

        return 1
    end

    # herdr wants [a-z][a-z0-9_-]{0,31}, unique among live agents. Leave room for
    # a -NN suffix when the project already has an agent running.
    set -l name (string lower -- $base | string replace -ra '[^a-z0-9_-]+' '-' | string sub -l 28 | string trim -c '-')

    if not string match -qr '^[a-z]' -- $name
        set name a-$name
    end

    set -l taken (herdr agent list 2>/dev/null | jq -r '.result.agents[]?.name // empty')
    set -l candidate $name
    set -l n 2

    while contains -- $candidate $taken
        set candidate $name-$n
        set n (math $n + 1)
    end

    echo $candidate
end
