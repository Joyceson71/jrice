#!/bin/bash
# ==========================================================================
# J-RICE deploy script — symlink configs to ~/.config/
# Run once after cloning or as jd (not root) on the target Kali system.
# Safe to re-run; uses ln -sfT so symlinks are updated.
# ==========================================================================

set -euo pipefail

JRICE="$HOME/jrice"
CONFIG="$HOME/.config"
BACKUP="$JRICE/backups/deploy-backup-$(date +%Y%m%d-%H%M%S)"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()    { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
err()     { echo -e "${RED}[ERR]${NC}   $*"; }
ok()      { echo -e "${GREEN}[OK]${NC}    $*"; }

# Check we're in the right place
[ -d "$JRICE" ] || { err "jrice directory not found at $JRICE"; exit 1; }

info "J-RICE deploy starting..."
info "Source: $JRICE"
info "Target: $CONFIG"
mkdir -p "$CONFIG" "$BACKUP"

# ---------------------------------------------------------------------------
# Helper: backup + symlink
# ---------------------------------------------------------------------------
link() {
    local src="$1"
    local dst="$2"
    local parent; parent="$(dirname "$dst")"
    mkdir -p "$parent"

    # Backup existing non-symlink
    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        warn "Backing up existing: $dst → $BACKUP/"
        cp -r "$dst" "$BACKUP/"
    fi

    ln -sfT "$src" "$dst"
    ok "Linked: $dst → $src"
}

# ---------------------------------------------------------------------------
# Hyprland
# ---------------------------------------------------------------------------
link "$JRICE/hypr/hyprland.lua"   "$CONFIG/hypr/hyprland.lua"
link "$JRICE/hypr/lua"            "$CONFIG/hypr/lua"
link "$JRICE/hypr/hyprpaper.conf" "$CONFIG/hypr/hyprpaper.conf"
link "$JRICE/hypr/hyprlock.conf"  "$CONFIG/hypr/hyprlock.conf"
link "$JRICE/hypr/hypridle.conf"  "$CONFIG/hypr/hypridle.conf"

# ---------------------------------------------------------------------------
# Waybar
# ---------------------------------------------------------------------------
link "$JRICE/waybar/config.jsonc" "$CONFIG/waybar/config.jsonc"
link "$JRICE/waybar/style.css"    "$CONFIG/waybar/style.css"

# ---------------------------------------------------------------------------
# Wofi
# ---------------------------------------------------------------------------
link "$JRICE/wofi/config"     "$CONFIG/wofi/config"
link "$JRICE/wofi/style.css"  "$CONFIG/wofi/style.css"

# ---------------------------------------------------------------------------
# Kitty
# ---------------------------------------------------------------------------
link "$JRICE/kitty/kitty.conf"  "$CONFIG/kitty/kitty.conf"
link "$JRICE/kitty/theme.conf"  "$CONFIG/kitty/theme.conf"

# ---------------------------------------------------------------------------
# SwayNC
# ---------------------------------------------------------------------------
link "$JRICE/swaync/config.json" "$CONFIG/swaync/config.json"
link "$JRICE/swaync/style.css"   "$CONFIG/swaync/style.css"

# ---------------------------------------------------------------------------
# Generate initial theme files if not present
# ---------------------------------------------------------------------------
if [ ! -f "$JRICE/generated/theme-vars.css" ]; then
    info "Generating initial theme files..."
    python3 "$JRICE/scripts/theme.py" reload
else
    info "Theme files already present."
fi

# ---------------------------------------------------------------------------
# Create screenshots directory
# ---------------------------------------------------------------------------
mkdir -p "$HOME/Pictures/Screenshots"
ok "Screenshots directory: $HOME/Pictures/Screenshots"

# ---------------------------------------------------------------------------
# Make scripts executable
# ---------------------------------------------------------------------------
chmod +x "$JRICE/scripts/"*.sh "$JRICE/scripts/"*.py 2>/dev/null || true
ok "Scripts made executable."

echo ""
info "Deploy complete!"
echo ""
echo "  Next steps:"
echo "  1. Install missing packages:    bash $JRICE/scripts/install-deps.sh"
echo "  2. Install Nerd Fonts:          bash $JRICE/scripts/install-fonts.sh"
echo "  3. Apply current theme:         python3 $JRICE/scripts/theme.py reload"
echo "  4. Start Hyprland from your display manager or TTY."
echo ""
echo "  To switch themes (from inside Hyprland):"
echo "    Super + Shift + T          Cycle to next theme"
echo "    Super + Shift + G          Wallpaper gallery"
echo "    Click '  Theme' in Waybar  Graphical theme picker"
