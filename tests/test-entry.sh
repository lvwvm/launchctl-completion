#!/bin/sh
# Entry-point matrix: every entry file under every shell it targets.
# Usage: sh tests/test-entry.sh
# Shells: ZSH (default zsh), BASH5 (first bash >= 4.3 found), BASH32 (/bin/bash),
# FISH (default fish), DASH (/bin/dash). A shell that is not installed is skipped.

root=$(cd "$(dirname "$0")/.." && pwd)
mocks=$root/tests/lib/mocks
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
failures=0

ZSH=${ZSH:-$(command -v zsh)}
BASH32=${BASH32:-/bin/bash}
FISH=${FISH:-$(command -v fish)}
DASH=${DASH:-/bin/dash}
. "$root/tests/lib/find-bash.sh"

fail() {
  printf 'not ok: %s\n' "$*" >&2
  failures=$((failures + 1))
}

# expect NAME STDOUT STDERR_LINES COMMAND... — run COMMAND in $root and compare
# its stdout exactly and the number of stderr lines.
expect() {
  name=$1 want_out=$2 want_err=$3
  shift 3
  (cd "$root" && PATH="$mocks:$PATH" "$@") >"$tmp/out" 2>"$tmp/err"
  got_out=$(cat "$tmp/out")
  got_err=$(wc -l <"$tmp/err" | tr -d ' ')
  [ "$got_out" = "$want_out" ] || fail "$name: stdout '$got_out', expected '$want_out'"
  [ "$got_err" = "$want_err" ] || fail "$name: $got_err stderr line(s), expected $want_err: $(cat "$tmp/err")"
}

skip() {
  printf 'skip: %s not found\n' "$1" >&2
}

# --- Zsh ---------------------------------------------------------------------
if [ -x "$ZSH" ]; then
  zsh_probe='autoload -Uz compinit; compinit -u -d "$TMPDIR_ZC/zcd"
for entry; do source "$entry"; source "$entry"; done
print -r -- "${_comps[launchctl]-missing}" ${#${(M)fpath:#$PWD/zsh}}'
  for entry in launchctl-completions.sh ./launchctl-completions.sh \
    "$root/launchctl-completions.plugin.zsh" launchctl-completion.plugin.zsh \
    launchctl-completion.sh; do
    expect "zsh: $entry" '_launchctl 1' 0 \
      env TMPDIR_ZC="$tmp" "$ZSH" -f -c "$zsh_probe" _ "$entry"
  done
  # Sheldon's fallback `use` glob sources every *.plugin.zsh in the repo.
  expect 'zsh: all *.plugin.zsh' '_launchctl 1' 0 \
    env TMPDIR_ZC="$tmp" "$ZSH" -f -c "$zsh_probe" _ ./*.plugin.zsh
  # Sourced before compinit: compinit must find _launchctl on fpath.
  expect 'zsh: before compinit' '_launchctl' 0 \
    env TMPDIR_ZC="$tmp" "$ZSH" -f -c 'source ./launchctl-completions.sh
autoload -Uz compinit; compinit -u -d "$TMPDIR_ZC/zcd2"; print -r -- "${_comps[launchctl]-missing}"'
else
  skip zsh
fi

# --- Bash >= 4.3 -------------------------------------------------------------
if [ -n "${BASH5-}" ]; then
  for entry in launchctl-completions.sh ./launchctl-completions.sh \
    "$root/launchctl-completions.plugin.bash" launchctl-completion.sh; do
    expect "bash: $entry" 'complete -F _launchctl launchctl' 0 \
      "$BASH5" --norc --noprofile -c 'source "$1"; source "$1"; complete -p launchctl' _ "$entry"
  done
  # bash-completion v2 present: register a lazy stub, then load on first use.
  expect 'bash: lazy with bash-completion' \
    "$(printf '%s\n' 'complete -F __launchctl_completions_lazy launchctl' \
      'complete -F _launchctl launchctl' 'asuser')" 0 \
    "$BASH5" --norc --noprofile -c '__load_completion() { :; }
source ./launchctl-completions.sh; source ./launchctl-completions.sh
complete -p launchctl
COMP_WORDS=(launchctl as); COMP_CWORD=1
__launchctl_completions_lazy launchctl as launchctl 2>/dev/null
complete -p launchctl; printf "%s\n" "${COMPREPLY[@]}"'
else
  skip 'bash >= 4.3'
fi

# --- Bash 3.2: warn once per source, register nothing, keep going ------------
if [ -x "$BASH32" ] && "$BASH32" -c '((BASH_VERSINFO[0] < 4))'; then
  for entry in launchctl-completions.sh launchctl-completions.plugin.bash launchctl-completion.sh; do
    expect "bash 3.2: $entry" 'rc=0 unregistered' 1 \
      "$BASH32" --norc --noprofile -c 'source "$1"; echo "rc=$? $(complete -p launchctl 2>/dev/null || echo unregistered)"' _ "$entry"
  done
else
  skip 'bash 3.2'
fi

# --- Other POSIX shells: silent no-op ----------------------------------------
if [ -x "$DASH" ]; then
  expect 'dash: launchctl-completions.sh' 'ok' 0 "$DASH" -c '. ./launchctl-completions.sh; echo ok'
else
  skip dash
fi

# --- Fish --------------------------------------------------------------------
if [ -x "$FISH" ]; then
  # Load fish's bundled completion first; the entry must replace it.
  expect 'fish: launchctl-completions.fish' "$(printf '%s\n' 1 gui/1 gui/1/ gui/501 gui/501/)" 0 \
    "$FISH" --no-config -c 'complete -C "launchctl " >/dev/null
source launchctl-completions.fish; source launchctl-completions.fish
contains -i -- (builtin realpath completions) $fish_complete_path
complete -C "launchctl print gui/" | string replace -r "\t.*" "" | sort'
else
  skip fish
fi

if [ "$failures" -gt 0 ]; then
  printf '%d test(s) failed\n' "$failures" >&2
  exit 1
fi
echo 'all entry-point tests passed'
