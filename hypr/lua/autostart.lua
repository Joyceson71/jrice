-- ==========================================================================
-- J-RICE autostart — Hyprland 0.57 Lua format
-- Uses Kali/Debian D-Bus & /usr/libexec portal paths via scripts/session-init.sh
-- ==========================================================================

local home = os.getenv("HOME") or "/home/jd"

hl.on("hyprland.start", function()
    -- 1. Export Wayland env to D-Bus/systemd & start Kali portals + polkit cleanly
    hl.exec_cmd(home .. "/jrice/scripts/session-init.sh")

    -- 2. Sync GTK defaults cleanly without touching XFCE configs
    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita' 2>/dev/null || true")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true")

    -- 3. Generate current theme fragments before starting daemons, then start UI
    hl.exec_cmd("bash -c 'python3 " .. home .. "/jrice/scripts/theme.py reload --no-reload; waybar & hyprpaper & swaync & nm-applet --indicator & hypridle &'")
end)
