#!/data/data/com.termux/files/usr/bin/bash
# OpenCode Termux Unlimited Tuned - top-level installer.
# Downloads this repo when piped through curl, runs the core installer, then applies
# the tuned profile (theme, fonts, model config, tuned proxy config, default mode 1).
set -euo pipefail

REPO_SLUG="leangtg123-art/opencode-termux-unlimited-tuned"
REPO_REF="${OPENCODE_TUNED_REF:-main}"
ARCHIVE_URL="https://github.com/${REPO_SLUG}/archive/refs/heads/${REPO_REF}.tar.gz"
PROFILE_ONLY=0
APPLY_ARGS=()
TMP_FETCH=""

usage() {
    cat <<'EOF'
Usage: install.sh [options]
  --profile-only   Skip the core install; only apply the tuned profile
  --no-backup      Do not back up existing profile files
  --keep-mode      Keep the current ~/.config/opencode/.launcher_mode value
  --no-restart     Do not restart the local proxy after applying the profile
  -h, --help       Show this help

One-liner (Termux):
  curl -sSL https://raw.githubusercontent.com/leangtg123-art/opencode-termux-unlimited-tuned/main/install.sh | bash
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --profile-only) PROFILE_ONLY=1 ;;
        --no-backup) APPLY_ARGS+=(--no-backup) ;;
        --keep-mode) APPLY_ARGS+=(--keep-mode) ;;
        --no-restart) APPLY_ARGS+=(--no-restart) ;;
        -h|--help) usage; exit 0 ;;
        *)
            echo "[-] Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
    shift
done

cleanup() {
    if [ -n "$TMP_FETCH" ] && [ -d "$TMP_FETCH" ]; then
        rm -rf "$TMP_FETCH"
    fi
}
trap cleanup EXIT

if [ -z "${PREFIX:-}" ] || [ ! -d "$PREFIX" ] || ! printf '%s' "$PREFIX" | grep -q 'com.termux'; then
    echo "[-] This installer must run inside the Termux app (not proot/chroot/Ubuntu)." >&2
    echo "    PREFIX is '${PREFIX:-<unset>}'. Open Termux directly and re-run." >&2
    exit 1
fi

if ! command -v pkg >/dev/null 2>&1; then
    echo "[-] 'pkg' not found. You are not in Termux." >&2
    exit 1
fi

ARCH="$(uname -m)"
if [ "$ARCH" != "aarch64" ] && [ "$ARCH" != "arm64" ]; then
    echo "[-] Architecture '$ARCH' is not supported. This installer requires aarch64 (ARM64)." >&2
    exit 1
fi

FREE_KB="$(df -Pk "$HOME" | awk 'NR==2 {print $4}')"
case "$FREE_KB" in
    ''|*[!0-9]*)
        echo "[!] Could not read free storage for $HOME; continuing." >&2
        ;;
    *)
        if [ "$FREE_KB" -lt 512000 ]; then
            echo "[-] Not enough free storage: $((FREE_KB / 1024)) MB free, need at least 512 MB." >&2
            echo "    Free space and re-run the installer." >&2
            exit 1
        elif [ "$FREE_KB" -lt 1500000 ]; then
            echo "[!] Low free storage: $((FREE_KB / 1024)) MB free. 1.5 GB recommended for smooth updates." >&2
        fi
        ;;
esac

SELF="${BASH_SOURCE[0]:-}"
LOCAL_REPO=""
if [ -n "$SELF" ]; then
    CAND="$(cd "$(dirname "$SELF")" 2>/dev/null && pwd || true)"
    if [ -n "$CAND" ] && [ -f "$CAND/core/install.sh" ] && [ -f "$CAND/scripts/apply-profile.sh" ]; then
        LOCAL_REPO="$CAND"
    fi
fi

if [ -n "$LOCAL_REPO" ]; then
    REPO_DIR="$LOCAL_REPO"
    echo "[*] Using local repo: $REPO_DIR"
else
    echo "[*] Fetching $REPO_SLUG ($REPO_REF)..."
    TMP_FETCH="$(mktemp -d "${PREFIX}/tmp/opencode-tuned.XXXXXX")"
    if ! curl -fsSL --retry 3 --retry-delay 2 "$ARCHIVE_URL" -o "$TMP_FETCH/repo.tar.gz"; then
        echo "[-] Failed to download $ARCHIVE_URL" >&2
        exit 1
    fi
    if ! tar -xzf "$TMP_FETCH/repo.tar.gz" -C "$TMP_FETCH"; then
        echo "[-] Failed to extract repo archive." >&2
        exit 1
    fi
    REPO_DIR=""
    for d in "$TMP_FETCH"/opencode-termux-unlimited-tuned-*; do
        if [ -d "$d" ] && [ -f "$d/scripts/apply-profile.sh" ]; then
            REPO_DIR="$d"
            break
        fi
    done
    if [ -z "$REPO_DIR" ]; then
        echo "[-] Extracted archive did not contain the expected repo layout." >&2
        exit 1
    fi
fi

FRESH=0
if [ ! -e "$HOME/.config/opencode/opencode.jsonc" ] && [ ! -d "$HOME/.opencode-proxy" ] && [ ! -d "$HOME/.termux" ]; then
    FRESH=1
fi

if [ "$PROFILE_ONLY" -eq 0 ]; then
    echo "[*] Running core installer..."
    bash "$REPO_DIR/core/install.sh"
fi

if ! command -v python3 >/dev/null 2>&1; then
    echo "[*] Installing python3..."
    pkg install -y python 2>/dev/null || true
fi
if ! command -v argon2 >/dev/null 2>&1; then
    echo "[*] Installing argon2 (for local proxy WebUI password hashing)..."
    pkg install -y argon2 2>/dev/null || true
fi

if [ "$FRESH" -eq 1 ]; then
    ALREADY_NO_BACKUP=0
    for a in "${APPLY_ARGS[@]:-}"; do
        [ "$a" = "--no-backup" ] && ALREADY_NO_BACKUP=1
    done
    if [ "$ALREADY_NO_BACKUP" -eq 0 ]; then
        APPLY_ARGS+=(--no-backup)
    fi
fi

if [ "${#APPLY_ARGS[@]}" -gt 0 ]; then
    bash "$REPO_DIR/scripts/apply-profile.sh" "${APPLY_ARGS[@]}"
else
    bash "$REPO_DIR/scripts/apply-profile.sh"
fi

echo ""
echo "[✓] OpenCode Termux Unlimited Tuned is ready."
echo "    - Run 'opencode' to start in Mode 1 (free proxy)."
echo "    - Run 'opencode doctor' to check the installation."
echo "    - Run 'opencode update' or re-run this installer to update."
echo "    - Mode 2 (OpenRouter): run 'opencode mode 2', then /addopenrouter or openrouter-add-key."
echo "    - Restart the Termux app once to apply the Fira Code font and Matrix Emerald colors."
