#!/usr/bin/env fish

# usage: fish tests/check.fish
#
# parses every config and tests the helpers that touch files. nothing outside a
# temporary home directory is written. needs jq, python 3.11+, node, and nvim or luajit.

set -g repo (path dirname (path dirname (path resolve (status filename))))
set -g failed 0

function check --argument-names name
    # usage: check <name> <command...>
    if set -l output ($argv[2..-1] 2>&1)
        echo "ok    $name"
    else
        echo "FAIL  $name"
        printf '      %s\n' $output
        set -g failed (math $failed + 1)
    end
end

function each-file --argument-names pattern
    # usage: each-file <pattern> <command...>, run on every tracked file that matches
    # not the theme templates: {{blue}} is no valid value until render-theme fills it in
    set -l files (git -C $repo ls-files -co --exclude-standard -- $pattern ':!theme/templates')
    set -l bad 0

    # a pattern that matches nothing would otherwise pass
    if test (count $files) -eq 0
        echo "no files match $pattern"

        return 1
    end

    for file in $files
        test -f $repo/$file; or continue

        if not $argv[2..-1] $repo/$file
            echo "^ $file"
            set bad 1
        end
    end

    return $bad
end

function parse-lua --argument-names file
    if type -q luajit
        luajit -bl $file >/dev/null
    else
        nvim --clean --headless -c "lua local f, e = loadfile([[$file]]); if not f then io.stderr:write(e); vim.cmd('cq') end" -c 'qa!'
    end
end

function parse-toml --argument-names file
    python3 -I -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' $file
end

function parse-python --argument-names file
    python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' $file
end

check "fish files parse" each-file '*.fish' fish -n
check "lua files parse" each-file '*.lua' parse-lua
check "json files parse" each-file '*.json' jq empty
check "toml files parse" each-file '*.toml' parse-toml
check "python files parse" each-file '*.py' parse-python
check "js files parse" each-file '*.js' node --check

# from here on, the functions themselves, in a home directory of their own
set -g sandbox (path resolve (mktemp -d))
set -gx HOME $sandbox/home
set -gx DOTFILES_DIRECTORY $repo
set -gx DEVELOPER_DIRECTORY $sandbox/developer
mkdir -p $HOME $DEVELOPER_DIRECTORY/dotfiles
set -p fish_function_path $repo/fish/functions $repo/os/common/**/

check "theme files are up to date" render-theme --check

function backs-up-a-real-file
    echo source >$sandbox/source
    echo mine >$sandbox/config
    make-symlink $sandbox/source $sandbox/config
    or return 1

    set -l backup $sandbox/config.backup-*
    test (readlink $sandbox/config) = $sandbox/source
    and test (count $backup) -eq 1
    and test (cat $backup) = mine
end

function relinking-changes-nothing
    make-symlink $sandbox/source $sandbox/config
    set -l backup $sandbox/config.backup-*
    test (count $backup) -eq 1
end

function never-moves-the-source
    mkdir $sandbox/tracked
    echo tracked >$sandbox/tracked/file
    ln -s $sandbox/tracked $sandbox/linked

    not make-symlink $sandbox/tracked/file $sandbox/linked/file
    and test (cat $sandbox/tracked/file) = tracked
end

check "make-symlink backs up a real file" backs-up-a-real-file
check "make-symlink leaves a correct link alone" relinking-changes-nothing
check "make-symlink never moves its own source" never-moves-the-source

function messages-stay-off-stdout
    test -z "$(error-message hi 2>/dev/null; success-message hi 2>/dev/null)"
end

check "messages go to stderr" messages-stay-off-stdout

function keeps-other-claude-settings
    mkdir -p $HOME/.claude
    echo '{"theme": "light", "hooks": {"Stop": []}}' >$HOME/.claude/settings.json
    merge-claude-settings
    and jq -e '.theme == "dark" and .hooks.Stop == []' $HOME/.claude/settings.json
end

function leaves-broken-claude-settings
    echo '{broken' >$HOME/.claude/settings.json

    not merge-claude-settings
    and test (cat $HOME/.claude/settings.json) = '{broken'
end

check "claude settings merge" keeps-other-claude-settings
check "broken claude settings are left alone" leaves-broken-claude-settings

function every-project-resolves
    mkdir -p $HOME/.config/herdr
    ln -s $repo/herdr/projects $HOME/.config/herdr/projects

    # tracked ones only: work projects are ignored, and their paths are not here
    for file in (git -C $repo ls-files -co --exclude-standard -- 'herdr/projects/*.json')
        test -f $repo/$file; or continue
        mkdir -p $DEVELOPER_DIRECTORY/(jq -r .path $repo/$file)
        herdr-project-spec (path change-extension '' (path basename $file))
        or return 1
    end
end

check "herdr projects resolve" every-project-resolves

rm -rf $sandbox

if test $failed -gt 0
    echo "$failed failed"
    exit 1
end

echo "all passed"
