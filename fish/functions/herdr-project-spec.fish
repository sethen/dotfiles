#!/usr/bin/env fish

function herdr-project-spec --argument name
    if test -z "$name"
        error-message "usage: herdr-project-spec <name>"

        return 1
    end

    # a project is projects/<name>.json. Any other directory under
    # $DEVELOPER_DIRECTORY opens too, as an agent and nothing else, so
    # trying a repo out does not need a file first.
    set -l file (herdr-projects-directory)/$name.json
    set -l spec

    if test -f $file
        set spec (jq -c . $file)
        or begin
            error-message "herdr-project-spec: $file is not valid JSON"

            return 1
        end
    else if test -d $DEVELOPER_DIRECTORY/$name
        set -l agent claude
        set -q HERDR_DEFAULT_AGENT; and set agent $HERDR_DEFAULT_AGENT

        set spec (jq -cn --arg name $name --arg agent $agent '{label: $name, path: $name, agent: $agent}')
    else
        error-message "herdr-project-spec: no $file and no $DEVELOPER_DIRECTORY/$name"

        return 1
    end

    # paths are relative to $DEVELOPER_DIRECTORY unless absolute or under ~, so
    # the files work unchanged on any machine.
    set -l path (printf '%s' $spec | jq -r --arg name $name '.path // $name')

    switch $path
        case '/*'
        case '~' '~/*'
            set path (string replace -r '^~' $HOME -- $path)
        case '*'
            set path (path normalize $DEVELOPER_DIRECTORY/$path)
    end

    if not test -d $path
        error-message "herdr-project-spec: $name: $path does not exist"

        return 1
    end

    printf '%s' $spec | jq -c --arg name $name --arg path $path '
        .label = (.label // $name)
        | .path = $path
        | .agent = (.agent // null)
        | .tabs = (.tabs // [])
    '
end
