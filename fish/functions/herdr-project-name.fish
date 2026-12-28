#!/usr/bin/env fish

function herdr-project-name --argument label
    if test -z "$label"
        error-message "usage: herdr-project-name <label>"

        return 1
    end

    # the project a workspace was opened from. A project's label does not have to be
    # the name of its file, and the label is all a workspace keeps.
    set -l files (herdr-projects-directory)/*.json

    for file in $files
        set -l name (path change-extension '' (path basename $file))

        if test (jq -r --arg name $name '.label // $name' $file 2>/dev/null | string collect) = $label
            echo $name

            return 0
        end
    end

    return 1
end
