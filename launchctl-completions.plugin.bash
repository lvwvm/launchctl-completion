# shellcheck shell=bash
# launchctl-completions: Bash entry point. Source it; never execute it.
# Must stay parseable by Bash 3.2 (stock macOS /bin/bash), so no 4.x syntax.

if [ "${BASH_VERSINFO[0]:-0}" -lt 4 ] ||
  { [ "${BASH_VERSINFO[0]}" -eq 4 ] && [ "${BASH_VERSINFO[1]}" -lt 3 ]; }; then
  printf 'launchctl-completions: Bash %s is too old (4.3 or newer required); launchctl completion not loaded\n' \
    "$BASH_VERSION" >&2
  return 0
fi

__launchctl_completions_engine="${BASH_SOURCE[0]%/*}"
[ "$__launchctl_completions_engine" = "${BASH_SOURCE[0]}" ] && __launchctl_completions_engine=.
__launchctl_completions_engine="$(cd "$__launchctl_completions_engine" && pwd)/bash/launchctl"

if declare -F _launchctl >/dev/null || declare -F __launchctl_completions_lazy >/dev/null; then
  : # already loaded or registered
elif declare -F __load_completion >/dev/null; then
  # bash-completion v2 is active: defer sourcing the engine until first use.
  __launchctl_completions_lazy() {
    unset -f __launchctl_completions_lazy
    # shellcheck source=bash/launchctl
    . "$__launchctl_completions_engine" && _launchctl "$@"
  }
  complete -F __launchctl_completions_lazy launchctl
else
  # shellcheck source=bash/launchctl
  . "$__launchctl_completions_engine"
fi
