# launchctl-completions: universal Bash/Zsh entry point. Source it; never execute it.
# Fish cannot read this file; Fish users source launchctl-completions.fish instead.
# Shell-specific expansions run through eval so other shells never parse them.

if [ -n "${ZSH_VERSION-}" ]; then
  eval 'source "${${(%):-%x}:A:h}/launchctl-completions.plugin.zsh"'
elif [ -n "${BASH_VERSION-}" ]; then
  eval '
    __launchctl_completions_root="${BASH_SOURCE[0]%/*}"
    [ "$__launchctl_completions_root" = "${BASH_SOURCE[0]}" ] && __launchctl_completions_root=.
    . "$__launchctl_completions_root/launchctl-completions.plugin.bash"
    unset __launchctl_completions_root
  '
fi
