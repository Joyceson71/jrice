#!/bin/sh
# J-RICE logout / power menu
# Uses wofi --dmenu for consistent theme styling.

set -eu

command -v wofi >/dev/null 2>&1 || {
    echo "wofi not found" >&2
    exit 1
}

MENU="Lock\nSleep\nLogout\nReboot\nShutdown"

CHOICE=$(printf '%b' "$MENU" | wofi \
    --dmenu \
    --prompt "Power" \
    --insensitive \
    --width 220 \
    --height 240 \
    --no-actions \
    --gtk-dark || true)

case "$CHOICE" in
    Lock)     exec hyprlock ;;
    Sleep)    exec systemctl suspend ;;
    Logout)   hyprctl dispatch 'hl.dsp.exit()' 2>/dev/null || hyprctl dispatch exit ;;
    Reboot)   exec systemctl reboot ;;
    Shutdown) exec systemctl poweroff ;;
    *)        exit 0 ;;
esac
