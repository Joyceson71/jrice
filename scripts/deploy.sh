#!/bin/bash
# ==========================================================================
# J-RICE deploy script — symlink configs to ~/.config/
# Safe to re-run; preserves XFCE and backs up any replaced non-symlink files.
# ==========================================================================

set -euo pipefail

JRICE="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$HOME/.config"
BACKUP="$JRICE/backups/deploy-backup-$(date +%Y%m%d-%H%M%S)"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }
err()  { echo -e "${RED}[ERR]${NC}   $*"; }
ok()   { echo -e "${GREEN}[OK]${NC}    $*"; }

[ -d "$JRICE" ] || { err "jrice directory not found at $JRICE"; exit 1; }

info "J-RICE deploy starting..."
info "Source: $JRICE"
info "Target: $CONFIG"
mkdir -p "$CONFIG" "$BACKUP"

link() {
    local src="$1"
    local dst="$2"
    local parent
    parent="$(dirname "$dst")"
    mkdir -p "$parent"

    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        warn "Backing up existing: $dst -> $BACKUP/"
        cp -r "$dst" "$BACKUP/"
    fi

    ln -sfT "$src" "$dst"
    ok "Linked: $dst -> $src"
}

# Generate initial theme files first so theme-vars.css / hyprpaper / hyprlock exist
info "Generating theme fragments..."
JRICE_ROOT="$JRICE" python3 "$JRICE/scripts/theme.py" reload --no-reload

# Hyprland
link "$JRICE/hypr/hyprland.lua"   "$CONFIG/hypr/hyprland.lua"
link "$JRICE/hypr/lua"            "$CONFIG/hypr/lua"
link "$JRICE/hypr/hyprpaper.conf" "$CONFIG/hypr/hyprpaper.conf"
link "$JRICE/hypr/hyprlock.conf"  "$CONFIG/hypr/hyprlock.conf"
link "$JRICE/hypr/hypridle.conf"  "$CONFIG/hypr/hypridle.conf"

# Waybar (+ portable theme-vars.css import)
link "$JRICE/waybar/config.jsonc"      "$CONFIG/waybar/config.jsonc"
link "$JRICE/waybar/style.css"         "$CONFIG/waybar/style.css"
link "$JRICE/generated/theme-vars.css" "$CONFIG/waybar/theme-vars.css"

# Wofi (+ portable theme-vars.css import)
link "$JRICE/wofi/config"              "$CONFIG/wofi/config"
link "$JRICE/wofi/style.css"           "$CONFIG/wofi/style.css"
link "$JRICE/generated/theme-vars.css" "$CONFIG/wofi/theme-vars.css"

# Kitty
link "$JRICE/kitty/kitty.conf"  "$CONFIG/kitty/kitty.conf"
link "$JRICE/kitty/theme.conf"  "$CONFIG/kitty/theme.conf"

# SwayNC (+ portable theme-vars.css import)
link "$JRICE/swaync/config.json"       "$CONFIG/swaync/config.json"
link "$JRICE/swaync/style.css"         "$CONFIG/swaync/style.css"
link "$JRICE/generated/theme-vars.css" "$CONFIG/swaync/theme-vars.css"

# Qt5ct / Qt6ct color schemes
if [ -f "$JRICE/generated/qt-colors.conf" ]; then
    mkdir -p "$CONFIG/qt5ct/colors" "$CONFIG/qt6ct/colors"
    ln -sfT "$JRICE/generated/qt-colors.conf" "$CONFIG/qt5ct/colors/jrice.conf"
    ln -sfT "$JRICE/generated/qt-colors.conf" "$CONFIG/qt6ct/colors/jrice.conf"
    ok "Linked Qt5/Qt6 color schemes"
fi

# Screenshots directory & executable bits
mkdir -p "$HOME/Pictures/Screenshots"
chmod +x "$JRICE/scripts/"*.sh "$JRICE/scripts/"*.py 2>/dev/null || true
ok "Scripts executable and screenshots dir ready"

echo ""
info "Deploy complete!"
echo "  1. Install packages: bash $JRICE/scripts/install-deps.sh"
echo "  2. Install fonts:    bash $JRICE/scripts/install-fonts.sh"
echo "  3. Inside Hyprland:  python3 $JRICE/scripts/theme.py reload"
echo "  4. Diagnose Super:   bash $JRICE/scripts/diagnose-super.sh"
