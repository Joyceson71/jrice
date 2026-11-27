-- ==========================================================================
-- J-RICE keybindings — Hyprland 0.57 Lua format
-- Avoids calling unverified hl.dsp helpers and eliminates keybind collisions.
-- All paths use os.getenv("HOME") instead of ~ expansion.
-- ==========================================================================

local mod  = "SUPER"
local home = os.getenv("HOME") or "/home/jd"

-- ---------------------------------------------------------------------------
-- Core applications
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + RETURN",        hl.dsp.exec_cmd("kitty"))
hl.bind(mod .. " + D",             hl.dsp.exec_cmd("wofi --show drun --gtk-dark"))
hl.bind(mod .. " + E",             hl.dsp.exec_cmd("thunar"))
hl.bind(mod .. " + B",             hl.dsp.exec_cmd("firefox-esr"))

-- ---------------------------------------------------------------------------
-- Window management
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + Q",             hl.dsp.window.close())
hl.bind(mod .. " + V",             hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F",             hl.dsp.window.fullscreen())
hl.bind(mod .. " + P",             hl.dsp.window.pseudo())
hl.bind(mod .. " + S",             hl.dsp.layout("togglesplit"))

-- ---------------------------------------------------------------------------
-- Focus movement (arrow keys — leaves SUPER+L free for lock!)
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + LEFT",          hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + RIGHT",         hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + UP",            hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + DOWN",          hl.dsp.focus({ direction = "down" }))

-- Move windows
hl.bind(mod .. " + SHIFT + LEFT",  hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + RIGHT", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + UP",    hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + DOWN",  hl.dsp.window.move({ direction = "down" }))

-- ---------------------------------------------------------------------------
-- Workspaces (1-9)
-- ---------------------------------------------------------------------------
for i = 1, 9 do
    hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Scroll through workspaces with mouse wheel
hl.bind(mod .. " + mouse_down",    hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",      hl.dsp.focus({ workspace = "e-1" }))

-- ---------------------------------------------------------------------------
-- Desktop, lock & session controls
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + L",             hl.dsp.exec_cmd("hyprlock"))
hl.bind(mod .. " + SHIFT + R",     hl.dsp.exec_cmd("hyprctl reload"))
hl.bind(mod .. " + SHIFT + Q",     hl.dsp.exec_cmd(home .. "/jrice/scripts/logout-menu.sh"))
hl.bind(mod .. " + M",             hl.dsp.exit())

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
hl.bind(mod .. " + CTRL + T",      hl.dsp.exec_cmd("python3 " .. home .. "/jrice/scripts/theme-gui.py"))

-- ---------------------------------------------------------------------------
-- Notifications (SwayNC)
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + N",             hl.dsp.exec_cmd("swaync-client -t -sw"))

-- ---------------------------------------------------------------------------
-- Screenshots
-- ---------------------------------------------------------------------------
hl.bind("PRINT", hl.dsp.exec_cmd(
    'bash -c \'mkdir -p "$HOME/Pictures/Screenshots" && grim -g "$(slurp)" "$HOME/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png"\''
))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd(
    'bash -c \'mkdir -p "$HOME/Pictures/Screenshots" && grim "$HOME/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png"\''
))
hl.bind("CTRL + PRINT", hl.dsp.exec_cmd(
    'bash -c \'grim - | wl-copy\''
))

-- ---------------------------------------------------------------------------
-- Audio controls (work when locked & repeat when held)
-- ---------------------------------------------------------------------------
hl.bind("XF86AudioRaiseVolume",
    hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"),
    { locked = true, repeating = true })

hl.bind("XF86AudioLowerVolume",
    hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
    { locked = true, repeating = true })

hl.bind("XF86AudioMute",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
    { locked = true })

hl.bind("XF86AudioMicMute",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
    { locked = true })

-- ---------------------------------------------------------------------------
-- Brightness controls (work when locked & repeat when held)
-- ---------------------------------------------------------------------------
hl.bind("XF86MonBrightnessUp",
    hl.dsp.exec_cmd("brightnessctl set 10%+"),
    { locked = true, repeating = true })

hl.bind("XF86MonBrightnessDown",
    hl.dsp.exec_cmd("brightnessctl set 10%-"),
    { locked = true, repeating = true })

-- ---------------------------------------------------------------------------
-- Mouse window drag / resize
-- ---------------------------------------------------------------------------
hl.bind(mod .. " + mouse:272",      hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273",      hl.dsp.window.resize(), { mouse = true })
