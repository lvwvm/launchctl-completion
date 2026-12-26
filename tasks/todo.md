# Tasks: launchctl-completions

Spec: `SPEC-launchctl-completions.md`. Plan: `tasks/plan.md`.

- [x] T1: Restructure layout and extract shared mocks
  - Acceptance:
    - `zsh/_launchctl` and `bash/launchctl` exist, moved with `git mv`.
    - Repo root has no `_launchctl`.
    - `tests/lib/mocks/{launchctl,ps,dscl,printenv}` are executable stubs
      reproducing the fixtures in today's Zsh suite.
  - Verify: `git log --follow zsh/_launchctl` shows the prior history.
  - Files: `_launchctl`, `launchctl-completion.sh`, `tests/lib/mocks/*`

- [x] T2: Zsh entry and repointed Zsh suite
  - Acceptance:
    - `launchctl-completions.plugin.zsh` prepends `zsh/` to `fpath` once.
    - It autoloads `_launchctl` and calls `compdef` when available.
    - `tests/test-zsh.zsh` (renamed from `test-completion.zsh`) uses the shared
      mocks and the new entry. Its assertions are unchanged.
  - Verify: `zsh tests/test-zsh.zsh`
  - Files: `launchctl-completions.plugin.zsh`, `tests/test-zsh.zsh`

- [x] T3: Bash engine suite, then cleanup
  - Acceptance:
    - `tests/test-bash.bash` covers the same cases as the Zsh suite through
      `COMP_WORDS`/`COMP_CWORD`, and passes against the moved engine
      *before* any edits.
    - Then: `log()`, the `/tmp/debug.log` writes and the shebang are removed.
    - Then: `_launchctl2` → `_launchctl` and `__launchctl_*` →
      `__launchctl_completions_*`.
    - The suite stays green.
  - Verify: `/opt/homebrew/bin/bash tests/test-bash.bash`;
    `grep -r debug.log bash/` is empty
  - Files: `bash/launchctl`, `tests/test-bash.bash`

- [x] T4: Bash entry
  - Acceptance:
    - `launchctl-completions.plugin.bash` parses under 3.2.
    - On < 4.3 it prints one stderr line, returns 0, and registers nothing.
    - With bash-completion v2 it registers a lazy stub. Otherwise it sources
      the engine.
    - It is idempotent.
  - Verify:
    - `/bin/bash -c 'source ./launchctl-completions.plugin.bash; complete -p launchctl'`
      → one warning, no registration.
    - Same under bash 5.3 → `complete -F _launchctl launchctl`.
  - Files: `launchctl-completions.plugin.bash`

- [x] T5: Universal entry, deprecated shims, entry matrix
  - Acceptance:
    - `launchctl-completions.sh` dispatches on `ZSH_VERSION`/`BASH_VERSION`
      and is silent elsewhere.
    - `launchctl-completion.plugin.zsh` and `launchctl-completion.sh` become
      silent delegating shims.
    - `tests/test-entry.sh` covers every (entry × zsh/bash5/bash3.2/fish)
      case listed in the spec, including idempotency and the
      all-`*.plugin.zsh` case.
  - Verify: `sh tests/test-entry.sh`
  - Files: `launchctl-completions.sh`, `launchctl-completion.plugin.zsh`,
    `launchctl-completion.sh`, `tests/test-entry.sh`

- [x] T6: Fish engine, Fish entry, Fish suite
  - Acceptance:
    - `completions/launchctl.fish` offers the same candidates as `zsh/_launchctl`
      for each Zsh suite case.
    - `launchctl-completions.fish` prepends `completions/` once, and replaces
      any already-loaded `launchctl` completions.
    - The suite asserts that `launchctl print gui/` yields mocked uids, which
      beats the bundled completion.
  - Verify: `fish --no-config tests/test-fish.fish`
  - Files: `completions/launchctl.fish`, `launchctl-completions.fish`,
    `tests/test-fish.fish`

- [x] T7: Runner, docs, spec status
  - Acceptance:
    - `tests/run.sh` runs all four suites and exits non-zero on any failure.
    - The README covers:
      - Sheldon, OMZ, zinit, antidote and Fisher,
      - Bash with and without bash-completion,
      - manual `source` per shell,
      - the 3.2 note,
      - a deprecation/migration note.
    - The spec `Status:` is `implemented`.
  - Verify: `sh tests/run.sh`; manual `<TAB>` against real `launchctl` in
    zsh, bash, and fish
  - Files: `tests/run.sh`, `README.md`, `SPEC-launchctl-completions.md`
