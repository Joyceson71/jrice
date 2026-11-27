-- ==========================================================================
-- J-RICE monitor configuration — Hyprland 0.57 Lua format
-- Auto-detect all monitors. Edit for specific resolutions if needed.
-- ==========================================================================

-- Auto-detect: preferred mode, auto position, auto scale
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-- ---------------------------------------------------------------------------
-- Example override for a specific monitor (uncomment and edit as needed):
--
-- hl.monitor({
--     output   = "eDP-1",
--     mode     = "1920x1080@60",
--     position = "0x0",
--     scale    = "1",
-- })
--
-- hl.monitor({
--     output   = "HDMI-A-1",
--     mode     = "2560x1440@144",
--     position = "1920x0",
--     scale    = "1",
-- })
-- ---------------------------------------------------------------------------
