#!/usr/bin/env fish

# type to filter the projects, and open or jump to the chosen one. Bound to
# prefix+f in herdr/config.toml, where it runs in a popup.
#
# declared projects (projects/*.json) come first, then every other git repo under
# $DEVELOPER_DIRECTORY, which open as just an agent. A dot marks the ones
# already open.
function herdr-project-pick
    set -l open (herdr workspace list 2>/dev/null | jq -r '.result.workspaces[].label')
    set -l files (herdr-projects-directory)/*.json
    set -l declared
    set -l rows

    for file in $files
        set -l name (path basename -E $file)
        set -l label (jq -r --arg name $name '.label // $name' $file)
        set -l agent (jq -r '.agent // "-"' $file)
        set -l mark '  '
        contains -- $label $open; and set mark '● '

        set -a declared $name
        set -a rows (printf '%s\t%s%-24s %s' $name $mark $name $agent)
    end

    for repo in $DEVELOPER_DIRECTORY/*/.git
        set -l name (path basename (path dirname $repo))
        contains -- $name $declared; and continue

        set -l mark '  '
        contains -- $name $open; and set mark '● '

        set -a rows (printf '%s\t%s%-24s %s' $name $mark $name repo)
    end

    test (count $rows) -gt 0; or return 0

    set -l selection (
        printf '%s\n' $rows \
        | fzf --delimiter='\t' --with-nth=2.. \
              --prompt='project  ' --pointer='▸' \
              --height=100% --layout=reverse --info=inline \
              --color='bg+:#313244,fg+:#cdd6f4,hl:#89b4fa,hl+:#89b4fa,prompt:#94e2d5,pointer:#f5c2e7,border:#45475a' \
              --border=rounded
    )
    or return 0

    herdr-project (string split -f1 \t -- $selection)
end
