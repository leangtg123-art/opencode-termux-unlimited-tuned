# OpenCode Termux Unlimited Tuned

Public, open-source fork of [leangtg123-art/opencode-termux-unlimited](https://github.com/leangtg123-art/opencode-termux-unlimited) with a baked-in daily-driver profile:

- **Mode 1 default**: local unlimited proxy on `127.0.0.1:8080` (free models, WARP egress pool, anonymous inference).
- **Mode 2 available**: dual gateway (unlimited proxy + OpenRouter bridge on `127.0.0.1:8085`).
- **Theme + TUI**: `crt-amber` theme, custom `crt-amber`/`cyberounk` palettes in `opencode.jsonc`, `scroll_speed: 4`, scroll acceleration on.
- **Termux look**: Matrix Emerald colors, custom extra keys, **Fira Code Bold** font (SIL OFL 1.1; license included).
- **Model config**: default `opencode-unlimited-proxy/deepseek-v4.1-flash-free`, compaction off, permission allow-all, free proxy model limits baked in.
- **No persona**: no `default_agent`, no `agents`, no `instructions` pointing to private rule files.
- **No context-guard plugin**: removed from the installer and migrated installs.
- **Tuned proxy config**: WARP pool 8 (ipv6), retries 6 x 180s, free-only model refresh, tuned keep-alive/timeouts, WebUI on `127.0.0.1:8081` with a per-install generated password.
- **No secrets shipped**: no OpenRouter/Groq API keys, no `auth.json`, no session DB, no proxy lists, no Discord/GitHub tokens.
- **APK-ready update channel**: `update.json` + `docs/APK_UPDATE.md` describe the manifest and notification/download flow for a companion APK.

## Requirements

- Native Termux app (not proot/chroot/Ubuntu), `aarch64` / ARM64 Android.
- Network access for the first install and updates.
- At least 512 MB free (`df -Pk "$HOME"`); 1.5 GB recommended for smooth updates.
- Terminal colors/font reload needs a Termux app restart or `termux-reload-settings` (the installer calls it when available).

## Install

```bash
curl -sSL https://raw.githubusercontent.com/leangtg123-art/opencode-termux-unlimited-tuned/main/install.sh | bash
```

From a clone:

```bash
git clone https://github.com/leangtg123-art/opencode-termux-unlimited-tuned.git
cd opencode-termux-unlimited-tuned
bash install.sh
```

Installer flags:

| Flag | Effect |
| --- | --- |
| `--profile-only` | Skip the core install; only apply the tuned profile (theme/config/binaries). |
| `--no-backup` | Do not back up existing profile files before replacing them. |
| `--keep-mode` | Keep the current `.launcher_mode` instead of resetting it to `1`. |
| `--no-restart` | Do not restart the local proxy after rendering the config. |

For a piped install, pass flags with `bash -s --`:

```bash
curl -sSL https://raw.githubusercontent.com/leangtg123-art/opencode-termux-unlimited-tuned/main/install.sh | bash -s -- --profile-only
```

## After install

```bash
opencode                 # start in default Mode 1
opencode doctor          # diagnostics
opencode mode 1          # save Mode 1 as default (already default after install)
opencode mode 2          # save Mode 2 (Unlimited Proxy + OpenRouter Bridge)
opencode -2              # run Mode 2 once
opencode repair          # reinstall glibc runtime / CLI and re-run installer
opencode update          # pull latest installer from this repo
opencode uninstall       # run uninstaller
openrouter-add-key       # save an OpenRouter key (Mode 2), or use /addopenrouter
```

Mode 2 needs your own OpenRouter API key. This repo ships provider definitions only; add keys on your device.

```bash
openrouter-add-key 'sk-or-v1-...'
# or in OpenCode: /addopenrouter
```

## Update

The repo is the update source:

- Termux profile: `update.json` (`version`) + `opencode update` (runs the latest `install.sh`).
- CLI check: `scripts/check-update.sh` (prints installed/latest version, notes, release and APK links).
- Companion APK: see [docs/APK_UPDATE.md](docs/APK_UPDATE.md). The APK fetches `update.json`, compares `version_code`, posts an update notification, verifies `apk_sha256`, and installs the APK from the GitHub Release.

## Migrating from the old repo

Running the new installer over an existing `opencode-termux-unlimited` install:

1. Backs up existing config/TUI/proxy/Termux/bin files to `~/.local/state/opencode-profile/backups/<timestamp>/`.
2. Moves old `opencode.jsonc.bak.*`, `tui-migration.bak`, and `plugins/opencode-context-guard.js*` out of active config (into the backup's `legacy/` folder).
3. Replaces the launcher, proxy manager, bridge manager, and adds `openrouter-add-key`.
4. Removes `default_agent`, `agents`, `instructions`, `llama-local`, and the context-guard plugin entry.
5. Keeps existing provider API keys found in `opencode.jsonc` (for example your OpenRouter key) while stripping everything else to the tuned profile.
6. Leaves sessions/database (`~/.local/share/opencode`), `auth.json`, and your persona/rule files untouched.

If your OpenRouter key was ever exposed in a config backup, chat, or commit, rotate it at OpenRouter after migrating.

## Security notes

- This repo contains no provider API keys and no generated WebUI password.
- The local proxy WebUI password is generated per install and stored at `~/.opencode-proxy/webui-password.txt` (`chmod 600`). Existing password hashes are preserved on migration.
- Proxy listens on localhost only (`127.0.0.1:8080`, WebUI `127.0.0.1:8081`).
- `scripts/scan-secrets.sh` runs in CI before publishing; do not bypass it when adding profile files.

## Repo layout

```text
install.sh                  Top-level installer (downloads repo if piped via curl)
core/install.sh             Core platform installer (glibc, opencode-bin, opencode2api, bridge, proxy)
scripts/apply-profile.sh    Safe profile merge/backup/cleanup + proxy render
scripts/build-profile.sh    Refresh templates from a live device config
scripts/check-update.sh     Check update.json against installed profile version
scripts/scan-secrets.sh     Secret pattern scanner
profile/opencode/           opencode.jsonc.template, tui.json, command/addopenrouter.md
profile/proxy/              config.json.template (placeholder WebUI hash/home)
profile/termux/             colors.properties, termux.properties, font.ttf, font.OFL.txt
bin/                        Tuned launchers/managers (opencode, opencode-proxy, openrouter-bridge, openrouter-add-key)
update.json                 Update manifest for Termux + APK clients
docs/APK_UPDATE.md          APK update/notification contract and release checklist
tests/test-static.sh        Static validation (syntax, JSON, secrets, profile assertions)
```

## Development checks

```bash
bash tests/test-static.sh
```

No installer execution or device-specific test is required; the static suite covers shell syntax, JSON/JSONC validity, profile invariants, and secret scanning.

## Credits & license

- Forked from [leangtg123-art/opencode-termux-unlimited](https://github.com/leangtg123-art/opencode-termux-unlimited).
- Fira Code font by The Fira Code Project Authors, licensed under SIL OFL 1.1 (`profile/termux/font.OFL.txt`).
- This repository is MIT licensed; see [LICENSE](LICENSE).
