# launchctl-completions: Fish entry point for manual `source`.
# Fisher users do not need this file; Fisher installs completions/launchctl.fish.
set -l __launchctl_completions_dir (builtin realpath (status dirname))/completions
if not contains -- $__launchctl_completions_dir $fish_complete_path
    set -g fish_complete_path $__launchctl_completions_dir $fish_complete_path
    # Replace anything already loaded, e.g. fish's bundled launchctl completion.
    source $__launchctl_completions_dir/launchctl.fish
end
