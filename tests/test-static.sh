#!/data/data/com.termux/files/usr/bin/bash
# Static validation for the repo. No installer execution and no device changes.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
cd "$REPO_DIR"

echo "[*] Checking shell syntax..."
for f in install.sh uninstall.sh core/install.sh scripts/*.sh \
         bin/opencode bin/opencode-proxy bin/openrouter-bridge bin/openrouter-add-key \
         tests/test-static.sh; do
    if [ -f "$f" ]; then
        bash -n "$f"
    fi
done

echo "[*] Checking profile and manifest invariants..."
python3 - <<'PY'
import json
import os
import sys

def load(path):
    with open(path, "r", encoding="utf-8") as fh:
        return json.load(fh)

update = load("update.json")
assert update["schema"] == 1, update
assert update["version"] == "1.0.0", update
assert update["version_code"] == 1, update
assert update["repo"] == "leangtg123-art/opencode-termux-unlimited-tuned", update
assert isinstance(update.get("apk_url"), str)
assert isinstance(update.get("apk_sha256"), str)

cfg = load("profile/opencode/opencode.jsonc.template")
assert cfg["model"] == "opencode-unlimited-proxy/deepseek-v4.1-flash-free"
assert cfg["compaction"] == {"auto": False, "prune": False}, cfg["compaction"]
assert cfg["permission"]["*"] == "allow"
assert "default_agent" not in cfg
assert "agents" not in cfg
assert "instructions" not in cfg
assert "crt-amber" in cfg["theme_config"]
assert "cyberounk" in cfg["theme_config"]
providers = cfg["provider"]
assert "llama-local" not in providers
assert "openrouter" in providers
assert "apiKey" not in providers["openrouter"].get("options", {})
assert providers["opencode-unlimited-proxy"]["options"]["apiKey"] == "local-test-key"
assert "plugin" not in cfg, cfg.get("plugin")

tui = load("profile/opencode/tui.json")
assert tui["theme"] == "crt-amber"
assert tui["scroll_speed"] == 4
assert tui["scroll_acceleration"]["enabled"] is True

proxy = load("profile/proxy/config.json.template")
assert proxy["listen"] == "127.0.0.1:8080"
assert proxy["server_keys"] == ["local-test-key"]
assert proxy["anonymous"] is True
assert proxy["warp"] == {"enabled": True, "proxy_fallback": True, "pool_size": 8, "stack": "ipv6"}
assert proxy["proxyfile"] == "__HOME__/.opencode-proxy/proxies.txt"
assert proxy["retry"] == {"max_attempts": 6, "timeout_seconds": 180}
assert proxy["webui"]["enabled"] is True
assert proxy["webui"]["password_hash"] == "__WEBUI_PASSWORD_HASH__"
assert proxy["webui"]["listen"] == "127.0.0.1:8081"
assert proxy["prefer"] == "go"

apply_script = open("scripts/apply-profile.sh", "r", encoding="utf-8").read()
assert 'PROFILE_VERSION="1.0.0"' in apply_script
assert "opencode-context-guard" in apply_script

launcher = open("bin/opencode", "r", encoding="utf-8").read()
assert "raw.githubusercontent.com/leangtg123-art/opencode-termux-unlimited-tuned/main/install.sh" in launcher
assert "raw.githubusercontent.com/leangtg123-art/opencode-termux-unlimited/main/" not in launcher

for path in ("profile/termux/colors.properties", "profile/termux/termux.properties",
             "profile/termux/font.ttf", "profile/termux/font.OFL.txt",
             "profile/opencode/command/addopenrouter.md", "docs/APK_UPDATE.md"):
    assert os.path.isfile(path), path
    assert os.path.getsize(path) > 0, path
assert os.path.getsize("profile/termux/font.ttf") > 100000
license_text = open("profile/termux/font.OFL.txt", "r", encoding="utf-8").read()
assert "SIL Open Font License" in license_text
print("  static assertions passed")
PY

echo "[*] Scanning for secrets..."
bash scripts/scan-secrets.sh

echo "[+] Static validation passed."
