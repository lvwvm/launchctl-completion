() {
  local plugin_dir="${1:A:h}"
  if (( ${fpath[(I)$plugin_dir]} == 0 )); then
    fpath=("$plugin_dir" "${fpath[@]}")
  fi

  autoload -Uz _launchctl
  if (( $+functions[compdef] )); then
    compdef _launchctl launchctl
  fi
} "${${(%):-%N}}"
