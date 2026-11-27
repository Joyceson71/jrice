#!/bin/sh
# J-RICE logout / power menu
# Uses wofi --dmenu for consistent theme styling.

MENU="Lock\nSleep\nLogout\nReboot\nShutdown"

CHOICE=$(printf "$MENU" | wofi \
    --dmenu \
    --prompt "Power" \
    --insensitive \
    --width 220 \
    --height 240 \
    --no-actions \
    --gtk-dark)

case "$CHOICE" in
    Lock)     hyprlock ;;
    Sleep)    systemctl suspend ;;
    Logout)   hyprctl dispatch 'hl.dsp.exit()' 2>/dev/null || hyprctl dispatch exit ;;
    Reboot)   systemctl reboot ;;
    Shutdown) systemctl poweroff ;;
esac
