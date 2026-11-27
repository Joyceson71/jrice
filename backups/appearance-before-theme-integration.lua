-- ==========================================
-- J-RICE APPEARANCE
-- Tokyo Night / Cyberpunk Kali
-- ==========================================

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 12,
        border_size = 2,
        resize_on_border = true,
        layout = "dwindle",

        col = {
            active_border = {
                colors = {
                    "rgba(7aa2f7ff)",
                    "rgba(bb9af7ff)"
                },
                angle = 45,
            },
            inactive_border = "rgba(414868aa)",
        },
    },

    decoration = {
        rounding = 12,
        active_opacity = 1.0,
        inactive_opacity = 0.94,

        blur = {
            enabled = true,
            size = 6,
            passes = 2,
        },

        shadow = {
            enabled = true,
            range = 8,
            render_power = 3,
            color = 0x66000000,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Animation curves
hl.curve("easeOutQuint", {
    type = "bezier",
    points = {
        {0.23, 1},
        {0.32, 1}
    }
})

hl.curve("easeInOutCubic", {
    type = "bezier",
    points = {
        {0.65, 0.05},
        {0.36, 1}
    }
})

-- Animation settings
hl.animation({
    leaf = "global",
    enabled = true,
    speed = 10,
    bezier = "default",
})

hl.animation({
    leaf = "windows",
    enabled = true,
    speed = 5,
    bezier = "easeOutQuint",
})

hl.animation({
    leaf = "windowsIn",
    enabled = true,
    speed = 4,
    bezier = "easeOutQuint",
    style = "popin 85%",
})

hl.animation({
    leaf = "windowsOut",
    enabled = true,
    speed = 4,
    bezier = "easeInOutCubic",
})

hl.animation({
    leaf = "fade",
    enabled = true,
    speed = 5,
    bezier = "easeOutQuint",
})

hl.animation({
    leaf = "border",
    enabled = true,
    speed = 5,
    bezier = "easeOutQuint",
})

hl.animation({
    leaf = "workspaces",
    enabled = true,
    speed = 5,
    bezier = "easeInOutCubic",
    style = "fade",
})
