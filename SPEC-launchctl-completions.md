# Spec Delta: launchctl-completions — universal shell plugin

Status: implemented (amended 2026-12-18: Fish in scope, shims kept one release,
name `launchctl-completions`, Bash 3.2 warns and skips)

Implementation notes:
- The Bash engine used `compgen -V`, which needs Bash 5.3. It now uses
  `mapfile`, so the stated 4.3 floor holds.
- The `Compgen` typo in `config` raised "command not found" and is fixed.
  That is the only Bash candidate change.

## Objective

Repackage `launchctl` completion as **launchctl-completions**: one plugin that
loads correctly whichever shell (Bash, Zsh, Fish) or plugin manager sources it,
instead of separate artifacts with separate install stories.

Users:
- Zsh users on Sheldon, Oh My Zsh, zinit, antidote, zplug, or plain `source`.
- Bash users, with or without `bash-completion`, or with plain `source`.
- Fish users with Fisher or plain `source`.

Success means one install line per manager, with no `use = [...]` override and no
shell-specific file picking.

## Current Behavior

See `README.md` at `7d59e7e`.

| Artifact | Shell | Loaded by |
|---|---|---|
| `launchctl-completion.plugin.zsh` | Zsh | Sheldon with an explicit `use`; prepends repo to `fpath`, `compdef` if available |
| `_launchctl` | Zsh | autoloaded compsys function (`#compdef launchctl`) |
| `launchctl-completion.sh` | Bash | manual `source`; `complete -F _launchctl2 launchctl` |
| `tests/test-completion.zsh` | Zsh | `zsh tests/test-completion.zsh` (mocked commands + zpty smoke test) |

Fish 4.x bundles a `launchctl.fish` completion. It completes static
subcommands only, with no domain, service, or label targets.

Known defects carried by the Bash script:
- Its shebang is `#!/usr/local/bin/bash`.
- It writes debug output to `/tmp/debug.log` through `log()`.
- It needs Bash ≥ 4.3 (`readarray`, `local -n`), but stock macOS `/bin/bash` is 3.2.57.
- It has no tests.

## Decisions

1. **Scope is completion only.** There is no wrapper CLI. The project and
   plugin name is `launchctl-completions`.
2. **Supported shells:** Bash, Zsh, and Fish.
3. **Each shell keeps its own engine.**
   - Zsh stays native compsys, Bash stays `complete -F`, and Fish uses native
     `complete`. There is no shared cross-shell parser and no polyglot file.
   - The Fish engine reproduces the Zsh engine's candidate set.
4. **The completed command stays `launchctl`.**
   - The Zsh function stays `_launchctl`, because `#compdef` requires it.
   - The Bash function also becomes `_launchctl`.
   - Internal helpers are prefixed `__launchctl_completions_`.
5. **Deprecated shims.** `launchctl-completion.plugin.zsh` and
   `launchctl-completion.sh` (singular) stay for one release as **silent**
   shims that delegate to the new entries.
   - Silent, because Sheldon's default `*.plugin.zsh` glob and zinit/antidote
     name matching on an un-renamed repo can pick up the shim *and* the new
     entry automatically. A warning would fire for users who did nothing wrong.
   - The deprecation is announced in the README instead.
6. **Bash < 4.3:** print one warning line on stderr, return 0, and register nothing.
7. **The repo slug is your call.**
   - Install snippets use `lvwvm/launchctl-completion` until the repo is
     renamed.
   - The plugin name inside configs is `launchctl-completions`.

## New Behavior

### Layout

```
launchctl-completions.sh            → universal Bash/Zsh entry: detects shell, delegates
launchctl-completions.plugin.zsh    → Zsh entry; Sheldon/OMZ/zinit/antidote/zplug match it by name
launchctl-completions.plugin.bash   → Bash entry (bash-it convention, plain `source`)
launchctl-completions.fish          → Fish entry for plain `source` (not for Fisher)
zsh/_launchctl                      → Zsh engine (moved from ./_launchctl)
bash/launchctl                      → Bash engine (refactored from launchctl-completion.sh)
completions/launchctl.fish          → Fish engine; Fisher installs it from completions/
launchctl-completion.plugin.zsh     → deprecated shim → launchctl-completions.plugin.zsh
launchctl-completion.sh             → deprecated shim → launchctl-completions.sh
tests/lib/mocks/                    → shared mock launchctl/ps/dscl/printenv on PATH
tests/test-zsh.zsh                  → existing Zsh suite, repointed
tests/test-bash.bash                → new Bash suite
tests/test-fish.fish                → new Fish suite
tests/test-entry.sh                 → entry-point matrix
tests/run.sh                        → runs every suite; non-zero on any failure
```

`functions/`, `conf.d/` and `completions/` contain only Fish files, because
Fisher copies those directories into the Fish config. The Zsh and Bash engines
therefore live in `zsh/` and `bash/`.

### Entry-point contracts

All entry points are sourced, never executed. They:
- never call `exit`,
- never write to stdout,
- are idempotent: sourcing twice leaves the same state as sourcing once.

`launchctl-completions.sh`:
- `$ZSH_VERSION` set → source `launchctl-completions.plugin.zsh`.
- `$BASH_VERSION` set → source `launchctl-completions.plugin.bash`.
- Any other shell → return 0 silently.
- Fish cannot source POSIX syntax. Fish users source the `.fish` entry instead,
  and the README says so.

`launchctl-completions.plugin.zsh`:
- Prepends `zsh/` to `fpath` once.
- `autoload -Uz _launchctl`.
- Calls `compdef _launchctl launchctl` if `compdef` exists. Otherwise the later
  `compinit` registers it from `fpath`.
- Never runs `compinit`.

`launchctl-completions.plugin.bash`:
- The file must **parse** under Bash 3.2, so it uses no 4.x syntax.
- If `BASH_VERSINFO` < 4.3, prints one stderr warning and returns 0.
- If `bash-completion` v2 is loaded (`__load_completion` exists), registers a
  lazy `complete -F` stub that sources `bash/launchctl` on the first
  `launchctl <TAB>`.
- Otherwise sources `bash/launchctl` directly.

`launchctl-completions.fish`:
- Prepends `completions/` to `fish_complete_path` once.
- If `launchctl` completions are already loaded, for example the bundled ones,
  runs `complete -e launchctl` and sources the engine.
- Fisher users need no entry. Fisher copies `completions/launchctl.fish` to
  `~/.config/fish/completions/`, which takes precedence over Fish's bundled
  completion.

### Bash engine cleanup (behavior-preserving)

- Remove `log()` and every `/tmp/debug.log` write.
- Drop the shebang.
- Rename `_launchctl2` → `_launchctl` and `__launchctl_*` → `__launchctl_completions_*`.
- Keep every candidate list the same.

### Fish engine

- Completes the same positions as the Zsh engine:
  - subcommands with descriptions,
  - domain targets (`system`, `gui/<uid>`, `user/<uid>`, `login/<asid>`, `pid/<pid>`),
  - service targets (`<domain>/<label>`),
  - started/stopped label filters,
  - per-subcommand flags,
  - umask and env-var arguments,
  - plist paths,
  - nested commands (`asuser`, `bsexec`).
- Uses the same discovery commands. A missing tool yields no candidates, never
  an error.

## Commands

```
Test (all):   sh tests/run.sh
Test (zsh):   zsh tests/test-zsh.zsh
Test (bash):  bash tests/test-bash.bash         # bash ≥ 4.3 (Homebrew 5.3)
Test (fish):  fish --no-config tests/test-fish.fish
Entry matrix: sh tests/test-entry.sh             # zsh 5.9, bash 5.3, /bin/bash 3.2.57, fish 4.x
```

Linting is not wired, because shellcheck is not installed (see Ask first).

## Code Style

Follow the existing `_launchctl` style:
- Two-space indent.
- `local` for every variable.
- `command` prefix for external tools.
- Stderr is silenced on discovery commands.
- A missing tool means no candidates.

```zsh
__launchctl_completions_list_uids() {
  command dscl . -list /Users UniqueID 2>/dev/null | awk '{print $2}' | sort -n
}
```

```fish
function __launchctl_completions_list_uids
    command dscl . -list /Users UniqueID 2>/dev/null | awk '{print $2}' | sort -n
end
```

## Testing Strategy

- **Shared mocks:** `tests/lib/mocks/` holds stub `launchctl`, `ps`, `dscl` and
  `printenv` executables, prepended to `PATH` by every suite.
- **Zsh:** the existing suite moves to `tests/test-zsh.zsh`. Its assertions
  stay unchanged. Only paths and the zpty `source` line change.
- **Bash:**
  - Drive `_launchctl` through `COMP_WORDS`, `COMP_CWORD` and `COMP_LINE`,
    and assert on `COMPREPLY`.
  - Mirror the Zsh suite's cases: subcommands, domain and service targets,
    started/stopped filters, flags, umask, env vars.
- **Fish:**
  - Prepend `completions/` to `fish_complete_path` and assert on
    `complete -C "launchctl …"` output, covering the same cases.
  - Assert that ours beats the bundled completion: `launchctl print gui/`
    yields uid candidates.
- **Entry matrix:** for each (entry, shell) pair, check:
  - registered or not, as expected,
  - empty stdout and exit status 0,
  - idempotent on a second source,
  - shims delegate silently,
  - `/bin/bash` 3.2 emits exactly one stderr line and registers nothing,
  - Sheldon's default `use` match: `launchctl-completions.plugin.zsh` exists,
    and sourcing every `*.plugin.zsh` in the repo is still idempotent.
- All suites run offline. A final check against real `launchctl` is manual.

## Success Criteria

1. These configs load completion with no `use` override:
   - Sheldon: `[plugins.launchctl-completions] github = "lvwvm/launchctl-completion"`
   - zinit: `zinit light lvwvm/launchctl-completion`
   - antidote: `lvwvm/launchctl-completion`
   - Oh My Zsh: clone to `$ZSH_CUSTOM/plugins/launchctl-completions` and set
     `plugins=(launchctl-completions)`
   - Fisher: `fisher install lvwvm/launchctl-completion`
2. Manual sourcing:
   - `source launchctl-completions.sh` works from `.zshrc` (Zsh 5.9) and
     `.bashrc` (Bash 5.x).
   - `source launchctl-completions.fish` works from `config.fish`
     (Fish ≥ 3.4).
   - In all three, `launchctl <TAB>` lists subcommands.
3. Fish dynamic targets beat the bundled completion: `launchctl print gui/<TAB>`
   offers uids.
4. Under `/bin/bash` 3.2, sourcing writes exactly one warning line to stderr,
   returns 0, and leaves the shell usable.
5. Every candidate the current Zsh and Bash implementations produce is still
   produced, and Fish produces the same set.
6. No file writes to `/tmp/debug.log`. No entry point writes to stdout or calls
   `exit`.
7. The old Sheldon config (`use = ["launchctl-completion.plugin.zsh"]`) and
   `source launchctl-completion.sh` keep working silently.
8. The README:
   - documents install for every manager above,
   - covers Bash with and without bash-completion,
   - has a deprecation and migration note for the old file names.

## Boundaries

Deltas only; everything else inherits.
- **Always:**
  - Run `sh tests/run.sh` before every commit.
  - Keep README snippets in sync with the layout.
- **Ask first:**
  - Adding `shellcheck` as a dev dependency.
  - Adding CI.
  - Renaming the GitHub repo.
  - Removing the shims. Planned for the next release, in a separate change.
- **Never:**
  - Change which Bash or Zsh candidates are completed in this change.
  - Run `compinit` from the plugin.
  - Call `exit` in a sourced file.
  - Put non-Fish files in `functions/`, `conf.d/` or `completions/`.

## Out of Scope (Deferred)

- A wrapper CLI on top of `launchctl`: not requested.
- Bash TODOs:
  - sudo-style nested completion.
  - nospace after directories.
  - Listing asids, xpc-tokens, xsc-names, and port-names.

  These change behavior and belong in their own delta.
- A coverage audit against current `launchctl help`: behavior change, separate delta.
- Caching of label and service discovery: performance, separate delta.
- Removing the deprecated shims: next release.
- Bash: completing `system/<label>` service targets. The Bash engine has never
  offered them; Zsh and Fish do.
- Rewriting the Bash engine for Bash 3.2.
