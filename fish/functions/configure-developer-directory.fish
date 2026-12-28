#!/usr/bin/env fish

function configure-developer-directory
    # captured on a previous run — leave it be
    if has-user-value DEVELOPER_DIRECTORY
        return
    end

    # nothing is saved unless there was an answer: a saved value is never asked for
    # again
    set -l directory (prompt-value "developer directory (where your code lives)" $HOME/Developer)
    or return 1

    # saved in quotes, where a ~ would stay a ~
    set directory (string replace -r '^~(?=/|$)' $HOME -- $directory)

    set -gx DEVELOPER_DIRECTORY $directory
    persist-user-value DEVELOPER_DIRECTORY $DEVELOPER_DIRECTORY
end
