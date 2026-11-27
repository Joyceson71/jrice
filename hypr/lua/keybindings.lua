-- ==========================================================================
-- J-RICE keybindings — Hyprland 0.57 Lua format
-- All paths use os.getenv("HOME") to avoid ~ expansion issues in exec_cmd.
-- ==========================================================================

local mod  = "SUPER"
local home = os.getenv("HOME") or "/home/jd"

-- ---------------------------------------------------------------------------
-- Applications
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + RETURN",        hl.dsp.exec_cmd("kitty"))
hl.bind(mod .. " + D",             hl.dsp.exec_cmd("wofi --show drun --gtk-dark"))
hl.bind(mod .. " + E",             hl.dsp.exec_cmd("thunar"))
hl.bind(mod .. " + B",             hl.dsp.exec_cmd("firefox-esr"))

-- ---------------------------------------------------------------------------
-- Window management
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + Q",             hl.dsp.window.close())
hl.bind(mod .. " + V",             hl.dsp.window.float({action="toggle"}))
hl.bind(mod .. " + F",             hl.dsp.window.fullscreen())
hl.bind(mod .. " + P",             hl.dsp.window.pseudo())       -- pseudotile
hl.bind(mod .. " + J",             hl.dsp.window.toggle_split())

-- ---------------------------------------------------------------------------
-- Focus movement
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + LEFT",          hl.dsp.focus({direction="left"}))
hl.bind(mod .. " + RIGHT",         hl.dsp.focus({direction="right"}))
hl.bind(mod .. " + UP",            hl.dsp.focus({direction="up"}))
hl.bind(mod .. " + DOWN",          hl.dsp.focus({direction="down"}))
hl.bind(mod .. " + H",             hl.dsp.focus({direction="left"}))
hl.bind(mod .. " + L",             hl.dsp.focus({direction="right"}))  -- NOTE: also used for lock below via SHIFT
hl.bind(mod .. " + K",             hl.dsp.focus({direction="up"}))
hl.bind(mod .. " + J",             hl.dsp.focus({direction="down"}))

-- Move windows
hl.bind(mod .. " + SHIFT + LEFT",  hl.dsp.window.move({direction="left"}))
hl.bind(mod .. " + SHIFT + RIGHT", hl.dsp.window.move({direction="right"}))
hl.bind(mod .. " + SHIFT + UP",    hl.dsp.window.move({direction="up"}))
hl.bind(mod .. " + SHIFT + DOWN",  hl.dsp.window.move({direction="down"}))

-- ---------------------------------------------------------------------------
-- Workspaces (1–9)
-- ---------------------------------------------------------------------------
for i = 1, 9 do
    hl.bind(mod .. " + " .. i,              hl.dsp.focus({workspace=i}))
    hl.bind(mod .. " + SHIFT + " .. i,      hl.dsp.window.move({workspace=i}))
end

-- Scroll through workspaces with mouse wheel on bar or desktop
hl.bind(mod .. " + mouse_down",    hl.dsp.focus({workspace="e-1"}))
hl.bind(mod .. " + mouse_up",      hl.dsp.focus({workspace="e+1"}))

-- ---------------------------------------------------------------------------
-- Desktop / session controls
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + SHIFT + R",     hl.dsp.exec_cmd("hyprctl reload"))
hl.bind(mod .. " + SHIFT + L",     hl.dsp.exec_cmd("hyprlock"))   -- Lock
hl.bind(mod .. " + SHIFT + Q",     hl.dsp.exec_cmd(home .. "/jrice/scripts/logout-menu.sh"))
hl.bind(mod .. " + SHIFT + E",     hl.dsp.exit())                 -- Exit Hyprland

-- ---------------------------------------------------------------------------
-- Wallpaper controls
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + SHIFT + W",     hl.dsp.exec_cmd("python3 " .. home .. "/jrice/scripts/wallpaper.py next"))
hl.bind(mod .. " + SHIFT + P",     hl.dsp.exec_cmd("python3 " .. home .. "/jrice/scripts/wallpaper.py prev"))
hl.bind(mod .. " + SHIFT + N",     hl.dsp.exec_cmd("python3 " .. home .. "/jrice/scripts/wallpaper.py random"))
hl.bind(mod .. " + SHIFT + G",     hl.dsp.exec_cmd("python3 " .. home .. "/jrice/scripts/wallpaper.py gallery"))

-- ---------------------------------------------------------------------------
-- Theme controls
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + SHIFT + T",     hl.dsp.exec_cmd(home .. "/jrice/scripts/cycle-theme.sh"))

-- ---------------------------------------------------------------------------
-- Screenshots
-- ---------------------------------------------------------------------------
-- Region select → save to ~/Pictures/Screenshots/
hl.bind("PRINT",                    hl.dsp.exec_cmd(
    'bash -c \'mkdir -p ~/Pictures/Screenshots && grim -g "$(slurp)" ~/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png\''
))
-- Full screen → save
hl.bind("SHIFT + PRINT",            hl.dsp.exec_cmd(
    'bash -c \'mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png\''
))
-- Full screen → clipboard
hl.bind("CTRL + PRINT",             hl.dsp.exec_cmd(
    'bash -c \'grim - | wl-copy\''
))

-- ---------------------------------------------------------------------------
-- Audio controls
-- ---------------------------------------------------------------------------
hl.bind("XF86AudioRaiseVolume",     hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"))
hl.bind("XF86AudioLowerVolume",     hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
hl.bind("XF86AudioMute",            hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
hl.bind("XF86AudioMicMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))

-- ---------------------------------------------------------------------------
-- Brightness controls
-- ---------------------------------------------------------------------------
hl.bind("XF86MonBrightnessUp",      hl.dsp.exec_cmd("brightnessctl set 10%+"))
hl.bind("XF86MonBrightnessDown",    hl.dsp.exec_cmd("brightnessctl set 10%-"))

-- ---------------------------------------------------------------------------
-- Mouse window controls (drag/resize with Super held)
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + mouse:272",      hl.dsp.window.drag(),   {mouse=true})
hl.bind(mod .. " + mouse:273",      hl.dsp.window.resize(), {mouse=true})
