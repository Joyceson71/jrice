#!/bin/bash
# ==========================================================================
# J-RICE Nerd Fonts installer
# Safely downloads, validates, and installs JetBrainsMono Nerd Font.
# ==========================================================================

set -euo pipefail

FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/JetBrainsMono"
NF_VERSION="3.3.0"
NF_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v${NF_VERSION}/JetBrainsMono.zip"
TMP=""

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC}  $*"; }
ok()   { echo -e "${GREEN}[OK]${NC}    $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }
err()  { echo -e "${RED}[ERR]${NC}   $*"; }

cleanup() {
    if [ -n "$TMP" ] && [ -d "$TMP" ]; then
        rm -rf "$TMP"
    fi
}
trap cleanup EXIT

# Validate any existing installation (must have non-empty .ttf files)
if [ -d "$FONT_DIR" ] && [ -n "$(find "$FONT_DIR" -maxdepth 1 -type f -name '*.ttf' -size +10k 2>/dev/null | head -n 1)" ]; then
    ok "JetBrainsMono Nerd Font already installed at $FONT_DIR"
    if command -v fc-cache >/dev/null 2>&1; then
        fc-cache -f "$FONT_DIR" >/dev/null 2>&1 || true
    fi
    exit 0
fi

for req in unzip fc-cache; do
    if ! command -v "$req" >/dev/null 2>&1; then
        err "Required tool '$req' is not installed. Run scripts/install-deps.sh first."
        exit 1
    fi
done

TMP="$(mktemp -d "${TMPDIR:-/tmp}/jrice-fonts.XXXXXX")"
ARCHIVE="$TMP/JetBrainsMono.zip"
STAGE="$TMP/extracted"
mkdir -p "$STAGE"

info "Downloading JetBrainsMono Nerd Font v${NF_VERSION}..."
if command -v curl >/dev/null 2>&1; then
    curl -fsSL --retry 2 --connect-timeout 15 -o "$ARCHIVE" "$NF_URL"
elif command -v wget >/dev/null 2>&1; then
    wget -q --tries=2 --timeout=15 -O "$ARCHIVE" "$NF_URL"
else
    err "Neither curl nor wget is installed."
    exit 1
fi

if [ ! -s "$ARCHIVE" ]; then
    err "Downloaded archive is empty."
    exit 1
fi

info "Validating archive integrity..."
if ! unzip -tq "$ARCHIVE" >/dev/null 2>&1; then
    err "Downloaded archive is corrupted or incomplete."
    exit 1
fi

# Reject unsafe member paths before extraction even though current unzip builds
# commonly strip traversal components themselves.
while IFS= read -r member; do
    case "$member" in
        /*|../*|*/../*|*/..|..|*\\*)
            err "Unsafe archive member path: $member"
            exit 1
            ;;
    esac
done < <(unzip -Z1 "$ARCHIVE")

info "Extracting .ttf font files..."
unzip -q "$ARCHIVE" -d "$STAGE"

TTF_COUNT=$(find "$STAGE" -type f -name '*.ttf' -size +10k | wc -l | tr -d ' ')
if [ "$TTF_COUNT" -eq 0 ]; then
    err "No valid .ttf files found in archive."
    exit 1
fi

mkdir -p "$FONT_DIR"
find "$STAGE" -type f -name '*.ttf' -size +10k -exec cp -f {} "$FONT_DIR/" \;

info "Refreshing fontconfig cache..."
fc-cache -f "$FONT_DIR"

ok "Installed $TTF_COUNT JetBrainsMono Nerd Font file(s) to $FONT_DIR"
if command -v fc-list >/dev/null 2>&1; then
    fc-list | grep -i "JetBrainsMono" | head -n 5 || true
fi
