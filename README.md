# launchctl-completions

Tab completion for macOS `launchctl` in Bash, Zsh, and Fish: subcommands,
flags, domain targets (`system`, `gui/<uid>`, `user/<uid>`, `pid/<pid>`),
service targets (`gui/501/com.example.agent`), labels, plist paths, and
nested commands (`asuser`, `bsexec`, `submit --`, `debug --`).

## Install

One plugin serves every shell. The GitHub repository is
`lvwvm/launchctl-completion`.

### Zsh

Sheldon (`plugins.toml`):

```toml
[plugins.launchctl-completions]
github = "lvwvm/launchctl-completion"
```

zinit:

```zsh
zinit light lvwvm/launchctl-completion
```

antidote (`.zsh_plugins.txt`):

```text
lvwvm/launchctl-completion
```

Oh My Zsh: clone into `$ZSH_CUSTOM/plugins/launchctl-completions`, then add
`launchctl-completions` to `plugins=(...)`.

Manual: `source /path/to/launchctl-completions.sh` from `.zshrc`.

The plugin adds `zsh/` to `fpath` and registers `_launchctl`. It works whether
it is loaded before or after `compinit`, and never runs `compinit` itself.

### Bash

Requires Bash 4.3 or newer, for example Homebrew's `bash`. Add to `.bashrc`:

```bash
source /path/to/launchctl-completions.sh
```

If [bash-completion](https://github.com/scop/bash-completion) v2 is loaded
first, the completion is registered lazily and the engine is read on the first
`launchctl <Tab>`. Without it, the engine is sourced immediately.

The stock macOS `/bin/bash` (3.2) is too old. The plugin prints one warning on
stderr, registers nothing, and leaves the shell otherwise untouched.

### Fish

Fisher:

```fish
fisher install lvwvm/launchctl-completion
```

Manual: `source /path/to/launchctl-completions.fish` from `config.fish`.

Fish ships its own `launchctl` completion, which completes subcommand names
only. This one takes precedence in both install methods.

## Requirements

- macOS `launchctl`, `dscl`, and `ps` for live label, uid, and pid discovery.
  When one of them is missing, the matching candidates are left out; loading
  never fails.
- Optional: `fd` and `segment_dumper` for `launchctl plist` segment and section
  candidates.

## Migrating from `launchctl-completion`

The old entry points `launchctl-completion.plugin.zsh` and
`launchctl-completion.sh` still work. They now load the new entry points
silently, and **will be removed in the next release**. Update your
configuration:

| Before | After |
|---|---|
| Sheldon `use = ["launchctl-completion.plugin.zsh"]` | drop the `use` line; name the plugin `launchctl-completions` |
| `source launchctl-completion.sh` | `source launchctl-completions.sh` |

## Layout

| Path | Purpose |
|---|---|
| `launchctl-completions.sh` | Universal Bash/Zsh entry; detects the shell |
| `launchctl-completions.plugin.zsh` | Zsh entry (plugin managers match it by name) |
| `launchctl-completions.plugin.bash` | Bash entry: version check, lazy loading |
| `launchctl-completions.fish` | Fish entry for manual `source` |
| `zsh/_launchctl` | Zsh completion engine |
| `bash/launchctl` | Bash completion engine |
| `completions/launchctl.fish` | Fish completion engine (installed by Fisher) |

## Tests

```sh
sh tests/run.sh
```

This runs the Zsh, Bash, and Fish suites against mocked `launchctl`, `dscl`,
`ps`, and `printenv` (`tests/lib/mocks/`). It also runs an entry-point matrix
under Zsh, Bash 4.3+, `/bin/bash` 3.2, dash, and Fish. The Bash suite needs a
Bash ≥ 4.3; set `BASH5=/path/to/bash` if it is not found automatically.
