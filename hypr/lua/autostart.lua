-- ==========================================================================
-- J-RICE autostart — Hyprland 0.57 Lua format
-- Delegates ordered D-Bus, XDG portal, polkit, theme sync, and daemon startup
-- to scripts/session-init.sh to prevent startup race conditions.
-- ==========================================================================

hl.on("hyprland.start", function()
    hl.exec_cmd('bash -c \'R="${XDG_CONFIG_HOME:-$HOME/.config}/jrice"; [ -d "$R" ] || R="$HOME/jrice"; exec "$R/scripts/session-init.sh"\'')
end)
