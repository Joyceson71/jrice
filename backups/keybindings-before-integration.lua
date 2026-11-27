-- ==========================================
-- J-RICE KEYBINDINGS
-- ==========================================

local mod = "SUPER"

-- Applications
hl.bind(mod .. " + RETURN",
    hl.dsp.exec_cmd("kitty"))

hl.bind(mod .. " + D",
    hl.dsp.exec_cmd("wofi --show drun"))

hl.bind(mod .. " + E",
    hl.dsp.exec_cmd("thunar"))

hl.bind(mod .. " + B",
    hl.dsp.exec_cmd("firefox-esr"))

-- Window management
hl.bind(mod .. " + Q",
    hl.dsp.window.close())

hl.bind(mod .. " + V",
    hl.dsp.window.float({ action = "toggle" }))

hl.bind(mod .. " + F",
    hl.dsp.window.fullscreen())

hl.bind(mod .. " + M",
    hl.dsp.exit())

-- Focus movement
hl.bind(mod .. " + LEFT",
    hl.dsp.focus({ direction = "left" }))

hl.bind(mod .. " + RIGHT",
    hl.dsp.focus({ direction = "right" }))

hl.bind(mod .. " + UP",
    hl.dsp.focus({ direction = "up" }))

hl.bind(mod .. " + DOWN",
    hl.dsp.focus({ direction = "down" }))

-- Workspaces
for i = 1, 9 do
    hl.bind(mod .. " + " .. i,
        hl.dsp.focus({ workspace = i }))

    hl.bind(mod .. " + SHIFT + " .. i,
        hl.dsp.window.move({ workspace = i }))
end

-- Reload
hl.bind(mod .. " + SHIFT + R",
    hl.dsp.exec_cmd("hyprctl reload"))

-- Screenshots
hl.bind("PRINT",
    hl.dsp.exec_cmd(
        "grim -g \"$(slurp)\" ~/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png"
    ))

-- Audio
hl.bind("XF86AudioRaiseVolume",
    hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"),
    { locked = true, repeating = true })

hl.bind("XF86AudioLowerVolume",
    hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
    { locked = true, repeating = true })

hl.bind("XF86AudioMute",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
    { locked = true, repeating = true })

-- Mouse movement
hl.bind(mod .. " + mouse:272",
    hl.dsp.window.drag(), { mouse = true })

hl.bind(mod .. " + mouse:273",
    hl.dsp.window.resize(), { mouse = true })
