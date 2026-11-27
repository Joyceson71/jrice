#!/bin/bash
# ==========================================================================
# J-RICE Wayland Session, D-Bus, Portal & Singleton Daemon Initializer
# Called once from Hyprland autostart (hypr/lua/autostart.lua).
# Scopes all process checks to current UID and avoids broad pkill commands.
# ==========================================================================

set -u

JRICE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UID_CUR="$(id -u)"
LOG="${XDG_RUNTIME_DIR:-/tmp}/jrice-session-init.log"
exec >"$LOG" 2>&1

echo "[$(date -Iseconds)] J-RICE session-init starting (repo=$JRICE, uid=$UID_CUR)"
echo "  WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-unset}"
echo "  HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-unset}"

export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-Hyprland}"
export XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-wayland}"
export XDG_SESSION_DESKTOP="${XDG_SESSION_DESKTOP:-Hyprland}"

# Qt5ct is optional. Only select it when installed; otherwise Qt applications
# use their built-in platform theme without a missing-plugin warning.
if [ -z "${QT_QPA_PLATFORMTHEME:-}" ] && command -v qt5ct >/dev/null 2>&1; then
    export QT_QPA_PLATFORMTHEME=qt5ct
fi

ENV_VARS=(
    WAYLAND_DISPLAY
    DISPLAY
    HYPRLAND_INSTANCE_SIGNATURE
    XDG_CURRENT_DESKTOP
    XDG_SESSION_TYPE
    XDG_SESSION_DESKTOP
    QT_QPA_PLATFORM
    QT_QPA_PLATFORMTHEME
    GDK_BACKEND
    MOZ_ENABLE_WAYLAND
    ELECTRON_OZONE_PLATFORM_HINT
    XCURSOR_THEME
    XCURSOR_SIZE
    HYPRCURSOR_THEME
    HYPRCURSOR_SIZE
)

# --------------------------------------------------------------------------
# 1. Sync Wayland/Hyprland env to D-Bus and systemd user manager FIRST
# --------------------------------------------------------------------------
if command -v dbus-update-activation-environment >/dev/null 2>&1; then
    if dbus-update-activation-environment --systemd "${ENV_VARS[@]}"; then
        echo "OK: dbus-update-activation-environment"
    else
        echo "WARN: dbus-update-activation-environment failed"
    fi
fi

if command -v systemctl >/dev/null 2>&1 && systemctl --user status >/dev/null 2>&1; then
    if systemctl --user import-environment "${ENV_VARS[@]}"; then
        echo "OK: systemctl --user import-environment"
    else
        echo "WARN: systemctl --user import-environment failed"
    fi
fi

# --------------------------------------------------------------------------
# 2. Ensure Hyprland portal preference file exists
# --------------------------------------------------------------------------
PORTAL_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/xdg-desktop-portal"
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

find_bin() {
    for candidate in "$@"; do
        if [ -x "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

is_running_user() {
    pgrep -u "$UID_CUR" -x "$1" >/dev/null 2>&1
}

start_singleton() {
    local name="$1"; shift
    if ! command -v "$name" >/dev/null 2>&1; then
        echo "WARN: $name not installed, skipping"
        return 0
    fi
    if is_running_user "$name"; then
        echo "SKIP: $name already running for uid $UID_CUR"
        return 0
    fi
    nohup "$name" "$@" >/dev/null 2>&1 &
    echo "Started: $name $* (pid $!)"
}

# --------------------------------------------------------------------------
# 3. Start XDG portals without killing per-user services. They may also be
#    serving an XFCE session for the same UID.
# --------------------------------------------------------------------------
PORTAL_HYPR="$(find_bin /usr/libexec/xdg-desktop-portal-hyprland /usr/lib/xdg-desktop-portal-hyprland || true)"
PORTAL_GTK="$(find_bin /usr/libexec/xdg-desktop-portal-gtk /usr/lib/xdg-desktop-portal-gtk || true)"
PORTAL_CORE="$(find_bin /usr/libexec/xdg-desktop-portal /usr/lib/xdg-desktop-portal || true)"

PORTAL_SYSTEMD=0
if command -v systemctl >/dev/null 2>&1 && systemctl --user status >/dev/null 2>&1; then
    if systemctl --user start xdg-desktop-portal-hyprland.service \
        xdg-desktop-portal-gtk.service xdg-desktop-portal.service 2>/dev/null; then
        PORTAL_SYSTEMD=1
        echo "OK: portal services started through systemd user units"
    else
        echo "WARN: one or more portal units could not start; checking direct fallback"
    fi
fi

start_portal_fallback() {
    local binary="$1" process="$2"; shift 2
    [ -n "$binary" ] || { echo "WARN: $process binary not found"; return 0; }
    if pgrep -u "$UID_CUR" -x "$process" >/dev/null 2>&1; then
        echo "SKIP: $process already running for uid $UID_CUR"
        return 0
    fi
    nohup "$binary" "$@" >/dev/null 2>&1 &
    echo "Started portal fallback: $binary (pid $!)"
}

if [ "$PORTAL_SYSTEMD" -eq 0 ]; then
    start_portal_fallback "$PORTAL_HYPR" xdg-desktop-portal-hyprland
    start_portal_fallback "$PORTAL_GTK" xdg-desktop-portal-gtk
    start_portal_fallback "$PORTAL_CORE" xdg-desktop-portal --replace
fi

# --------------------------------------------------------------------------
# 4. PolicyKit authentication agent (Debian/Kali path first)
# --------------------------------------------------------------------------
if ! pgrep -u "$UID_CUR" -f "polkit-gnome-authentication-agent-1" >/dev/null 2>&1; then
    POLKIT_BIN="$(find_bin \
        /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 \
        /usr/libexec/polkit-gnome-authentication-agent-1 \
        /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 || true)"
    if [ -n "$POLKIT_BIN" ]; then
        nohup "$POLKIT_BIN" >/dev/null 2>&1 &
        echo "Started: $POLKIT_BIN"
    else
        echo "WARN: polkit-gnome-authentication-agent-1 not found"
    fi
else
    echo "SKIP: polkit-gnome-authentication-agent-1 already running"
fi

# --------------------------------------------------------------------------
# 5. Do not write desktop-wide GSettings here. Those values are shared with
#    XFCE; per-session styling is controlled by the Hyprland process env.
# --------------------------------------------------------------------------
echo "SKIP: global GTK settings left unchanged to preserve other desktop sessions"

# --------------------------------------------------------------------------
# 6. Regenerate theme artifacts before launching daemons, then start singletons
# --------------------------------------------------------------------------
if command -v python3 >/dev/null 2>&1 && [ -f "$JRICE/scripts/theme.py" ]; then
    JRICE_ROOT="$JRICE" python3 "$JRICE/scripts/theme.py" reload --no-reload || \
        echo "WARN: theme.py reload --no-reload returned $?"
fi

start_singleton waybar
start_singleton hyprpaper
start_singleton swaync
start_singleton nm-applet --indicator
start_singleton hypridle

echo "[$(date -Iseconds)] J-RICE session-init completed"
