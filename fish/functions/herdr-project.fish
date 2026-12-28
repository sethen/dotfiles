#!/usr/bin/env fish

# open a project as a herdr workspace, or jump to it if it is already open.
#
#   herdr-project dotfiles          build it, or focus it
#   herdr-project --no-focus gem    build or revive it in the background
#
# the layout comes from projects/<name>.json (see herdr-project-spec):
#
#   "agent"  a tab named agents, with the agent alone in it
#   "tabs"   one tab each, in order. "run" runs a command in it, "stage" types
#            one without pressing enter, for things you start by hand (servers).
#            "panes" instead tiles up to four of those in the one tab
#
# herdr restores workspaces, tabs, panes and their labels after a restart, and
# resumes claude and opencode into their conversations, but nothing else that was
# running. Opening a project that was restored puts its commands back, and starts a
# new agent if there was no conversation to resume.
function herdr-project
    argparse n/no-focus h/help -- $argv
    or return 1

    if set -q _flag_help; or test (count $argv) -ne 1
        # set, not a command argument: an unmatched glob is an error in a command
        # but an empty list in set.
        set -l files (herdr-projects-directory)/*.json

        echo "usage: herdr-project [--no-focus] <name>" >&2
        echo "projects: "(path change-extension '' (path basename $files)) >&2

        return 1
    end

    set -l spec (herdr-project-spec $argv[1])
    or return 1

    set -l label (printf '%s' $spec | jq -r .label)
    set -l ws (herdr-workspace-id $label)

    if test -z "$ws"
        set -l focus --focus
        set -q _flag_no_focus; and set focus --no-focus

        _herdr-project-build $spec $focus
    else
        _herdr-project-revive $ws $spec

        set -q _flag_no_focus; or herdr workspace focus $ws >/dev/null
    end
end

function _herdr-project-build --argument spec focus
    set -l label (printf '%s' $spec | jq -r .label)
    set -l cwd (printf '%s' $spec | jq -r .path)
    set -l agent (printf '%s' $spec | jq -r '.agent // empty')

    set -l created (herdr workspace create --cwd $cwd --label $label $focus)
    or return 1

    set -l ws (printf '%s' $created | jq -r .result.workspace.workspace_id)
    set -l first_tab (printf '%s' $created | jq -r .result.tab.tab_id)
    set -l free_pane (printf '%s' $created | jq -r .result.root_pane.pane_id)

    set -l agent_pane

    if test -n "$agent"
        herdr tab rename $first_tab agents >/dev/null
        herdr-agent-layout $free_pane

        set agent_pane $free_pane
        set free_pane ""
    end

    for tab in (printf '%s' $spec | jq -c '.tabs[]')
        set -l tab_label (printf '%s' $tab | jq -r .label)
        set -l pane

        if test -n "$free_pane"
            # no agent, so the workspace's own first tab becomes the first one
            # declared rather than sitting in front of it as an empty shell.
            herdr tab rename $first_tab $tab_label >/dev/null

            set pane $free_pane
            set free_pane ""
        else
            # --no-focus keeps the first tab the one you land on
            set pane (
                herdr tab create --workspace $ws --cwd $cwd --label $tab_label --no-focus \
                | jq -r .result.root_pane.pane_id
            )
        end

        _herdr-project-tile $pane $cwd $tab
    end

    _herdr-project-mark $ws $label

    # last, because it can wait half a minute for the agent's prompt: stopped there,
    # the project still has all of its tabs.
    if test -n "$agent_pane"
        herdr-agent-start (herdr-agent-name $label) $agent $agent_pane
    end
end

function _herdr-project-tile --argument pane cwd tab
    # fill a tab: one pane, or up to four tiled two by two when it has "panes".
    #
    #   1 | 2
    #   --+--
    #   3 | 4
    set -l commands (printf '%s' $tab | jq -c '(.panes // [.])[]')
    set -l tiles $pane

    if test (count $commands) -gt 4
        error-message "herdr-project: a tab holds at most 4 panes"

        return 1
    end

    for i in (seq (count $commands))
        # the first has the tab's own pane. Not `seq 2 ...`, which counts down from 2
        # to 1 on macOS when there is only one.
        test $i -eq 1; and continue

        set -l from $tiles[1]
        set -l direction right

        if test $i -gt 2
            set from $tiles[(math $i - 2)]
            set direction down
        end

        set -a tiles (
            herdr pane split --pane $from --direction $direction --ratio 0.5 --cwd $cwd --no-focus \
            | jq -r .result.pane.pane_id
        )
    end

    for i in (seq (count $commands))
        # each pane carries its label: after a restart that is how
        # _herdr-project-revive finds which command belongs in it.
        herdr pane rename $tiles[$i] (printf '%s' $commands[$i] | jq -r .label) >/dev/null
        _herdr-project-apply $tiles[$i] $commands[$i]
    end
end

function _herdr-project-revive --argument ws spec
    set -l label (printf '%s' $spec | jq -r .label)

    # the mark is a metadata token, and herdr does not persist those. If it is
    # still there this server has already set the workspace up, and anything sitting
    # at a bare shell was stopped on purpose.
    if herdr workspace get $ws | jq -e '.result.workspace.tokens.project' >/dev/null
        return 0
    end

    set -l tabs (herdr tab list --workspace $ws | jq -c '[.result.tabs[] | {key: .tab_id, value: .label}] | from_entries')
    set -l panes (
        herdr pane list --workspace $ws \
        | jq -c --argjson tabs $tabs '[.result.panes[] | {pane_id, label, tab: $tabs[.tab_id]}]'
    )

    if not printf '%s' $panes | jq -e 'any(.[]; .label != null)' >/dev/null
        # opened by hand or by an older script under the same name, so there is
        # nothing to go on. Say so rather than guess.
        information-message "herdr-project: workspace $label was not built by herdr-project; close it to rebuild"

        _herdr-project-mark $ws $label

        return 0
    end

    # shared by all the panes, so a few that are really busy do not add up
    set -l deadline (math (date +%s) + 5)

    for command in (printf '%s' $spec | jq -c '.tabs[] | .label as $tab | (.panes // [.])[] | . + {tab: $tab}')
        # two tabs can each have a pane called logs, so the tab has to match too. If
        # none does the tab was renamed, and the pane's label will do when only one
        # has it.
        set -l pane (
            printf '%s' $panes | jq -r --argjson command $command '
                map(select(.label == $command.label))
                | (map(select(.tab == $command.tab))[0] // (if length == 1 then .[0] else null end))
                | .pane_id // empty
            '
        )

        test -n "$pane"; or continue

        _herdr-pane-at-shell $pane $deadline; and _herdr-project-apply $pane $command
    end

    # herdr resumes the agent itself. This only steps in if that leaves none, and in
    # the background, so that attaching does not wait for it
    set -l agent (printf '%s' $spec | jq -r '.agent // empty')
    set -l agent_pane (printf '%s' $panes | jq -r 'map(select(.label == "agent" and .tab == "agents"))[0].pane_id // empty')

    if test -n "$agent"; and test -n "$agent_pane"
        fish -c 'herdr-agent-revive $argv' $label $agent $agent_pane >/dev/null 2>&1 </dev/null &
        disown
    end

    _herdr-project-mark $ws $label
end

function _herdr-project-apply --argument pane tab
    set -l run (printf '%s' $tab | jq -r '.run // empty')
    set -l stage (printf '%s' $tab | jq -r '.stage // empty')

    # both go through the pane's interactive fish rather than replacing it, so
    # when the command exits, or is stopped, the tab is left at a prompt in the
    # project rather than closing.
    if test -n "$run"
        herdr pane run $pane $run >/dev/null
    else if test -n "$stage"
        herdr pane send-text $pane $stage >/dev/null
    end
end

function _herdr-project-mark --argument ws label
    herdr workspace report-metadata $ws --source herdr-project --token project=$label >/dev/null
end

function _herdr-pane-at-shell --argument pane deadline
    # the shell owns the terminal's foreground, so nothing is running in it. Asked
    # until the deadline, because right after a restart the shell is still going
    # through config.fish, and what that runs looks the same as a busy pane.
    while true
        herdr pane process-info --pane $pane 2>/dev/null \
            | jq -e '.result.process_info | .foreground_process_group_id == .shell_pid' >/dev/null
        and return 0

        test (date +%s) -lt $deadline; or return 1

        sleep 0.25
    end
end
