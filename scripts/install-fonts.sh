#!/bin/bash
# ==========================================================================
# J-RICE Nerd Fonts installer
# Downloads and installs JetBrainsMono Nerd Font to ~/.local/share/fonts/
# ==========================================================================

set -euo pipefail

FONT_DIR="$HOME/.local/share/fonts/JetBrainsMono"
NF_VERSION="3.3.0"
NF_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v${NF_VERSION}/JetBrainsMono.zip"
TMP="/tmp/jrice-fonts-$$"

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC}  $*"; }
ok()   { echo -e "${GREEN}[OK]${NC}    $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }

# Check if already installed
if [ -d "$FONT_DIR" ] && ls "$FONT_DIR"/*.ttf >/dev/null 2>&1; then
    ok "JetBrainsMono Nerd Font already installed at $FONT_DIR"
    fc-cache -fv "$FONT_DIR" >/dev/null 2>&1
    exit 0
fi

info "Installing JetBrainsMono Nerd Font v${NF_VERSION}..."
mkdir -p "$FONT_DIR" "$TMP"

# Download
if command -v curl >/dev/null 2>&1; then
    curl -fsSL --progress-bar -o "$TMP/JBM.zip" "$NF_URL"
elif command -v wget >/dev/null 2>&1; then
    wget -q --show-progress -O "$TMP/JBM.zip" "$NF_URL"
else
    warn "Neither curl nor wget found. Install one and retry."
    exit 1
fi

# Unzip
unzip -q "$TMP/JBM.zip" "*.ttf" -d "$FONT_DIR" 2>/dev/null || {
    # Some versions use different internal structure
    unzip -q "$TMP/JBM.zip" -d "$TMP/extracted"
    find "$TMP/extracted" -name "*.ttf" -exec cp {} "$FONT_DIR/" \;
}

# Cleanup
rm -rf "$TMP"

# Rebuild font cache
info "Rebuilding font cache..."
fc-cache -f "$FONT_DIR"

ok "JetBrainsMono Nerd Font installed."
info "Fonts in $FONT_DIR:"
ls "$FONT_DIR"/*.ttf | head -6 | sed 's/^/  /'
echo "  ..."
echo ""
info "To verify: fc-list | grep -i 'JetBrains'"
