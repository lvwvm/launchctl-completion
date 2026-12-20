# Deprecated: use launchctl-completions.sh. Kept silent for one release.
if [ -n "${ZSH_VERSION-}" ]; then
  eval 'source "${${(%):-%x}:A:h}/launchctl-completions.sh"'
elif [ -n "${BASH_VERSION-}" ]; then
  eval '
    __launchctl_completions_shim="${BASH_SOURCE[0]%/*}"
    [ "$__launchctl_completions_shim" = "${BASH_SOURCE[0]}" ] && __launchctl_completions_shim=.
    . "$__launchctl_completions_shim/launchctl-completions.sh"
    unset __launchctl_completions_shim
  '
fi
