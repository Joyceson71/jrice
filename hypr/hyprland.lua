-- ==========================================================================
-- J-RICE main Hyprland config — Hyprland 0.57 Lua format
-- Entry point: sources all sub-modules.
-- ==========================================================================

require("./lua/monitors")
require("./lua/appearance")
require("./lua/keybindings")
require("./lua/autostart")

-- ---------------------------------------------------------------------------
-- Environment variables
-- ---------------------------------------------------------------------------
hl.env("XCURSOR_SIZE",         "24")
hl.env("XCURSOR_THEME",        "Adwaita")
hl.env("HYPRCURSOR_SIZE",      "24")
hl.env("HYPRCURSOR_THEME",     "Adwaita")
hl.env("GDK_BACKEND",          "wayland,x11")
hl.env("QT_QPA_PLATFORM",      "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt5ct")
hl.env("QT_STYLE_OVERRIDE",    "kvantum")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("MOZ_ENABLE_WAYLAND",   "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("XDG_CURRENT_DESKTOP",  "Hyprland")
hl.env("XDG_SESSION_TYPE",     "wayland")
hl.env("XDG_SESSION_DESKTOP",  "Hyprland")

-- ---------------------------------------------------------------------------
-- Core configuration
-- ---------------------------------------------------------------------------
hl.config({
    input = {
        kb_layout    = "us",
        kb_model     = "pc105",
        kb_variant   = "",
        kb_options   = "",
        repeat_rate  = 35,
        repeat_delay = 250,
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad = {
            natural_scroll   = true,
            tap_to_click     = true,
            drag_lock        = false,
            disable_while_typing = true,
        },
    },

    cursor = {
        no_hardware_cursors = 1,
    },

    dwindle = {
        pseudotile      = false,
        preserve_split  = true,
        force_split     = 0,
        smart_split     = false,
        smart_resizing  = true,
    },

    master = {
        new_is_master        = false,
        new_on_top           = false,
        mfact                = 0.55,
        orientation          = "left",
        always_center_master = false,
    },

    gestures = {
        workspace_swipe           = true,
        workspace_swipe_fingers   = 3,
        workspace_swipe_distance  = 300,
        workspace_swipe_invert    = true,
        workspace_swipe_min_speed_to_force = 30,
        workspace_swipe_cancel_ratio = 0.5,
        workspace_swipe_create_new = true,
        workspace_swipe_forever    = false,
    },

    misc = {
        disable_hyprland_logo   = true,
        force_default_wallpaper = 0,
        disable_splash_rendering = true,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms  = true,
        enable_swallow          = true,
        swallow_regex           = "^(kitty|Alacritty|wezterm)$",
    },
})

-- ---------------------------------------------------------------------------
-- Window rules
-- ---------------------------------------------------------------------------
hl.window_rule({
    name        = "float-dialogs",
    match = { class = "^(pavucontrol|nm-connection-editor|blueberry|lxappearance|qt5ct)$" },
    float       = true,
    center      = true,
})

hl.window_rule({
    name        = "float-file-ops",
    match = { title = "^(Save|Open|File Operation|Confirm|Warning|Error).*" },
    float       = true,
    center      = true,
})

hl.window_rule({
    name        = "kitty-rounding",
    match = { class = "^(kitty|Alacritty)$" },
    rounding    = 12,
})

hl.window_rule({
    name        = "wofi-float",
    match = { class = "^wofi$" },
    float       = true,
    center      = true,
    animation   = "popin",
})

hl.window_rule({
    name        = "thunar-size",
    match = { class = "^Thunar$" },
    float       = false,
})

hl.window_rule({
    name        = "pinentry-float",
    match = { class = "^(Pinentry|pinentry).*" },
    float       = true,
    center      = true,
})

-- Picture-in-picture
hl.window_rule({
    name        = "pip-float",
    match = { title = "^(Picture-in-Picture)$" },
    float       = true,
    pin         = true,
    size        = "480 270",
    move        = "88% 88%",
})
