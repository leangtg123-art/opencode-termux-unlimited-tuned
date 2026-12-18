# Changelog

## 1.0.0 - 2026-12-18

Initial tuned fork of `leangtg123-art/opencode-termux-unlimited`.

### Added

- Top-level installer that downloads this repo when piped via `curl | bash`, runs the core install, then applies the tuned profile.
- Tuned profile templates: `crt-amber` + `cyberounk` config, `tui.json`, Matrix Emerald Termux colors, extra keys, Fira Code Bold font + OFL license.
- Tuned launchers and helpers: `opencode` (Mode 1 default, `mode` command, repair/update/uninstall), `opencode-proxy`, `openrouter-bridge`, `openrouter-add-key`.
- Safe `scripts/apply-profile.sh` with timestamped backups, existing provider API-key preservation, legacy backup/context-guard cleanup, and per-install proxy WebUI password.
- Update manifest `update.json`, `scripts/check-update.sh`, and `docs/APK_UPDATE.md` with the APK update/notification/release contract.
- Static test suite (`tests/test-static.sh`), secret scanner (`scripts/scan-secrets.sh`), profile refresh script (`scripts/build-profile.sh`), and GitHub Actions validation workflow.

### Changed

- Default launcher mode is `1` (Unlimited Free Proxy).
- Profile scope is theme, model, proxy, Termux appearance, and providers without API keys; persona files and settings are not shipped.
- Proxy config tuned to the daily-driver setup: WARP enabled, fallback on, pool 8, ipv6 stack, retry 6 x 180s, free-only refresh, tuned performance/timeouts, WebUI localhost with generated password.
- Core installer: grun preflight now fails loudly, refreshes `glibc-runner` with `--reinstall` and prints grun output on failure; GLM patch now backs up, verifies, and rolls back the binary.
- Core installer now installs `argon2` when missing for WebUI password hashing.
- Download/update URL references now point to this repository.

### Removed

- `opencode-context-guard` plugin from the installer and repo; migration moves its files/backups out of active config.
- `llama-local` provider and persona-related config (`default_agent`, `agents`, `instructions`).
- Shipped example secrets/personal auth files; no API keys, Discord token, WebUI hash, or proxy list are included.
