#!/bin/bash
# ==========================================================================
# J-RICE Wayland Session, D-Bus & Portal Initializer (Kali / Debian)
# Called once from Hyprland autostart (hypr/lua/autostart.lua).
# ==========================================================================

LOG="${XDG_RUNTIME_DIR:-/tmp}/jrice-session-init.log"
exec >"$LOG" 2>&1

echo "[$(date -Iseconds)] J-RICE session-init starting"
echo "  WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-unset}"
echo "  HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-unset}"
echo "  XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-unset}"

# --------------------------------------------------------------------------
# 1. Export Wayland/Hyprland environment to D-Bus & systemd user session
# --------------------------------------------------------------------------
export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-Hyprland}"
export XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-wayland}"
export XDG_SESSION_DESKTOP="${XDG_SESSION_DESKTOP:-Hyprland}"

ENV_VARS=(
    WAYLAND_DISPLAY
    DISPLAY
    HYPRLAND_INSTANCE_SIGNATURE
    XDG_CURRENT_DESKTOP
    XDG_SESSION_TYPE
    XDG_SESSION_DESKTOP
    QT_QPA_PLATFORM
    QT_QPA_PLATFORMTHEME
    QT_STYLE_OVERRIDE
    GDK_BACKEND
    MOZ_ENABLE_WAYLAND
    ELECTRON_OZONE_PLATFORM_HINT
    XCURSOR_THEME
    XCURSOR_SIZE
    HYPRCURSOR_THEME
    HYPRCURSOR_SIZE
)

if command -v dbus-update-activation-environment >/dev/null 2>&1; then
    dbus-update-activation-environment --systemd "${ENV_VARS[@]}" && \
        echo "OK: dbus-update-activation-environment" || \
        echo "WARN: dbus-update-activation-environment failed"
fi

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user import-environment "${ENV_VARS[@]}" 2>/dev/null && \
        echo "OK: systemctl --user import-environment" || \
        echo "WARN: systemctl --user import-environment skipped (no user systemd)"
fi

# --------------------------------------------------------------------------
# 2. Ensure portal preference config exists (Hyprland + GTK FileChooser)
# --------------------------------------------------------------------------
PORTAL_DIR="$HOME/.config/xdg-desktop-portal"
if [ ! -f /usr/share/xdg-desktop-portal/hyprland-portals.conf ] && \
   [ ! -f "$PORTAL_DIR/hyprland-portals.conf" ]; then
    mkdir -p "$PORTAL_DIR"
    cat > "$PORTAL_DIR/hyprland-portals.conf" <<'EOF'
[preferred]
default=hyprland;gtk
org.freedesktop.impl.portal.FileChooser=gtk
EOF
    echo "OK: created $PORTAL_DIR/hyprland-portals.conf"
fi

# --------------------------------------------------------------------------
# 3. Helper to resolve Debian/Kali (/usr/libexec) vs legacy (/usr/lib) paths
# --------------------------------------------------------------------------
find_bin() {
    for candidate in "$@"; do
        if [ -x "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

# --------------------------------------------------------------------------
# 4. Restart XDG desktop portals cleanly in order
# --------------------------------------------------------------------------
PORTAL_HYPR=$(find_bin \
    /usr/libexec/xdg-desktop-portal-hyprland \
    /usr/lib/xdg-desktop-portal-hyprland || true)

PORTAL_GTK=$(find_bin \
    /usr/libexec/xdg-desktop-portal-gtk \
    /usr/lib/xdg-desktop-portal-gtk || true)

PORTAL_CORE=$(find_bin \
    /usr/libexec/xdg-desktop-portal \
    /usr/lib/xdg-desktop-portal || true)

# Prefer systemd user units if present and active, otherwise launch binaries
if command -v systemctl >/dev/null 2>&1 && \
   systemctl --user list-unit-files xdg-desktop-portal.service >/dev/null 2>&1; then
    systemctl --user stop xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk xdg-desktop-portal-wlr 2>/dev/null || true
    sleep 0.3
    systemctl --user start xdg-desktop-portal-hyprland 2>/dev/null || {
        [ -n "$PORTAL_HYPR" ] && "$PORTAL_HYPR" &
    }
    sleep 0.6
    if [ -n "$PORTAL_GTK" ]; then
        systemctl --user start xdg-desktop-portal-gtk 2>/dev/null || "$PORTAL_GTK" &
    fi
    sleep 0.3
    systemctl --user start xdg-desktop-portal 2>/dev/null || {
        [ -n "$PORTAL_CORE" ] && "$PORTAL_CORE" --replace &
    }
    echo "OK: portals started via systemd/binary fallback"
else
    pkill -x xdg-desktop-portal-hyprland 2>/dev/null || true
    pkill -x xdg-desktop-portal-gtk 2>/dev/null || true
    pkill -x xdg-desktop-portal-wlr 2>/dev/null || true
    pkill -x xdg-desktop-portal 2>/dev/null || true
    sleep 0.3

    if [ -n "$PORTAL_HYPR" ]; then
        "$PORTAL_HYPR" &
        echo "Started: $PORTAL_HYPR"
        sleep 0.6
    else
        echo "WARN: xdg-desktop-portal-hyprland not found"
    fi

    if [ -n "$PORTAL_GTK" ]; then
        "$PORTAL_GTK" &
        echo "Started: $PORTAL_GTK"
        sleep 0.3
    fi

    if [ -n "$PORTAL_CORE" ]; then
        "$PORTAL_CORE" --replace &
        echo "Started: $PORTAL_CORE"
    else
        echo "WARN: xdg-desktop-portal not found"
    fi
fi

# --------------------------------------------------------------------------
# 5. Start PolicyKit authentication agent (Kali path first)
# --------------------------------------------------------------------------
if ! pgrep -f "polkit-gnome-authentication-agent-1" >/dev/null 2>&1; then
    POLKIT_BIN=$(find_bin \
        /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 \
        /usr/libexec/polkit-gnome-authentication-agent-1 \
        /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 || true)
    if [ -n "$POLKIT_BIN" ]; then
        "$POLKIT_BIN" &
        echo "Started: $POLKIT_BIN"
    else
        echo "WARN: polkit-gnome-authentication-agent-1 not found"
    fi
else
    echo "SKIP: polkit agent already running"
fi

echo "[$(date -Iseconds)] J-RICE session-init finished"
