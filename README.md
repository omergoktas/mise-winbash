# mise-winbash

A [mise](https://mise.jdx.dev) tool plugin that installs a curated native Bash environment and Unix utility set for Windows (`windows-amd64` and `windows-arm64`) under versioned `winbash` releases.

## Use

```toml
[plugins]
winbash = "https://github.com/omergoktas/mise-winbash/archive/<full commit SHA>.zip"

[tools]
winbash = { version = "1.0.0", os = ["windows"] }
```

Pin the plugin by a full commit SHA, as above, so every machine runs the same plugin code; `mise.lock` records the `winbash` version alone while the plugin verifies every downloaded file against its pinned SHA-256 digest. mise keeps an installed plugin when its URL changes, so after moving the pin, run `mise plugins install --force winbash <new URL>` on each Windows machine.

## Options

All options are optional:

- **`rc_policy`:** `NIU_RC_POLICY` value (default `"bashrc-fallback"`, so interactive sessions read `~/.bashrc` when no `~/.niubashrc` exists).
- **`histfile`:** `HISTFILE` path (default `"<USERPROFILE>/.bash_history"`).
- **`inputrc`:** optional `INPUTRC` path for custom readline key bindings (unset when omitted).

## What It Installs and Exports

Each `winbash` release pins exact upstream binaries and SHA-256 digests internally (native Windows Bash plus a curated set of Unix utilities such as `awk`, `bc`, `bzip2`, `gzip`, `xz`, `ed`, `iconv`, `uuidgen`, `wget`, and their aliases, omitting `unzip`).

- **`PATH`:** the release's `winuxcmd/bin` directory (`bash.exe`, `sh.exe`, `env.exe`, and the linked utilities).
- **`NIU_UPDATE_CHECK`:** `"0"` (disables background update checks).
- **`NIU_RC_POLICY`:** `"bashrc-fallback"` (or `rc_policy`).
- **`HISTFILE`:** `"<USERPROFILE>/.bash_history"` (or `histfile`).
- **`INPUTRC`:** set only when `inputrc` is configured.
- **First-run marker:** creates an empty `~/.niubash/.setup-done` if absent so interactive sessions do not print the first-run setup hint.

## Requirements

mise 2026.12.2 or newer on Windows (`windows-amd64` or `windows-arm64`).

## License

MIT
