#!/usr/bin/env bash
# Bash completion tests. Requires Bash >= 4.3. Usage: bash tests/test-bash.bash [engine]

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
engine=${1:-$root/bash/launchctl}
PATH="$root/tests/lib/mocks:$PATH"
failures=0
captured=()

fail() {
  printf 'not ok: %s\n' "$*" >&2
  failures=$((failures + 1))
}

# complete_words WORD... — run _launchctl as if the cursor ends the last word.
complete_words() {
  COMP_WORDS=("$@")
  COMP_CWORD=$(($# - 1))
  COMP_LINE="$*"
  COMP_POINT=${#COMP_LINE}
  COMPREPLY=()
  # compopt fails outside a real completion; its stderr is noise here.
  _launchctl launchctl "${COMP_WORDS[COMP_CWORD]}" "${COMP_WORDS[COMP_CWORD - 1]}" 2>/dev/null
  captured=("${COMPREPLY[@]}")
}

assert_candidate() {
  local candidate
  for candidate in "${captured[@]}"; do
    [[ $candidate == "$1" ]] && return 0
  done
  fail "missing candidate '$1' in: ${captured[*]}"
}

assert_no_candidate() {
  local candidate
  for candidate in "${captured[@]}"; do
    [[ $candidate == "$1" ]] && fail "unexpected candidate '$1'"
  done
}

# shellcheck source=../bash/launchctl
source "$engine"

complete -p launchctl 2>/dev/null | grep -q -- '-F _launchctl launchctl$' ||
  fail 'engine registers _launchctl for launchctl'

complete_words launchctl ''
assert_candidate asuser
assert_candidate dumpstate
[[ ${#captured[@]} -eq 44 ]] || fail "expected 44 subcommands, got ${#captured[@]}"

complete_words launchctl list ''
assert_candidate com.example.running
assert_candidate com.example.stopped
assert_no_candidate 0x7f000001.anonymous.zsh

# The Bash engine has never completed `system/<label>`; only uid/pid domains.
complete_words launchctl enable gui/501/
assert_candidate gui/501/com.example.stopped
assert_no_candidate gui/501/com.example.running

complete_words launchctl asuser ''
assert_candidate 501

complete_words launchctl procinfo ''
assert_candidate 42

complete_words launchctl print-disabled ''
assert_candidate system/
assert_candidate user/
assert_candidate gui/
assert_candidate pid/

complete_words launchctl print gui/
assert_candidate gui/501
assert_candidate gui/1

complete_words launchctl print user/501/
assert_candidate user/501/com.example.running
assert_candidate user/501/com.example.stopped

complete_words launchctl print-disabled user/
assert_candidate user/501
assert_no_candidate user/501/

complete_words launchctl kickstart -
assert_candidate -k
assert_candidate -p

complete_words launchctl load -S ''
assert_candidate Aqua
assert_candidate LoginWindow

complete_words launchctl error posix ''
assert_candidate 0
assert_candidate 164

complete_words launchctl getenv ''
assert_candidate LAUNCHCTL_TEST

complete_words launchctl config ''
assert_candidate system
assert_candidate user

complete_words launchctl config system umask ''
assert_candidate 022

complete_words launchctl submit -l example ''
assert_candidate --
assert_no_candidate -l

if ! grep -q debug.log "$engine"; then
  __launchctl_completions_list_labels() { return 1; }
  complete_words launchctl list ''
  [[ ${#captured[@]} -eq 0 ]] || fail 'missing launchctl produces no label candidates'
fi

if ((failures)); then
  printf '%d test(s) failed\n' "$failures" >&2
  exit 1
fi
printf 'all bash completion tests passed\n'
