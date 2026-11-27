#!/bin/bash
# ==========================================================================
# J-RICE dependency installer — Kali Linux / Debian Rolling
# Run as a normal user: bash scripts/install-deps.sh
# Uses sudo only for apt-get; never removes packages and preserves XFCE.
# ==========================================================================

set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }
err()  { echo -e "${RED}[ERR]${NC}   $*"; }
ok()   { echo -e "${GREEN}[OK]${NC}    $*"; }
skip() { echo -e "${CYAN}[SKIP]${NC}  $*"; }

has() { command -v "$1" >/dev/null 2>&1; }

if [ "$(id -u)" -eq 0 ]; then
    err "Do not run this script as root. Run as your normal user; sudo is used where needed."
    exit 1
fi

is_installed() {
    dpkg-query -W -f='${Status}\n' "$1" 2>/dev/null | grep -q "install ok installed"
}

in_apt_repo() {
    apt-cache show "$1" >/dev/null 2>&1
}

echo ""
echo "J-RICE dependency installer for Kali Linux"
echo "==========================================="
echo ""

# ---------------------------------------------------------------------------
# 1. Update apt metadata
# ---------------------------------------------------------------------------
info "Updating package lists..."
sudo apt-get update -qq

# ---------------------------------------------------------------------------
# 2. Mandatory vs Optional Kali/Debian packages
# ---------------------------------------------------------------------------
MANDATORY_PKGS=(
    hyprland
    hyprpaper
    hyprlock
    hypridle
    waybar
    kitty
    wofi
    sway-notification-center
    grim
    slurp
    wl-clipboard
    dbus-user-session
    xdg-desktop-portal
    xdg-desktop-portal-gtk
    xdg-desktop-portal-hyprland
    policykit-1-gnome
    pipewire
    pipewire-audio
    pipewire-pulse
    wireplumber
    network-manager-gnome
    fontconfig
    python3
    curl
    unzip
    thunar
    firefox-esr
)

OPTIONAL_PKGS=(
    brightnessctl
    pavucontrol
    fonts-noto
    fonts-noto-color-emoji
    adwaita-icon-theme
    papirus-icon-theme
    lxappearance
    qt5ct
    qt6ct
    qt5-style-kvantum
    qt6-style-kvantum
    python3-gi
    gir1.2-gtk-3.0
    gir1.2-gdkpixbuf-2.0
    python3-pil
    zenity
    imagemagick
    libnotify-bin
    htop
    wev
)

install_group() {
    local kind="$1"; shift
    local pkgs=("$@")
    local to_install=()
    local unavailable=()

    for pkg in "${pkgs[@]}"; do
        if is_installed "$pkg"; then
            skip "$pkg (already installed)"
        elif in_apt_repo "$pkg"; then
            to_install+=("$pkg")
        else
            unavailable+=("$pkg")
        fi
    done

    if [ ${#unavailable[@]} -gt 0 ]; then
        if [ "$kind" = "mandatory" ]; then
            err "Mandatory packages not found in apt repos: ${unavailable[*]}"
            MISSING_MANDATORY=1
        else
            warn "Optional packages not in current apt snapshot (skipping): ${unavailable[*]}"
        fi
    fi

    if [ ${#to_install[@]} -gt 0 ]; then
        info "Installing $kind packages: ${to_install[*]}"
        if ! sudo apt-get install -y --no-install-recommends "${to_install[@]}"; then
            warn "Batch install for $kind packages failed; trying individually..."
            for pkg in "${to_install[@]}"; do
                if sudo apt-get install -y --no-install-recommends "$pkg"; then
                    ok "Installed $pkg"
                elif [ "$kind" = "mandatory" ]; then
                    err "FAILED mandatory package: $pkg"
                    MISSING_MANDATORY=1
                else
                    warn "FAILED optional package: $pkg"
                fi
            done
        fi
    else
        ok "All available $kind packages already installed."
    fi
}

MISSING_MANDATORY=0
install_group "mandatory" "${MANDATORY_PKGS[@]}"
echo ""
install_group "optional" "${OPTIONAL_PKGS[@]}"

# ---------------------------------------------------------------------------
# 3. Ensure XDG portal configuration for Hyprland exists
# ---------------------------------------------------------------------------
PORTAL_USER_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/xdg-desktop-portal"
if [ ! -f /usr/share/xdg-desktop-portal/hyprland-portals.conf ] && \
   [ ! -f "$PORTAL_USER_DIR/hyprland-portals.conf" ]; then
    info "Creating portal preference at $PORTAL_USER_DIR/hyprland-portals.conf..."
    mkdir -p "$PORTAL_USER_DIR"
    cat > "$PORTAL_USER_DIR/hyprland-portals.conf" <<'EOF'
[preferred]
default=hyprland;gtk
org.freedesktop.impl.portal.FileChooser=gtk
EOF
    ok "Created $PORTAL_USER_DIR/hyprland-portals.conf"
fi

# ---------------------------------------------------------------------------
# 4. Enable PipeWire user services if user systemd is active
# ---------------------------------------------------------------------------
if has systemctl && systemctl --user status >/dev/null 2>&1; then
    info "Enabling PipeWire user services..."
    systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null \
        && ok "PipeWire user services enabled" \
        || warn "Could not enable PipeWire user units right now"
fi

# ---------------------------------------------------------------------------
# 5. Verify critical executables & Kali helper paths
# ---------------------------------------------------------------------------
echo ""
info "Verifying critical executables..."
CRIT=(Hyprland hyprctl hyprlock hypridle hyprpaper waybar kitty wofi swaync swaync-client grim slurp wl-copy nm-applet thunar firefox-esr)
ALL_OK=1
for bin in "${CRIT[@]}"; do
    if has "$bin"; then
        ok "$bin: $(command -v "$bin")"
    else
        err "MISSING: $bin"
        ALL_OK=0
    fi
done

info "Checking Kali/Debian portal & polkit helpers..."
for pair in \
    "/usr/libexec/xdg-desktop-portal:/usr/lib/xdg-desktop-portal" \
    "/usr/libexec/xdg-desktop-portal-hyprland:/usr/lib/xdg-desktop-portal-hyprland" \
    "/usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1:/usr/libexec/polkit-gnome-authentication-agent-1"
do
    p1="${pair%%:*}"; p2="${pair#*:}"
    if [ -x "$p1" ]; then
        ok "$p1"
    elif [ -x "$p2" ]; then
        ok "$p2"
    else
        warn "Helper missing at $p1 (or $p2)"
    fi
done

if python3 -c "import gi; gi.require_version('Gtk', '3.0'); from gi.repository import Gtk, GdkPixbuf" 2>/dev/null; then
    ok "Python GTK3 + GdkPixbuf ready (thumbnail gallery enabled)"
else
    warn "Python GTK3 unavailable; wallpaper gallery will use Wofi thumbnail fallback"
fi

if [ "$MISSING_MANDATORY" -ne 0 ]; then
    err "One or more mandatory packages could not be installed. Resolve the package errors above and rerun this script."
    ALL_OK=0
fi

echo ""
if [ "$ALL_OK" -eq 1 ]; then
    ok "All critical executables present."
else
    warn "Some critical executables are missing. Verify kali-rolling sources and run: sudo apt update && sudo apt full-upgrade"
    warn "Do NOT add Ubuntu PPAs on Kali/Debian."
    exit 1
fi
