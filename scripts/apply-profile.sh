#!/data/data/com.termux/files/usr/bin/bash
# Apply the tuned OpenCode Termux profile.
# Safe to re-run: existing files are backed up and provider API keys are preserved.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
HOME="${HOME:-/data/data/com.termux/files/home}"
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"

CONFIG_DIR="$HOME/.config/opencode"
OPENCODE_JSON="$CONFIG_DIR/opencode.jsonc"
TUI_JSON="$CONFIG_DIR/tui.json"
COMMAND_DIR="$CONFIG_DIR/command"
MODE_FILE="$CONFIG_DIR/.launcher_mode"
PROXY_DIR="$HOME/.opencode-proxy"
PROXY_JSON="$PROXY_DIR/config.json"
TERMUX_DIR="$HOME/.termux"
BIN_DIR="$HOME/.local/bin"
STATE_DIR="$HOME/.local/state/opencode-profile"
PROFILE_VERSION="1.0.0"

PROFILE_CFG="$REPO_DIR/profile/opencode/opencode.jsonc.template"
PROFILE_TUI="$REPO_DIR/profile/opencode/tui.json"
PROFILE_COMMAND="$REPO_DIR/profile/opencode/command/addopenrouter.md"
PROFILE_PROXY="$REPO_DIR/profile/proxy/config.json.template"
PROFILE_TERMUX="$REPO_DIR/profile/termux"

NO_BACKUP=0
KEEP_MODE=0
RESTART=1
for arg in "$@"; do
    case "$arg" in
        --no-backup) NO_BACKUP=1 ;;
        --keep-mode) KEEP_MODE=1 ;;
        --no-restart) RESTART=0 ;;
        -h|--help)
            echo "Usage: apply-profile.sh [--no-backup] [--keep-mode] [--no-restart]"
            exit 0
            ;;
        *)
            echo "[-] Unknown option: $arg" >&2
            exit 2
            ;;
    esac
done

for f in "$PROFILE_CFG" "$PROFILE_TUI" "$PROFILE_COMMAND" "$PROFILE_PROXY" \
         "$PROFILE_TERMUX/colors.properties" "$PROFILE_TERMUX/termux.properties" "$PROFILE_TERMUX/font.ttf" \
         "$REPO_DIR/bin/opencode" "$REPO_DIR/bin/opencode-proxy" \
         "$REPO_DIR/bin/openrouter-bridge" "$REPO_DIR/bin/openrouter-add-key"; do
    if [ ! -f "$f" ]; then
        echo "[-] Missing profile file: $f" >&2
        exit 1
    fi
done

echo "[*] Applying OpenCode Termux Tuned profile v$PROFILE_VERSION"

TS="$(date +%Y%m%d-%H%M%S)-$$"
BACKUP_DIR=""
NEED_BACKUP=0
for f in "$OPENCODE_JSON" "$TUI_JSON" "$PROXY_JSON" "$COMMAND_DIR/addopenrouter.md" \
         "$TERMUX_DIR/colors.properties" "$TERMUX_DIR/termux.properties" "$TERMUX_DIR/font.ttf" \
         "$BIN_DIR/opencode" "$BIN_DIR/opencode-proxy" "$BIN_DIR/openrouter-bridge" "$BIN_DIR/openrouter-add-key" \
         "$MODE_FILE"; do
    if [ -e "$f" ]; then
        NEED_BACKUP=1
        break
    fi
done

if [ "$NEED_BACKUP" -eq 1 ] && [ "$NO_BACKUP" -eq 0 ]; then
    BACKUP_DIR="$STATE_DIR/backups/$TS/files"
    mkdir -p "$BACKUP_DIR"
    chmod 700 "$STATE_DIR" "$STATE_DIR/backups" "$STATE_DIR/backups/$TS" "$BACKUP_DIR"
    echo "[*] Backing up existing files -> $STATE_DIR/backups/$TS"
    copy_backup() {
        local src="$1" label="$2"
        [ -e "$src" ] || return 0
        mkdir -p "$BACKUP_DIR/$(dirname "$label")"
        cp -a "$src" "$BACKUP_DIR/$label"
    }
    copy_backup "$OPENCODE_JSON" "config/opencode.jsonc"
    copy_backup "$TUI_JSON" "config/tui.json"
    copy_backup "$PROXY_JSON" "proxy/config.json"
    copy_backup "$COMMAND_DIR/addopenrouter.md" "config/command/addopenrouter.md"
    copy_backup "$TERMUX_DIR/colors.properties" "termux/colors.properties"
    copy_backup "$TERMUX_DIR/termux.properties" "termux/termux.properties"
    copy_backup "$TERMUX_DIR/font.ttf" "termux/font.ttf"
    copy_backup "$BIN_DIR/opencode" "bin/opencode"
    copy_backup "$BIN_DIR/opencode-proxy" "bin/opencode-proxy"
    copy_backup "$BIN_DIR/openrouter-bridge" "bin/openrouter-bridge"
    copy_backup "$BIN_DIR/openrouter-add-key" "bin/openrouter-add-key"
    copy_backup "$MODE_FILE" "config/.launcher_mode"
fi

move_legacy() {
    local f
    for f in "$@"; do
        [ -e "$f" ] || continue
        if [ -n "$BACKUP_DIR" ]; then
            mkdir -p "$(dirname "$BACKUP_DIR")/legacy"
            chmod 700 "$(dirname "$BACKUP_DIR")/legacy"
            mv "$f" "$(dirname "$BACKUP_DIR")/legacy/$(basename "$f")"
        else
            rm -rf "$f"
        fi
    done
}

# Remove the old repo's context-guard plugin and its backups.
shopt -s nullglob
move_legacy \
    "$CONFIG_DIR"/plugins/opencode-context-guard.js \
    "$CONFIG_DIR"/plugins/opencode-context-guard.js.bak \
    "$CONFIG_DIR"/opencode.jsonc.bak.* \
    "$CONFIG_DIR"/opencode.jsonc.tui-migration.bak \
    "$BIN_DIR"/opencode.bak.*
shopt -u nullglob

echo "[*] Installing tuned launchers..."
mkdir -p "$BIN_DIR"
cp "$REPO_DIR/bin/opencode" "$BIN_DIR/opencode"
cp "$REPO_DIR/bin/opencode-proxy" "$BIN_DIR/opencode-proxy"
cp "$REPO_DIR/bin/openrouter-bridge" "$BIN_DIR/openrouter-bridge"
cp "$REPO_DIR/bin/openrouter-add-key" "$BIN_DIR/openrouter-add-key"
chmod 755 "$BIN_DIR/opencode" "$BIN_DIR/opencode-proxy" "$BIN_DIR/openrouter-bridge" "$BIN_DIR/openrouter-add-key"
ln -sf "$BIN_DIR/opencode" "$PREFIX/bin/opencode" 2>/dev/null || true

echo "[*] Installing Termux appearance (Matrix Emerald + Fira Code Bold)..."
mkdir -p "$TERMUX_DIR"
cp "$PROFILE_TERMUX/colors.properties" "$TERMUX_DIR/colors.properties"
cp "$PROFILE_TERMUX/termux.properties" "$TERMUX_DIR/termux.properties"
cp "$PROFILE_TERMUX/font.ttf" "$TERMUX_DIR/font.ttf"
if [ -f "$PROFILE_TERMUX/font.OFL.txt" ]; then
    cp "$PROFILE_TERMUX/font.OFL.txt" "$TERMUX_DIR/font.OFL.txt"
fi
chmod 600 "$TERMUX_DIR/colors.properties" "$TERMUX_DIR/termux.properties" "$TERMUX_DIR/font.ttf"
if command -v termux-reload-settings >/dev/null 2>&1; then
    termux-reload-settings >/dev/null 2>&1 || true
fi

echo "[*] Merging OpenCode config (keeping existing provider API keys)..."
mkdir -p "$CONFIG_DIR" "$COMMAND_DIR"
cp "$PROFILE_TUI" "$TUI_JSON"
cp "$PROFILE_COMMAND" "$COMMAND_DIR/addopenrouter.md"
chmod 600 "$TUI_JSON"

python3 - "$PROFILE_CFG" "$OPENCODE_JSON" <<'PY'
import copy
import json
import os
import re
import sys

profile_path, existing_path = sys.argv[1], sys.argv[2]
with open(profile_path, "r", encoding="utf-8") as fh:
    profile = json.load(fh)


def strip_comments(text):
    out, i, n = [], 0, len(text)
    in_str = esc = False
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if in_str:
            out.append(c)
            if esc:
                esc = False
            elif c == "\\":
                esc = True
            elif c == '"':
                in_str = False
            i += 1
            continue
        if c == '"':
            in_str = True
            out.append(c)
            i += 1
            continue
        if c == "/" and nxt == "/":
            while i < n and text[i] != "\n":
                i += 1
            out.append("\n")
            continue
        if c == "/" and nxt == "*":
            i += 2
            while i < n and not (text[i] == "*" and i + 1 < n and text[i + 1] == "/"):
                i += 1
            i += 2
            continue
        out.append(c)
        i += 1
    return re.sub(r",\s*([}\]])", r"\1", "".join(out))


existing = {}
if os.path.exists(existing_path):
    try:
        raw = open(existing_path, "r", encoding="utf-8").read()
        body = strip_comments(raw).strip()
        if body:
            parsed = json.loads(body)
            if isinstance(parsed, dict):
                existing = parsed
    except Exception as exc:
        sys.stderr.write("  warning: existing opencode.jsonc is not valid JSONC: {}\n".format(exc))
        existing = {}

# Persona and deleted local model are intentionally not migrated.
for key in ("default_agent", "instructions", "agents"):
    existing.pop(key, None)

old_providers = existing.get("provider") if isinstance(existing.get("provider"), dict) else {}
old_providers.pop("llama-local", None)

old_plugins = existing.get("plugin")
if isinstance(old_plugins, list):
    kept = [p for p in old_plugins if "opencode-context-guard" not in str(p)]
    if kept:
        existing["plugin"] = kept
    else:
        existing.pop("plugin", None)
else:
    existing.pop("plugin", None)

result = copy.deepcopy(existing)

for key, value in profile.items():
    if key == "provider":
        continue
    if key == "theme_config" and isinstance(value, dict):
        old_themes = result.get("theme_config") if isinstance(result.get("theme_config"), dict) else {}
        merged_themes = copy.deepcopy(old_themes)
        merged_themes.update(copy.deepcopy(value))
        result["theme_config"] = merged_themes
    elif key == "plugin" and isinstance(value, list):
        current = result.get("plugin") if isinstance(result.get("plugin"), list) else []
        current = [p for p in current if "opencode-context-guard" not in str(p)]
        for p in value:
            if p not in current:
                current.append(p)
        if current:
            result["plugin"] = current
        else:
            result.pop("plugin", None)
    else:
        result[key] = copy.deepcopy(value)

providers = copy.deepcopy(old_providers)
for name, pcfg in profile.get("provider", {}).items():
    if name == "llama-local":
        continue
    new_provider = copy.deepcopy(pcfg)
    old_provider = old_providers.get(name) if isinstance(old_providers.get(name), dict) else {}
    old_options = old_provider.get("options") if isinstance(old_provider.get("options"), dict) else {}
    new_options = new_provider.get("options") if isinstance(new_provider.get("options"), dict) else {}
    if old_options.get("apiKey") and not new_options.get("apiKey"):
        new_options["apiKey"] = old_options["apiKey"]
    if new_options:
        new_provider["options"] = new_options
    providers[name] = new_provider
providers.pop("llama-local", None)
if providers:
    result["provider"] = providers
else:
    result.pop("provider", None)

for key in ("default_agent", "instructions", "agents"):
    result.pop(key, None)

tmp = existing_path + ".tmp"
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(result, fh, indent=2, ensure_ascii=False)
    fh.write("\n")
os.chmod(tmp, 0o600)
os.replace(tmp, existing_path)
print("  merged " + existing_path)
PY

echo "[*] Rendering proxy config..."
mkdir -p "$PROXY_DIR"
EXISTING_HASH="$(python3 - "$PROXY_JSON" <<'PY'
import json
import sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as fh:
        data = json.load(fh)
    webui = data.get("webui") if isinstance(data.get("webui"), dict) else {}
    h = webui.get("password_hash", "")
    if isinstance(h, str) and h.startswith("$argon2"):
        print(h)
except Exception:
    pass
PY
)"

WEBUI_PASSWORD=""
WEBUI_HASH="$EXISTING_HASH"
if [ -z "$WEBUI_HASH" ]; then
    WEBUI_PASSWORD="$(python3 -c 'import secrets; print(secrets.token_urlsafe(15))')"
    if python3 -c 'import argon2' >/dev/null 2>&1; then
        WEBUI_HASH="$(python3 - "$WEBUI_PASSWORD" <<'PY'
import sys
from argon2 import PasswordHasher
ph = PasswordHasher(time_cost=3, memory_cost=65536, parallelism=2, hash_len=32, salt_len=16)
print(ph.hash(sys.argv[1]))
PY
)"
    elif command -v argon2 >/dev/null 2>&1; then
        SALT="$(python3 -c 'import secrets; print(secrets.token_urlsafe(12))')"
        WEBUI_HASH="$(printf '%s' "$WEBUI_PASSWORD" | argon2 "$SALT" -id -t 3 -m 16 -p 2 -l 32 -e)"
    else
        WEBUI_HASH=""
    fi
fi

if [ -n "$WEBUI_PASSWORD" ] && [ -n "$WEBUI_HASH" ]; then
    umask 077
    printf '%s\n' "$WEBUI_PASSWORD" > "$PROXY_DIR/webui-password.txt"
    chmod 600 "$PROXY_DIR/webui-password.txt"
    umask 022
fi

export PROXY_JSON HOME WEBUI_HASH PROFILE_PROXY
python3 - <<'PY'
import json
import os

template = os.environ["PROFILE_PROXY"]
out_path = os.environ["PROXY_JSON"]
home = os.environ["HOME"]
hash_value = os.environ.get("WEBUI_HASH", "")

with open(template, "r", encoding="utf-8") as fh:
    cfg = json.load(fh)


def render(value):
    if isinstance(value, str):
        return value.replace("__HOME__", home).replace("__WEBUI_PASSWORD_HASH__", hash_value)
    if isinstance(value, list):
        return [render(v) for v in value]
    if isinstance(value, dict):
        return {k: render(v) for k, v in value.items()}
    return value


cfg = render(cfg)
webui = cfg.get("webui")
if isinstance(webui, dict):
    if not hash_value:
        webui["enabled"] = False
        webui.pop("password_hash", None)
    elif webui.get("password_hash") == "":
        webui["password_hash"] = hash_value

tmp = out_path + ".tmp"
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(cfg, fh, indent=2, ensure_ascii=False)
    fh.write("\n")
os.chmod(tmp, 0o600)
os.replace(tmp, out_path)
print("  rendered " + out_path)
PY

if [ "$KEEP_MODE" -eq 0 ]; then
    printf '1\n' > "$MODE_FILE"
fi
printf '%s\n' "$PROFILE_VERSION" > "$CONFIG_DIR/.tuned-profile-version"

if [ "$RESTART" -eq 1 ] && [ -x "$BIN_DIR/opencode-proxy" ]; then
    echo "[*] Restarting local proxy..."
    "$BIN_DIR/opencode-proxy" restart >/dev/null 2>&1 || "$BIN_DIR/opencode-proxy" start >/dev/null 2>&1 || true
fi

echo "[+] Profile v$PROFILE_VERSION applied."
if [ -n "$BACKUP_DIR" ]; then
    echo "    Backup: $(dirname "$BACKUP_DIR")"
else
    echo "    Backup: skipped (no existing profile files)"
fi
if [ -n "$WEBUI_PASSWORD" ] && [ -n "$WEBUI_HASH" ]; then
    echo "    WebUI: http://127.0.0.1:8081 (user admin, password saved in $PROXY_DIR/webui-password.txt)"
elif [ -z "$WEBUI_HASH" ]; then
    echo "    WebUI: disabled (argon2 not available; install 'pkg install argon2' and re-run)"
else
    echo "    WebUI: http://127.0.0.1:8081 (existing password hash kept)"
fi
echo "    Default mode: $(tr -cd '12' < "$MODE_FILE" 2>/dev/null | head -c 1 || echo 1)"
