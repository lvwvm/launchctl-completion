# launchctl-completion

Completion for macOS `launchctl`, with a native Zsh implementation that can be
loaded as a [Sheldon](https://sheldon.cli.rs/) plugin. The original Bash
completion remains in `launchctl-completion.sh`.

## Zsh with Sheldon

Add the following to Sheldon's `plugins.toml`:

```toml
[plugins.launchctl-completion]
github = "lvwvm/launchctl-completion"
use = ["launchctl-completion.plugin.zsh"]
```

The explicit `use` entry selects the Zsh entry point rather than the Bash
script. The equivalent command is:

```sh
sheldon add launchctl-completion \
  --github lvwvm/launchctl-completion \
  --use 'launchctl-completion.plugin.zsh'
```

Initialize Zsh's completion system and load Sheldon from `.zshrc`:

```zsh
autoload -Uz compinit
compinit
eval "$(sheldon source)"
```

If `compinit` is already initialized elsewhere, keep that setup and load
Sheldon as usual. The plugin also supports being sourced before `compinit`; it
adds `_launchctl` to `fpath` so the later initialization can register it. The
plugin does not run `compinit` itself.

## Requirements

- macOS `launchctl` for live service, domain, and label discovery.
- Zsh with the standard `compsys` completion system.
- Sheldon for the plugin-manager installation above.
- Optional: `fd` and `segment_dumper` for `launchctl plist` segment/section
  candidates. Other completion features do not require these tools.

The completion uses `dscl`, `ps`, and the launch daemon's own `launchctl list`
output when those commands are available. Missing runtime commands simply
produce no dynamic candidates; they do not prevent the plugin from loading.

## Bash

The existing Bash implementation is unchanged. Source
`launchctl-completion.sh` from a Bash setup that provides the `complete`
builtin. Sheldon's Zsh configuration above does not source this file.

## Tests

Run the native completion tests with stock Zsh:

```sh
zsh tests/test-completion.zsh
```

The tests use mocked runtime commands for dynamic candidates and include an
interactive Zsh completion smoke test. A final check against real `launchctl`
output should be performed on macOS.
