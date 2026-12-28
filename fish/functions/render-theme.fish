#!/usr/bin/env fish

# write theme/colors.toml into the configs that cannot read it themselves.
#
#   render-theme           rewrite whatever is out of date
#   render-theme --check   only report it, and fail if anything is
#
# theme/templates mirrors the repo. {{blue}} in a template becomes #89b4fa, and
# {{blue.hex}} becomes 89b4fa. When the target has a render-theme block, marked with
# >>> and <<<, only what is between the marks is replaced; otherwise the template is
# the whole file.
function render-theme
    argparse c/check -- $argv
    or return 1

    set -l theme (theme-directory)
    set -l repo (path dirname $theme)
    set -l find
    set -l values

    for line in (string match -r '^\w+ = "#[0-9a-f]{6}"' <$theme/colors.toml)
        set -l parts (string match -rg '^(\w+) = "#(\w+)"' -- $line)

        set -a find "{{$parts[1]}}" "{{$parts[1].hex}}"
        set -a values "#$parts[2]" $parts[2]
    end

    if test (count $find) -eq 0
        error-message "render-theme: no colors in $theme/colors.toml"

        return 1
    end

    set -l stale 0

    set -l templates (path filter -f $theme/templates/** | path sort)

    if test (count $templates) -eq 0
        error-message "render-theme: no templates in $theme/templates"

        return 1
    end

    for template in $templates
        set -l name (string replace -- $theme/templates/ '' $template)
        set -l target $repo/$name
        set -l body (cat $template)

        for i in (seq (count $find))
            set body (string replace -a -- $find[$i] $values[$i] $body)
        end

        # a misspelled name would otherwise end up in the config as it is
        set -l unknown (string match -r '\{\{[\w.]+\}\}' -- $body)

        if test (count $unknown) -gt 0
            error-message "render-theme: $name: no such color: $unknown"

            return 1
        end

        if not test -f $target
            error-message "render-theme: $name has a template but does not exist"

            return 1
        end

        set -l current (cat $target)
        set -l begin 0
        set -l finish 0

        for i in (seq (count $current))
            string match -qr '^\s*(#|--) >>> render-theme' -- $current[$i]; and set begin $i
            string match -qr '^\s*(#|--) <<< render-theme' -- $current[$i]; and set finish $i
        end

        if test $begin -gt 0 -a $finish -gt $begin
            set body $current[1..$begin] $body $current[$finish..-1]
        else if test $begin -gt 0 -o $finish -gt 0
            # writing the block out as the whole file would lose the rest of it
            error-message "render-theme: $name has only one of its two marks"

            return 1
        end

        if test "$(string join \n -- $body)" = "$(string join \n -- $current)"
            continue
        end

        set stale (math $stale + 1)

        if set -q _flag_check
            error-message "$name is out of date, run render-theme"
        else
            printf '%s\n' $body >$target
            or return 1

            information-message "wrote $name"
        end
    end

    if test $stale -eq 0
        success-message "theme is up to date"
    else if set -q _flag_check
        return 1
    end
end
