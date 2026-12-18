#!/data/data/com.termux/files/usr/bin/bash
# Refresh profile templates from the current device's live OpenCode/Termux config.
# Strips secrets before writing into the repo.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
HOME="${HOME:-/data/data/com.termux/files/home}"
OUT_DIR="${1:-$REPO_DIR/profile}"

mkdir -p "$OUT_DIR/opencode/command" "$OUT_DIR/proxy" "$OUT_DIR/termux"

python3 - "$HOME" "$OUT_DIR" <<'PY'
import json
import os
import re
import sys

home, out_dir = sys.argv[1], sys.argv[2]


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


def load_jsonc(path):
    raw = open(path, "r", encoding="utf-8").read()
    return json.loads(strip_comments(raw).strip())


opencode_path = os.path.join(home, ".config/opencode/opencode.jsonc")
cfg = load_jsonc(opencode_path)
for key in ("default_agent", "instructions", "agents"):
    cfg.pop(key, None)
providers = cfg.get("provider") if isinstance(cfg.get("provider"), dict) else {}
providers.pop("llama-local", None)
for name, prov in list(providers.items()):
    if not isinstance(prov, dict):
        continue
    opts = prov.get("options")
    if isinstance(opts, dict):
        if name == "opencode-unlimited-proxy":
            opts["apiKey"] = "local-test-key"
        else:
            opts.pop("apiKey", None)
if "plugin" in cfg and isinstance(cfg["plugin"], list):
    cfg["plugin"] = [p for p in cfg["plugin"] if "opencode-context-guard" not in str(p)]
    if not cfg["plugin"]:
        cfg.pop("plugin", None)
with open(os.path.join(out_dir, "opencode/opencode.jsonc.template"), "w", encoding="utf-8") as fh:
    json.dump(cfg, fh, indent=2, ensure_ascii=False)
    fh.write("\n")

tui_path = os.path.join(home, ".config/opencode/tui.json")
if os.path.exists(tui_path):
    tui = json.load(open(tui_path, "r", encoding="utf-8"))
    with open(os.path.join(out_dir, "opencode/tui.json"), "w", encoding="utf-8") as fh:
        json.dump(tui, fh, indent=2, ensure_ascii=False)
        fh.write("\n")

proxy_path = os.path.join(home, ".opencode-proxy/config.json")
proxy = json.load(open(proxy_path, "r", encoding="utf-8"))
proxy["proxyfile"] = "__HOME__/.opencode-proxy/proxies.txt"
if isinstance(proxy.get("webui"), dict):
    proxy["webui"]["password_hash"] = "__WEBUI_PASSWORD_HASH__"
with open(os.path.join(out_dir, "proxy/config.json.template"), "w", encoding="utf-8") as fh:
    json.dump(proxy, fh, indent=2, ensure_ascii=False)
    fh.write("\n")
PY

cp "$HOME/.config/opencode/command/addopenrouter.md" "$OUT_DIR/opencode/command/addopenrouter.md" 2>/dev/null || true
for f in colors.properties termux.properties font.ttf font.OFL.txt; do
    if [ -f "$HOME/.termux/$f" ]; then
        cp "$HOME/.termux/$f" "$OUT_DIR/termux/$f"
    fi
done
echo "[+] Profile templates refreshed in $OUT_DIR"
echo "    Run scripts/scan-secrets.sh before committing."
