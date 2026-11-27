-- ==========================================================================
-- J-RICE main Hyprland config — Hyprland 0.57 Lua format
-- Entry point: loads modular Lua sub-configs.
-- ==========================================================================

require("lua.monitors")
require("lua.appearance")
require("lua.keybindings")
require("lua.autostart")

-- ---------------------------------------------------------------------------
-- Environment variables
-- ---------------------------------------------------------------------------
hl.env("XCURSOR_SIZE",                      "24")
hl.env("XCURSOR_THEME",                     "Adwaita")
hl.env("HYPRCURSOR_SIZE",                   "24")
hl.env("HYPRCURSOR_THEME",                  "Adwaita")
hl.env("GDK_BACKEND",                       "wayland,x11")
hl.env("QT_QPA_PLATFORM",                   "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("MOZ_ENABLE_WAYLAND",                "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT",      "wayland")
hl.env("XDG_CURRENT_DESKTOP",               "Hyprland")
hl.env("XDG_SESSION_TYPE",                  "wayland")
hl.env("XDG_SESSION_DESKTOP",               "Hyprland")

-- ---------------------------------------------------------------------------
-- Core configuration (verified against Hyprland v0.57.0 config-options)
-- ---------------------------------------------------------------------------
hl.config({
    input = {
        kb_layout    = "us",
        kb_model     = "",
        kb_variant   = "",
        kb_options   = "",
        repeat_rate  = 35,
        repeat_delay = 250,
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            drag_lock            = 0,
            disable_while_typing = true,
        },
    },

    cursor = {
        no_hardware_cursors = 1,
    },

    dwindle = {
        force_split    = 0,
        preserve_split = true,
        smart_split    = false,
        smart_resizing = true,
    },

    master = {
        new_status           = "slave",
        new_on_top           = false,
        mfact                = 0.55,
        orientation          = "left",
        always_keep_position = false,
    },

    misc = {
        disable_hyprland_logo    = true,
        force_default_wallpaper  = 0,
        disable_splash_rendering = true,
        mouse_move_enables_dpms  = true,
        key_press_enables_dpms   = true,
        enable_swallow           = true,
        swallow_regex            = "^(kitty|Alacritty|wezterm)$",
    },
})

-- ---------------------------------------------------------------------------
-- Touchpad gestures (Hyprland 0.55+ Lua API)
-- ---------------------------------------------------------------------------
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

-- ---------------------------------------------------------------------------
-- Window rules (Hyprland 0.57 Lua API)
-- ---------------------------------------------------------------------------
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name   = "float-dialogs",
    match  = { class = "^(pavucontrol|nm-connection-editor|blueberry|lxappearance|qt5ct|qt6ct|zenity)$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name   = "float-wallpaper-gallery",
    match  = { class = "^(jrice-wallpaper-gallery|wallpaper-gallery\\.py)$" },
    float  = true,
    center = true,
    size   = { 940, 560 },
})

hl.window_rule({
    name   = "float-file-ops",
    match  = { title = "^(Save|Open|File Operation|Confirm|Warning|Error).*" },
    float  = true,
    center = true,
})

hl.window_rule({
    name     = "kitty-rounding",
    match    = { class = "^(kitty|Alacritty)$" },
    rounding = 12,
})

hl.window_rule({
    name   = "wofi-float",
    match  = { class = "^wofi$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name  = "thunar-tiled",
    match = { class = "^[Tt]hunar$" },
    float = false,
})

hl.window_rule({
    name         = "pinentry-float",
    match        = { class = "^(Pinentry|pinentry).*" },
    float        = true,
    center       = true,
    stay_focused = true,
})

hl.window_rule({
    name  = "pip-float",
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin   = true,
    size  = { 480, 270 },
    move  = { "monitor_w - window_w - 20", "monitor_h - window_h - 20" },
})
