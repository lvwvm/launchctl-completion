#!/usr/bin/env fish
# Fish completion tests. Usage: fish --no-config tests/test-fish.fish

set -g root (builtin realpath (status dirname)/..)
set -gx PATH $root/tests/lib/mocks $PATH
# Load our completion the way Fisher does: from a directory ahead of fish's
# bundled completions, never by sourcing it directly.
set -g fish_complete_path $root/completions $fish_complete_path
set -g failures 0

function fail
    echo "not ok: $argv" >&2
    set -g failures (math $failures + 1)
end

# File completion depends on the working tree; record that it was requested.
function __fish_complete_path
    echo '<files>'
end
function __fish_complete_suffix
    echo '<files>'
end

function complete_line
    set -g captured (complete -C "$argv[1]" | string replace -r '\t.*' '')
end

function assert_candidate -a expected
    contains -- $expected $captured
    or fail "missing candidate '$expected' for '$line' in: $captured"
end

function assert_no_candidate -a unexpected
    contains -- $unexpected $captured
    and fail "unexpected candidate '$unexpected' for '$line'"
end

function check -a text
    set -g line $text
    complete_line $text
end

# Subcommands match the Bash engine's list exactly.
set -l expected (string match -rg 'local subcommands=\((.*)\)' <$root/bash/launchctl | string split ' ' | sort)
check 'launchctl '
set -l actual (printf '%s\n' $captured | sort)
test "$expected" = "$actual"
or fail 'subcommands differ from the Bash engine'

# The bundled fish completion has no dynamic targets; this proves ours won.
check 'launchctl print gui/'
assert_candidate gui/501
assert_candidate gui/1

check 'launchctl list '
assert_candidate com.example.running
assert_candidate com.example.stopped
assert_no_candidate 0x7f000001.anonymous.zsh

check 'launchctl enable system/'
assert_candidate system/com.example.stopped
assert_no_candidate system/com.example.running

check 'launchctl asuser '
assert_candidate 501

check 'launchctl procinfo '
assert_candidate 42

check 'launchctl print-disabled '
assert_candidate system
assert_candidate user/
assert_candidate gui/
assert_candidate pid/

check 'launchctl print user/501/'
assert_candidate user/501/com.example.running
assert_candidate user/501/com.example.stopped

check 'launchctl print-disabled user/'
assert_candidate user/501
assert_no_candidate user/501/

check 'launchctl kickstart -'
assert_candidate -k
assert_candidate -p

check 'launchctl kickstart -k -'
assert_candidate -p
assert_no_candidate -k

check 'launchctl load -S '
assert_candidate Aqua
assert_candidate LoginWindow

check 'launchctl load '
assert_candidate '<files>'

check 'launchctl asuser 501 ec'
assert_candidate echo

check 'launchctl submit -l example -- ec'
assert_candidate echo

check 'launchctl submit -l example '
assert_candidate --
assert_no_candidate -l

check 'launchctl debug system/x --environment '
assert_candidate LAUNCHCTL_TEST=

check 'launchctl error posix '
assert_candidate 0
assert_candidate 164

check 'launchctl config system umask 02'
assert_candidate 022

check 'launchctl getenv '
assert_candidate LAUNCHCTL_TEST

function __launchctl_completions_list_labels
    return 1
end
check 'launchctl list '
test (count $captured) -eq 0
or fail 'missing launchctl produces no label candidates'

if test $failures -gt 0
    echo "$failures test(s) failed" >&2
    exit 1
end
echo 'all fish completion tests passed'
