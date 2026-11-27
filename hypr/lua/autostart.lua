-- ==========================================================================
-- J-RICE autostart — Hyprland 0.57 Lua format
-- ==========================================================================

local home = os.getenv("HOME") or "/home/jd"

hl.on("hyprland.start", function()
    -- XDG portals (must be first; some apps need this before they launch)
    hl.exec_cmd("bash -c 'sleep 0.5; dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland'")

    -- Desktop portal for screen sharing etc.
    hl.exec_cmd("bash -c 'sleep 1; /usr/lib/xdg-desktop-portal-hyprland &'")
    hl.exec_cmd("bash -c 'sleep 1.2; /usr/lib/xdg-desktop-portal --replace &'")

    -- Polkit agent (needed for sudo GUI prompts)
    hl.exec_cmd("bash -c 'sleep 0.5; /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &'")

    -- Waybar
    hl.exec_cmd("waybar")

    -- Wallpaper daemon
    hl.exec_cmd("hyprpaper")

    -- Notifications
    hl.exec_cmd("swaync")

    -- NetworkManager tray icon
    hl.exec_cmd("nm-applet --indicator")

    -- Idle management
    hl.exec_cmd("hypridle")

    -- GTK theme application
    hl.exec_cmd("bash -c 'sleep 1; gsettings set org.gnome.desktop.interface gtk-theme \"Adwaita-dark\" 2>/dev/null || true'")
    hl.exec_cmd("bash -c 'sleep 1; gsettings set org.gnome.desktop.interface icon-theme \"Papirus-Dark\" 2>/dev/null || true'")
    hl.exec_cmd("bash -c 'sleep 1; gsettings set org.gnome.desktop.interface cursor-theme \"Adwaita\" 2>/dev/null || true'")
    hl.exec_cmd("bash -c 'sleep 1; gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true'")

    -- Apply current theme (restores wallpaper, waybar vars, etc.)
    hl.exec_cmd("bash -c 'sleep 2; python3 " .. home .. "/jrice/scripts/theme.py reload'")
end)
