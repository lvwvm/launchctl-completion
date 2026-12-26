#!/usr/bin/env zsh

root=${0:A:h:h}
mocks=$root/tests/lib/mocks
plugin=$root/launchctl-completions.plugin.zsh
tmp_dir=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp_dir"' EXIT
failures=0
typeset -ga captured

fail() {
  print -ru2 -- "not ok: $*"
  (( failures++ ))
}

assert_equal() {
  local expected=$1 actual=$2 description=$3
  if [[ $expected != $actual ]]; then
    fail "$description (expected '$expected', got '$actual')"
  fi
}

assert_candidate() {
  local expected=$1 candidate
  for candidate in "${captured[@]}"; do
    [[ $candidate == $expected ]] && return 0
  done
  fail "missing candidate '$expected' in: ${(j:|:)captured}"
}

assert_no_candidate() {
  local unexpected=$1 candidate
  for candidate in "${captured[@]}"; do
    [[ $candidate == $unexpected ]] && fail "unexpected candidate '$unexpected'"
  done
}

# Capture native compadd calls without requiring a completion widget.
compadd() {
  local array_name suffix= value
  local -a values
  while (( $# )); do
    case $1 in
      -a)
        array_name=$2
        values+=("${(@P)array_name}")
        shift 2
        ;;
      -S)
        suffix=$2
        shift 2
        ;;
      -f)
        shift
        ;;
      --)
        shift
        values+=("$@")
        break
        ;;
      -*)
        shift
        ;;
      *)
        values+=("$1")
        shift
        ;;
    esac
  done
  if [[ -n $suffix ]]; then
    local -a suffixed
    for value in "${values[@]}"; do
      suffixed+=("$value$suffix")
    done
    values=("${suffixed[@]}")
  fi
  captured+=("${values[@]}")
}

_describe() {
  captured+=("${commands[@]%%:*}")
}

_files() {
  captured+=('<files>')
}

_normal() {
  captured+=("normal:$CURRENT:${(j:|:)words}")
}

check_plugin_loading() {
  local result
  result=$(zsh -f -c 'source "$1"; autoload -Uz compinit; compinit -u -d "$2"; print -r -- "${_comps[launchctl]-missing}"' _ \
    "$plugin" "$tmp_dir/before.zcompdump")
  assert_equal _launchctl "$result" 'plugin loads before compinit'

  result=$(zsh -f -c 'autoload -Uz compinit; compinit -u -d "$2"; source "$1"; print -r -- "${_comps[launchctl]-missing}"' _ \
    "$plugin" "$tmp_dir/after.zcompdump")
  assert_equal _launchctl "$result" 'plugin loads after compinit'

  autoload -Uz compinit
  compinit -u -d "$tmp_dir/current.zcompdump"
  source "$plugin" >"$tmp_dir/source.log" 2>&1
  source "$plugin" >>"$tmp_dir/source.log" 2>&1
  if [[ -s $tmp_dir/source.log ]]; then
    fail "plugin produced output or errors: $(<"$tmp_dir/source.log")"
  fi

  local dir
  local count=0
  for dir in "${fpath[@]}"; do
    [[ $dir == $root/zsh ]] && (( count++ ))
  done
  assert_equal 1 "$count" 'repeated sourcing does not duplicate fpath entries'
  assert_equal _launchctl "${_comps[launchctl]-missing}" 'plugin registers launchctl'
}

check_subcommands() {
  local command_list
  command_list=$(command sed -n 's/.*local subcommands=(\(.*\)).*/\1/p' "$root/bash/launchctl")
  local -a expected actual
  expected=(${=command_list})
  words=(launchctl '')
  CURRENT=2
  captured=()
  _launchctl
  actual=("${captured[@]}")
  assert_equal "${(j:|:)${(o)expected}}" "${(j:|:)${(o)actual}}" 'all Bash subcommands have native completions'
}

check_mocked_executables() {
  local saved_path=$PATH
  PATH="$mocks:$PATH"

  words=(launchctl list '')
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate com.example.running
  assert_candidate com.example.stopped

  words=(launchctl enable system/)
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate system/com.example.stopped
  assert_no_candidate system/com.example.running

  words=(launchctl asuser '')
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate 501

  words=(launchctl procinfo '')
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate 42

  PATH=$saved_path
}

check_targets() {
  __launchctl_completions_list_uids() { print -l 501 502 }
  __launchctl_completions_list_pids() { print -l 7 42 }
  __launchctl_completions_list_labels() { print -l com.example.running com.example.stopped }
  __launchctl_completions_list_started() { print -l com.example.running }
  __launchctl_completions_list_stopped() { print -l com.example.stopped }

  words=(launchctl print-disabled '')
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate system
  assert_candidate user/
  assert_candidate gui/
  assert_candidate pid/

  words=(launchctl print gui/)
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate gui/501
  assert_candidate gui/502

  words=(launchctl print user/501/)
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate user/501/com.example.running
  assert_candidate user/501/com.example.stopped

  words=(launchctl enable system/)
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate system/com.example.stopped
  assert_no_candidate system/com.example.running

  words=(launchctl print-disabled user/)
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate user/501
  assert_no_candidate user/501/
}

check_command_contexts() {
  words=(launchctl kickstart -)
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate -k
  assert_candidate -p

  words=(launchctl load -S '')
  CURRENT=4
  captured=()
  _launchctl
  assert_candidate Aqua
  assert_candidate LoginWindow

  words=(launchctl load '')
  CURRENT=3
  captured=()
  _launchctl
  assert_candidate '<files>'

  words=(launchctl asuser 501 ec)
  CURRENT=4
  captured=()
  _launchctl
  assert_candidate normal:1:ec

  words=(launchctl submit -l example -- '')
  CURRENT=6
  captured=()
  _launchctl
  assert_candidate normal:1:

  words=(launchctl error posix '')
  CURRENT=4
  captured=()
  _launchctl
  assert_candidate 0
  assert_candidate 164

  __launchctl_completions_list_labels() { return 1 }
  words=(launchctl list '')
  CURRENT=3
  captured=()
  _launchctl
  assert_equal 0 "$#captured" 'missing launchctl produces no label candidates'
}

check_interactive_completion() {
  zmodload zsh/zpty || {
    fail 'zsh/zpty is unavailable'
    return
  }

  zpty -b launchctl-completion-test "zsh -f -i" || {
    fail 'could not start interactive Zsh'
    return
  }
  zpty -w launchctl-completion-test "PROMPT='P> '; autoload -Uz compinit; compinit -u -d $tmp_dir/interactive.zcompdump; source $plugin; print READ''Y"
  zpty_wait '*READY*' || fail 'interactive Zsh did not load the plugin'
  zpty -w -n launchctl-completion-test $'launchctl \t'
  zpty_wait '*READY*asuser*' && zpty_wait '*READY*dumpstate*'
  zpty -d launchctl-completion-test 2>/dev/null

  if [[ $zpty_output != *READY*asuser* || $zpty_output != *READY*dumpstate* ]]; then
    fail 'interactive Tab completion did not list native subcommands'
  fi
}

# Poll the pty until its accumulated output matches $1 or 10 seconds pass.
# `zpty -r -t` fails whenever no byte is ready yet, so a single drain loop
# stops before the child has written anything.
typeset -g zpty_output=
zpty_wait() {
  local pattern=$1 chunk deadline=$(( SECONDS + 10 ))
  while (( SECONDS < deadline )); do
    [[ $zpty_output == ${~pattern} ]] && return 0
    if zpty -r -t launchctl-completion-test chunk 2>/dev/null; then
      zpty_output+=$chunk
    else
      sleep 0.1
    fi
  done
  [[ $zpty_output == ${~pattern} ]]
}

check_plugin_loading
check_subcommands
check_mocked_executables
check_targets
check_command_contexts
check_interactive_completion

if (( failures )); then
  print -ru2 -- "$failures test(s) failed"
  exit 1
fi
print -r -- 'all completion tests passed'
