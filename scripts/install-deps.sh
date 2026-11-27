#!/bin/bash
# ==========================================================================
# J-RICE dependency installer — Kali Linux / Debian Rolling
# Run as: bash install-deps.sh
# DO NOT run as root; uses sudo internally where needed.
# ==========================================================================

set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
skip()  { echo -e "${CYAN}[SKIP]${NC}  $*"; }

has() { command -v "$1" >/dev/null 2>&1; }

echo ""
echo "J-RICE dependency installer for Kali Linux"
echo "==========================================="
echo ""

# ---------------------------------------------------------------------------
# 1. Update apt
# ---------------------------------------------------------------------------
info "Updating package lists..."
sudo apt-get update -qq

# ---------------------------------------------------------------------------
# 2. Core Wayland / Hyprland ecosystem (Debian/Kali package names)
# ---------------------------------------------------------------------------
info "Installing core Wayland & desktop packages..."
CORE_PKGS=(
    # Wayland compositor & Hyprland ecosystem
    hyprland
    hyprpaper
    hyprlock
    hypridle

    # Bar, terminal, launcher, notifications
    waybar
    kitty
    wofi
    sway-notification-center

    # Browser & file manager (preserve XFCE Thunar)
    firefox-esr
    thunar

    # Screenshot & clipboard tools
    grim
    slurp
    wl-clipboard

    # Network & Bluetooth tray
    network-manager-gnome

    # Audio (PipeWire stack)
    pipewire
    pipewire-audio
    pipewire-pulse
    wireplumber
    pavucontrol

    # XDG portals & D-Bus
    dbus-user-session
    xdg-desktop-portal
    xdg-desktop-portal-gtk
    xdg-desktop-portal-hyprland

    # Brightness & Polkit agent
    brightnessctl
    policykit-1-gnome

    # Fonts & font tools
    fontconfig
    fonts-jetbrains-mono
    fonts-noto
    fonts-noto-color-emoji

    # GTK & Qt theming
    lxappearance
    adwaita-icon-theme
    papirus-icon-theme
    qt5ct
    qt6ct
    qt5-style-kvantum
    qt6-style-kvantum

    # Python GTK3 + Pillow (thumbnail wallpaper gallery & theme tools)
    python3
    python3-gi
    gir1.2-gtk-3.0
    gir1.2-gdkpixbuf-2.0
    python3-pil

    # Utilities, installers & input diagnostics
    curl
    unzip
    jq
    zenity
    imagemagick
    libnotify-bin
    htop
    wev
)

MISSING=()
for pkg in "${CORE_PKGS[@]}"; do
    if dpkg -l "$pkg" 2>/dev/null | grep -q "^ii"; then
        skip "$pkg (already installed)"
    else
        MISSING+=("$pkg")
    fi
done

if [ ${#MISSING[@]} -gt 0 ]; then
    info "Installing missing packages: ${MISSING[*]}"
    if ! sudo apt-get install -y --no-install-recommends "${MISSING[@]}"; then
        warn "Batch apt install had errors; trying individually..."
        for pkg in "${MISSING[@]}"; do
            if sudo apt-get install -y --no-install-recommends "$pkg" 2>/dev/null; then
                ok "Installed $pkg"
            else
                warn "FAILED: $pkg — not available or held in current Kali apt snapshot"
            fi
        done
    fi
else
    ok "All core packages already installed."
fi

# ---------------------------------------------------------------------------
# 3. Ensure XDG desktop portal configuration for Hyprland exists
# ---------------------------------------------------------------------------
PORTAL_USER_DIR="$HOME/.config/xdg-desktop-portal"
if [ ! -f /usr/share/xdg-desktop-portal/hyprland-portals.conf ] && \
   [ ! -f "$PORTAL_USER_DIR/hyprland-portals.conf" ]; then
    info "Creating user portal configuration at $PORTAL_USER_DIR/hyprland-portals.conf..."
    mkdir -p "$PORTAL_USER_DIR"
    cat > "$PORTAL_USER_DIR/hyprland-portals.conf" <<'EOF'
[preferred]
default=hyprland;gtk
org.freedesktop.impl.portal.FileChooser=gtk
EOF
    ok "Created $PORTAL_USER_DIR/hyprland-portals.conf"
fi

# ---------------------------------------------------------------------------
# 4. PipeWire user services
# ---------------------------------------------------------------------------
info "Enabling PipeWire services for current user..."
if command -v systemctl >/dev/null 2>&1; then
    systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null \
        && ok "PipeWire enabled" \
        || warn "PipeWire enable skipped (no active systemd user session yet; will start on login)"
fi

# ---------------------------------------------------------------------------
# 5. Verify critical executables & helper paths
# ---------------------------------------------------------------------------
echo ""
info "Checking critical executables..."
CRIT=(
    Hyprland hyprctl hyprlock hypridle hyprpaper
    waybar kitty wofi swaync swaync-client
    grim slurp wl-copy brightnessctl nm-applet
    firefox-esr thunar notify-send wev
)
ALL_OK=1
for bin in "${CRIT[@]}"; do
    if has "$bin"; then
        ok "$bin: $(command -v "$bin")"
    else
        warn "MISSING: $bin"
        ALL_OK=0
    fi
done

echo ""
info "Checking Kali/Debian helper binaries..."
HELPERS=(
    "/usr/libexec/xdg-desktop-portal"
    "/usr/libexec/xdg-desktop-portal-hyprland"
    "/usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1"
)
for helper in "${HELPERS[@]}"; do
    if [ -x "$helper" ]; then
        ok "$helper"
    else
        warn "Not found at $helper (session-init.sh will also check /usr/lib fallback)"
    fi
done

echo ""
info "Checking Python GTK3 & Pillow bindings..."
if python3 -c "import gi; gi.require_version('Gtk', '3.0'); from gi.repository import Gtk, GdkPixbuf" 2>/dev/null; then
    ok "Python GTK3 + GdkPixbuf available (thumbnail gallery ready)"
else
    warn "Python GTK3 (python3-gi / gir1.2-gtk-3.0) unavailable; wallpaper gallery will use Wofi thumbnail fallback"
fi

if [ "$ALL_OK" -eq 1 ]; then
    echo ""
    ok "All critical binaries found!"
else
    echo ""
    warn "Some binaries are missing. On Kali Linux Rolling:"
    warn "  1. Ensure kali-rolling is enabled in /etc/apt/sources.list"
    warn "  2. Run: sudo apt update && sudo apt full-upgrade"
    warn "  3. Do NOT add Ubuntu PPAs (ppa:hyprwm/hyprland) on Kali/Debian"
fi

echo ""
info "Next: run 'bash $(dirname "$0")/install-fonts.sh' and 'bash $(dirname "$0")/deploy.sh'"
