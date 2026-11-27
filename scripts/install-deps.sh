#!/bin/bash
# ==========================================================================
# J-RICE dependency installer — Kali Linux / Debian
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
# 2. Core Wayland / Hyprland ecosystem
# ---------------------------------------------------------------------------
info "Installing core Wayland packages..."
CORE_PKGS=(
    # Wayland display server
    hyprland

    # Wallpaper daemon
    hyprpaper

    # Lock screen
    hyprlock

    # Idle daemon
    hypridle

    # Application launcher
    wofi

    # Notification daemon
    swaync

    # Screenshot tools
    grim
    slurp
    wl-clipboard

    # Clipboard manager
    wl-clipboard

    # Network manager applet
    network-manager-gnome

    # Audio (PipeWire stack)
    pipewire
    pipewire-audio
    pipewire-pulse
    wireplumber
    pavucontrol

    # XDG portals
    xdg-desktop-portal
    xdg-desktop-portal-gtk
    xdg-desktop-portal-hyprland

    # Brightness
    brightnessctl

    # PolicyKit agent
    policykit-1-gnome

    # Fonts
    fonts-jetbrains-mono
    fonts-noto
    fonts-noto-color-emoji

    # GTK theming
    lxappearance
    adwaita-icon-theme
    papirus-icon-theme

    # Qt theming
    qt5ct

    # File manager (from XFCE)
    thunar

    # Utilities
    jq
    python3
    python3-pip
    zenity
    imagemagick
    htop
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
    info "Installing: ${MISSING[*]}"
    sudo apt-get install -y --no-install-recommends "${MISSING[@]}" 2>&1 | tail -20 || {
        warn "Some packages failed. Trying individually..."
        for pkg in "${MISSING[@]}"; do
            sudo apt-get install -y --no-install-recommends "$pkg" 2>/dev/null && ok "Installed $pkg" || warn "FAILED: $pkg — may not be in Kali repos"
        done
    }
else
    ok "All core packages already installed."
fi

# ---------------------------------------------------------------------------
# 3. PipeWire autostart
# ---------------------------------------------------------------------------
info "Enabling PipeWire services for current user..."
systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null && ok "PipeWire enabled" || warn "PipeWire enable failed — may already be active"

# ---------------------------------------------------------------------------
# 4. Check for critical binaries
# ---------------------------------------------------------------------------
echo ""
info "Checking critical executables..."
CRIT=(hyprland hyprlock hypridle hyprpaper waybar wofi swaync grim slurp wl-copy brightnessctl nm-applet)
ALL_OK=1
for bin in "${CRIT[@]}"; do
    if has "$bin"; then
        ok "$bin: $(command -v "$bin")"
    else
        warn "MISSING: $bin"
        ALL_OK=0
    fi
done

if [ "$ALL_OK" -eq 1 ]; then
    echo ""
    ok "All critical binaries found!"
else
    echo ""
    warn "Some binaries are missing. See above. You may need to:"
    warn "  - Add additional apt sources"
    warn "  - Build from source (hyprlock/hypridle may need manual build on older Debian)"
    warn "  - Check: https://wiki.hyprland.org/Getting-Started/Installation/"
fi

# ---------------------------------------------------------------------------
# 5. Hyprland source for Kali (if apt install failed)
# ---------------------------------------------------------------------------
if ! has hyprland; then
    warn ""
    warn "hyprland not found via apt. Try the following PPA or build from source:"
    warn "  sudo add-apt-repository ppa:hyprwm/hyprland  (Ubuntu/Debian)"
    warn "  or visit: https://github.com/hyprwm/Hyprland/releases"
fi

echo ""
info "Done. Run 'bash install-fonts.sh' next for Nerd Fonts."
