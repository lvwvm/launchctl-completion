() {
  local engine_dir="${1:A:h}/zsh"
  if (( ${fpath[(I)$engine_dir]} == 0 )); then
    fpath=("$engine_dir" "${fpath[@]}")
  fi

  autoload -Uz _launchctl
  if (( $+functions[compdef] )); then
    compdef _launchctl launchctl
  fi
} "${${(%):-%x}}"
