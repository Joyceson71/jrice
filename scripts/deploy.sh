#!/bin/bash
# ==========================================================================
# J-RICE deployment script with structured backups and automatic rollback.
# Safe to re-run (idempotent), preserves XFCE, and works from any repo path.
# ==========================================================================

set -euo pipefail

JRICE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP="$JRICE/backups/deploy-backup-$(date +%Y%m%d-%H%M%S)-$$"
TX_LOG=""
BACKUP_USED=0

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }
err()  { echo -e "${RED}[ERR]${NC}   $*"; }
ok()   { echo -e "${GREEN}[OK]${NC}    $*"; }

[ -d "$JRICE" ] || { err "Repository directory not found: $JRICE"; exit 1; }

TX_LOG="$(mktemp "${TMPDIR:-/tmp}/jrice-deploy-tx.XXXXXX")"

rollback() {
    local rc=$?
    trap - ERR
    err "Deployment failed (exit $rc). Rolling back changes..."
    if [ -n "$TX_LOG" ] && [ -f "$TX_LOG" ]; then
        # Reverse lines so rollback happens in LIFO order
        local lines=()
        while IFS= read -r line; do
            lines+=("$line")
        done < "$TX_LOG"
        for (( idx=${#lines[@]}-1; idx>=0; idx-- )); do
            IFS='|' read -r action dst backup_path prev_target <<< "${lines[$idx]}"
            case "$action" in
                created)
                    rm -f "$dst"
                    ;;
                replaced_symlink)
                    rm -f "$dst"
                    ln -s "$prev_target" "$dst" 2>/dev/null || true
                    ;;
                replaced_entry)
                    rm -rf "$dst"
                    if [ -n "$backup_path" ] && { [ -e "$backup_path" ] || [ -L "$backup_path" ]; }; then
                        mkdir -p "$(dirname "$dst")"
                        mv "$backup_path" "$dst" 2>/dev/null || cp -a "$backup_path" "$dst"
                    fi
                    ;;
            esac
        done
    fi
    rm -f "$TX_LOG"
    err "Rollback finished."
    exit "$rc"
}
trap rollback ERR

cleanup_tx() {
    [ -n "$TX_LOG" ] && rm -f "$TX_LOG" || true
}
trap cleanup_tx EXIT

info "J-RICE deploy starting..."
info "Source: $JRICE"
info "Target: $CONFIG"
mkdir -p "$CONFIG"

link_item() {
    local src="$1"
    local dst="$2"
    local parent rel backup_dst

    [ -e "$src" ] || { err "Missing source file/dir: $src"; return 1; }
    parent="$(dirname "$dst")"
    mkdir -p "$parent"

    rel="${dst#"$CONFIG"/}"
    backup_dst="$BACKUP/$rel"

    if [ -L "$dst" ]; then
        local cur
        cur="$(readlink "$dst")"
        if [ "$(readlink -f "$dst" 2>/dev/null || true)" = "$(readlink -f "$src" 2>/dev/null || true)" ]; then
            ok "Unchanged: $dst -> $src"
            return 0
        fi
        mkdir -p "$(dirname "$backup_dst")"
        warn "Backing up existing symlink: $dst -> $backup_dst (target: $cur)"
        mv "$dst" "$backup_dst"
        BACKUP_USED=1
        printf 'replaced_entry|%s|%s|\n' "$dst" "$backup_dst" >> "$TX_LOG"
    elif [ -e "$dst" ]; then
        mkdir -p "$(dirname "$backup_dst")"
        warn "Backing up existing entry: $dst -> $backup_dst"
        mv "$dst" "$backup_dst"
        BACKUP_USED=1
        printf 'replaced_entry|%s|%s|\n' "$dst" "$backup_dst" >> "$TX_LOG"
    else
        printf 'created|%s||\n' "$dst" >> "$TX_LOG"
    fi

    ln -s "$src" "$dst"
    ok "Linked: $dst -> $src"
}

# Generate initial theme files cleanly before symlinking
info "Generating initial theme files..."
JRICE_ROOT="$JRICE" python3 "$JRICE/scripts/theme.py" reload --no-reload

# Link repo pointer so configs/keybinds work regardless of clone path
link_item "$JRICE" "$CONFIG/jrice"

# Hyprland
link_item "$JRICE/hypr/hyprland.lua"   "$CONFIG/hypr/hyprland.lua"
link_item "$JRICE/hypr/lua"            "$CONFIG/hypr/lua"
link_item "$JRICE/hypr/hyprpaper.conf" "$CONFIG/hypr/hyprpaper.conf"
link_item "$JRICE/hypr/hyprlock.conf"  "$CONFIG/hypr/hyprlock.conf"
link_item "$JRICE/hypr/hypridle.conf"  "$CONFIG/hypr/hypridle.conf"

# Waybar (+ portable theme-vars.css)
link_item "$JRICE/waybar/config.jsonc"      "$CONFIG/waybar/config.jsonc"
link_item "$JRICE/waybar/style.css"         "$CONFIG/waybar/style.css"
link_item "$JRICE/generated/theme-vars.css" "$CONFIG/waybar/theme-vars.css"

# Wofi (+ portable theme-vars.css)
link_item "$JRICE/wofi/config"              "$CONFIG/wofi/config"
link_item "$JRICE/wofi/style.css"           "$CONFIG/wofi/style.css"
link_item "$JRICE/generated/theme-vars.css" "$CONFIG/wofi/theme-vars.css"

# Kitty
link_item "$JRICE/kitty/kitty.conf" "$CONFIG/kitty/kitty.conf"
link_item "$JRICE/kitty/theme.conf" "$CONFIG/kitty/theme.conf"

# SwayNC (+ portable theme-vars.css)
link_item "$JRICE/swaync/config.json"       "$CONFIG/swaync/config.json"
link_item "$JRICE/swaync/style.css"         "$CONFIG/swaync/style.css"
link_item "$JRICE/generated/theme-vars.css" "$CONFIG/swaync/theme-vars.css"

# Qt5ct / Qt6ct color schemes
if [ -f "$JRICE/generated/qt-colors.conf" ]; then
    link_item "$JRICE/generated/qt-colors.conf" "$CONFIG/qt5ct/colors/jrice.conf"
    link_item "$JRICE/generated/qt-colors.conf" "$CONFIG/qt6ct/colors/jrice.conf"
fi

# Screenshots dir & executable scripts
mkdir -p "$HOME/Pictures/Screenshots"
chmod +x "$JRICE/scripts/"*.sh "$JRICE/scripts/"*.py 2>/dev/null || true

# Verify no broken symlinks were created
BROKEN=0
for check_path in \
    "$CONFIG/jrice" \
    "$CONFIG/hypr/hyprland.lua" "$CONFIG/hypr/lua" \
    "$CONFIG/hypr/hyprpaper.conf" "$CONFIG/hypr/hyprlock.conf" "$CONFIG/hypr/hypridle.conf" \
    "$CONFIG/waybar/config.jsonc" "$CONFIG/waybar/style.css" "$CONFIG/waybar/theme-vars.css" \
    "$CONFIG/wofi/config" "$CONFIG/wofi/style.css" "$CONFIG/wofi/theme-vars.css" \
    "$CONFIG/kitty/kitty.conf" "$CONFIG/kitty/theme.conf" \
    "$CONFIG/swaync/config.json" "$CONFIG/swaync/style.css" "$CONFIG/swaync/theme-vars.css"
do
    if [ ! -e "$check_path" ]; then
        err "Broken symlink detected: $check_path"
        BROKEN=1
    fi
done
[ "$BROKEN" -eq 0 ] || { err "Symlink verification failed"; exit 1; }

echo ""
ok "Deploy complete!"
[ "$BACKUP_USED" -eq 1 ] && info "Backups saved in: $BACKUP"
info "XFCE configuration untouched."
