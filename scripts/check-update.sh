#!/data/data/com.termux/files/usr/bin/bash
# Check the repo update manifest against the installed tuned profile version.
set -euo pipefail

REPO_SLUG="leangtg123-art/opencode-termux-unlimited-tuned"
MANIFEST_URL="${OPENCODE_UPDATE_MANIFEST_URL:-https://raw.githubusercontent.com/${REPO_SLUG}/main/update.json}"
VERSION_FILE="${HOME}/.config/opencode/.tuned-profile-version"
TMP_MANIFEST="$(mktemp "${PREFIX:-/tmp}/opencode-update.XXXXXX")"
trap 'rm -f "$TMP_MANIFEST"' EXIT

if ! curl -fsSL --retry 2 --max-time 20 "$MANIFEST_URL" -o "$TMP_MANIFEST"; then
    echo "[-] Failed to fetch update manifest: $MANIFEST_URL" >&2
    exit 1
fi

python3 - "$TMP_MANIFEST" "$VERSION_FILE" <<'PY'
import json
import os
import re
import sys

manifest_path, version_path = sys.argv[1], sys.argv[2]
with open(manifest_path, "r", encoding="utf-8") as fh:
    m = json.load(fh)

installed = "unknown"
if os.path.exists(version_path):
    installed = open(version_path, "r", encoding="utf-8").read().strip() or "unknown"


def parse(v):
    parts = re.findall(r"\d+", str(v))
    return tuple(int(x) for x in parts[:3]) + (0,) * max(0, 3 - len(parts))


latest = str(m.get("version", "0.0.0"))
available = installed == "unknown" or parse(latest) > parse(installed)

print("installed: {}".format(installed))
print("latest:    {}".format(latest))
print("channel:   {}".format(m.get("channel", "stable")))
print("released:  {}".format(m.get("released_at", "unknown")))
print("UPDATE_AVAILABLE={}".format(1 if available else 0))
if m.get("notes"):
    print("notes: {}".format(m["notes"]))
if m.get("release_page"):
    print("release:   {}".format(m["release_page"]))
if m.get("apk_url"):
    print("apk:       {}".format(m["apk_url"]))
    if m.get("apk_sha256"):
        print("apk_sha256: {}".format(m["apk_sha256"]))
else:
    print("apk:       (not published yet)")
PY
