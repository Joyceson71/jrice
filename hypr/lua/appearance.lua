-- ==========================================================================
-- J-RICE appearance — Hyprland 0.57 Lua format
-- Animation curves and window animation definitions.
-- Theme colours / gaps / borders live in lua/theme.lua (auto-generated).
-- ==========================================================================

require("./lua/theme")

-- ---------------------------------------------------------------------------
-- Bezier curves
-- ---------------------------------------------------------------------------
hl.curve("easeOutQuint", {
    type   = "bezier",
    points = { {0.23, 1}, {0.32, 1} },
})

hl.curve("easeInOutCubic", {
    type   = "bezier",
    points = { {0.65, 0.05}, {0.36, 1} },
})

hl.curve("easeOutExpo", {
    type   = "bezier",
    points = { {0.16, 1}, {0.3, 1} },
})

hl.curve("easeOutBack", {
    type   = "bezier",
    points = { {0.34, 1.56}, {0.64, 1} },
})

-- ---------------------------------------------------------------------------
-- Global animation toggle
-- ---------------------------------------------------------------------------
hl.animation({
    leaf    = "global",
    enabled = true,
    speed   = 10,
    bezier  = "default",
})

-- ---------------------------------------------------------------------------
-- Window animations
-- ---------------------------------------------------------------------------
hl.animation({
    leaf    = "windows",
    enabled = true,
    speed   = 5,
    bezier  = "easeOutQuint",
})

hl.animation({
    leaf    = "windowsIn",
    enabled = true,
    speed   = 4,
    bezier  = "easeOutBack",
    style   = "popin 80%",
})

hl.animation({
    leaf    = "windowsOut",
    enabled = true,
    speed   = 4,
    bezier  = "easeInOutCubic",
    style   = "popin 80%",
})

hl.animation({
    leaf    = "windowsMove",
    enabled = true,
    speed   = 5,
    bezier  = "easeOutQuint",
})

-- ---------------------------------------------------------------------------
-- Fade animations
-- ---------------------------------------------------------------------------
hl.animation({
    leaf    = "fade",
    enabled = true,
    speed   = 5,
    bezier  = "easeOutQuint",
})

hl.animation({
    leaf    = "fadeIn",
    enabled = true,
    speed   = 5,
    bezier  = "easeOutQuint",
})

hl.animation({
    leaf    = "fadeOut",
    enabled = true,
    speed   = 4,
    bezier  = "easeInOutCubic",
})

-- ---------------------------------------------------------------------------
-- Border colour animation
-- ---------------------------------------------------------------------------
hl.animation({
    leaf    = "border",
    enabled = true,
    speed   = 5,
    bezier  = "easeOutQuint",
})

hl.animation({
    leaf    = "borderangle",
    enabled = true,
    speed   = 8,
    bezier  = "easeOutExpo",
    style   = "loop",
})

-- ---------------------------------------------------------------------------
-- Workspace animations
-- ---------------------------------------------------------------------------
hl.animation({
    leaf    = "workspaces",
    enabled = true,
    speed   = 5,
    bezier  = "easeInOutCubic",
    style   = "fade",
})

hl.animation({
    leaf    = "specialWorkspace",
    enabled = true,
    speed   = 4,
    bezier  = "easeOutQuint",
    style   = "slidevert",
})
