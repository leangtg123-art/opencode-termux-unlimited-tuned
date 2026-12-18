#!/data/data/com.termux/files/usr/bin/bash
# Fail if common secret patterns appear in the repo.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
cd "$REPO_DIR"

PATTERNS=(
    'sk-or-v1-[A-Za-z0-9_-]{20,}'
    'ghp_[A-Za-z0-9]{30,}'
    'github_pat_[A-Za-z0-9_]{30,}'
    '[MN][A-Za-z0-9]{23}\.[A-Za-z0-9_-]{6}\.[A-Za-z0-9_-]{27}'
    '"password_hash"[[:space:]]*:[[:space:]]*"\$argon2id\$'
)

found=0
for pat in "${PATTERNS[@]}"; do
    if command -v rg >/dev/null 2>&1; then
        if rg -n --hidden --glob '!.git/**' --glob '!profile/termux/font.ttf' -e "$pat" .; then
            found=1
        fi
    else
        if grep -RIn --exclude-dir=.git --exclude=font.ttf -E "$pat" .; then
            found=1
        fi
    fi
done

if [ "$found" -ne 0 ]; then
    echo "[-] Secret scan failed: remove the matched values before committing." >&2
    exit 1
fi
echo "[+] Secret scan clean."
