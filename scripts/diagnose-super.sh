#!/bin/bash
# ==========================================================================
# J-RICE Super Key & Hyprland Binding Diagnostic Script
# Run INSIDE a real Kali Hyprland session (e.g. from Kitty terminal).
# ==========================================================================

set -u

echo "============================================="
echo " J-RICE Super Key & Hyprland Session Audit"
echo "============================================="
echo "Date: $(date)"
echo "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-UNSET}"
echo "HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-UNSET}"
echo "XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-UNSET}"
echo ""

if ! command -v hyprctl >/dev/null 2>&1; then
    echo "ERROR: hyprctl not found in PATH."
    exit 1
fi

if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    echo "ERROR: Not inside an active Hyprland session (HYPRLAND_INSTANCE_SIGNATURE is unset)."
    echo "Switch to your Hyprland TTY/session and run this inside Kitty."
    exit 1
fi

echo "--- 1. Hyprland Version ---"
hyprctl version | head -n 10
echo ""

echo "--- 2. Config Errors (hyprctl configerrors) ---"
hyprctl configerrors 2>&1 || true
echo ""

echo "--- 3. Symlink Check (~/.config/hypr) ---"
ls -la "$HOME/.config/hypr/" "$HOME/.config/hypr/lua/" 2>&1 || true
echo ""

echo "--- 4. Registered SUPER Keybindings (modmask 64+) ---"
if command -v jq >/dev/null 2>&1; then
    hyprctl binds -j | jq -r '.[] | select(.modmask >= 64) | "modmask=\(.modmask) key=\(.key) -> \(.dispatcher) \(.arg)"'
    TOTAL_SUPER=$(hyprctl binds -j | jq '[.[] | select(.modmask >= 64)] | length')
    echo "Total SUPER bindings loaded: $TOTAL_SUPER"
else
    hyprctl binds | head -n 60
fi
echo ""

echo "--- 5. Keyboard Devices & Layout Options ---"
if command -v jq >/dev/null 2>&1; then
    hyprctl devices -j | jq '.keyboards[] | {name, main, active_keymap, layout, variant, options, model}'
else
    hyprctl devices
fi
echo ""

echo "--- 6. Hyprland Log Errors (Lua / Bind / Input) ---"
LOG_FILE=$(find "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr" "$HOME/.cache/hyprland" -name "hyprland.log" 2>/dev/null | head -n 1)
if [ -n "$LOG_FILE" ]; then
    echo "Log: $LOG_FILE"
    grep -iE "lua|error|warn|bind|super|xkb" "$LOG_FILE" | tail -n 30 || true
else
    echo "No hyprland.log found."
fi
echo ""

echo "--- 7. Portal & D-Bus Check ---"
ps aux | grep -E "xdg-desktop-portal|polkit-gnome|waybar|hyprpaper|swaync|hypridle" | grep -v grep || true
echo ""

echo "--- 8. Interactive Key Event Check ---"
if command -v wev >/dev/null 2>&1; then
    echo "Run 'wev -f wl_keyboard:key' in Kitty and press your physical Super/Win key."
    echo "Look for: sym: Super_L (or Super_R). If you see Alt_L, Meta_L, or nothing:"
    echo "  - Laptop Win-Lock / Fn+Win toggle may be disabling Super"
    echo "  - VirtualBox/VMware host key may be grabbing Super"
    echo "  - Check kb_options in hypr/hyprland.lua"
else
    echo "Install 'wev' (sudo apt install wev) to inspect raw Wayland key events."
fi
