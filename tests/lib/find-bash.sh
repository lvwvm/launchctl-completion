# Sourced by tests: set BASH5 to the first Bash >= 4.3 unless already set.
if [ -z "${BASH5-}" ]; then
  for candidate in /opt/homebrew/bin/bash /usr/local/bin/bash $(command -v bash); do
    if [ -x "$candidate" ] &&
      "$candidate" -c '((BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 3)))' 2>/dev/null; then
      BASH5=$candidate
      break
    fi
  done
fi
