# Plan: launchctl-completions

Spec: `SPEC-launchctl-completions.md`.

## Components and dependencies

```mermaid
flowchart LR
  L[T1 layout + shared mocks] --> Z[T2 zsh entry + suite]
  L --> B[T3 bash engine cleanup + suite]
  L --> F[T6 fish engine + entry + suite]
  B --> BE[T4 bash entry]
  Z --> U[T5 universal entry + shims + matrix]
  BE --> U
  F --> U
  U --> D[T7 run.sh + README + spec status]
```

- **Sequential:** T1, then T2/T3, then T4, then T5, then T7.
- **Parallel:** T6 (Fish) only needs T1, so it can run alongside T2–T4.

## Order and rationale

1. **T1 (layout first).**
   - `git mv _launchctl zsh/_launchctl` and
     `git mv launchctl-completion.sh bash/launchctl`, to keep history.
   - Extract the mock commands from `tests/test-completion.zsh` into
     `tests/lib/mocks/`, so the Bash and Fish suites reuse identical fixtures.
2. **T2 (Zsh).** The new entry plus the repointed suite proves the move
   changed no behavior.
3. **T3 (Bash engine).** The Bash suite is written against the *current*
   engine first, which pins today's behavior. Only then come the renames and
   the `log()` removal, with the suite staying green.
4. **T4 (Bash entry).**
   - Version gate, bash-completion lazy stub, and direct-source fallback.
   - Kept separate from T3 because it must parse under 3.2, which the engine
     need not.
5. **T5 (wiring).** The universal `.sh`, both shims, and the entry matrix
   across zsh, bash 5.3, `/bin/bash` 3.2 and fish.
6. **T6 (Fish).**
   - Port the Zsh engine's dispatch (`_launchctl` case tree, nested
     `asuser`/`bsexec`) to `complete` conditions.
   - Write the Fish suite case-for-case from the Zsh suite.
7. **T7 (finish).** `tests/run.sh`, README rewrite, and spec status set to
   `implemented`.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Fish port drifts from Zsh candidate set | Fish suite mirrors Zsh suite cases one-to-one, using the same mocks |
| Bundled Fish `launchctl.fish` wins over ours | Suite asserts a dynamic candidate (`gui/<uid>`) that only ours produces; `.fish` entry erases then re-sources |
| Sheldon/zinit/antidote source both old shim and new entry | Shims are silent and delegate; matrix asserts sourcing every `*.plugin.zsh` is idempotent |
| `launchctl-completions.plugin.bash` fails to *parse* on 3.2 | Entry file uses POSIX-ish syntax only; matrix runs it under `/bin/bash` 3.2 |
| bash-completion lazy stub recursion / double registration | Stub replaces itself with `_launchctl` on first call; matrix checks `complete -p launchctl` after two sources |
| Renaming Bash helpers breaks an internal call | Bash suite written before the rename (T3) catches it |
| Mock-only tests miss real `launchctl` output drift | Manual macOS check at T7 checkpoint (`launchctl print gui/$UID/<TAB>` in each shell) |

## Verification checkpoints

- **After T2:** `zsh tests/test-zsh.zsh` is green.
- **After T4:** the Bash suite is green under bash 5.3, and
  `/bin/bash -c 'source launchctl-completions.plugin.bash'` prints one stderr
  line and exits 0.
- **After T5:** `sh tests/test-entry.sh` is green.
- **After T6:** `fish --no-config tests/test-fish.fish` is green.
- **After T7:** `sh tests/run.sh` is green. Then a manual `<TAB>` check in all
  three shells against real `launchctl`.
