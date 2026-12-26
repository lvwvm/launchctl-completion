#!/bin/sh
# Run every suite; exit non-zero if any fails. Usage: sh tests/run.sh
# A suite whose shell is not installed fails rather than being skipped.

root=$(cd "$(dirname "$0")/.." && pwd)
. "$root/tests/lib/find-bash.sh"
status=0

run() {
  printf '== %s\n' "$*"
  "$@" || status=1
}

run zsh "$root/tests/test-zsh.zsh"
if [ -n "${BASH5-}" ]; then
  run "$BASH5" "$root/tests/test-bash.bash"
else
  echo 'not ok: no Bash >= 4.3 found (set BASH5)' >&2
  status=1
fi
run fish --no-config "$root/tests/test-fish.fish"
run sh "$root/tests/test-entry.sh"

exit $status
