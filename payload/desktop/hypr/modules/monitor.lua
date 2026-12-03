-- =============================================================================
-- MONITOR CONFIGURATION (Pure Hyprland Lua)
-- List monitors and modes with: hyprctl monitors all
-- =============================================================================

local gdk_scale = 1
local monitor_scale = 1.25

hl.env("GDK_SCALE", tostring(gdk_scale))
hl.monitor({ output = "", mode = "1920x1080@60", position = "auto", scale = monitor_scale })

-- Example: dedicated monitor
-- hl.monitor({ output = "DP-2", mode = "2560x1440@144", position = "0x0", scale = 1 })

-- Example: portrait / rotated monitor (transform: 1 = 90°, 3 = 270°)
-- hl.monitor({ output = "DP-2", mode = "preferred", position = "auto", scale = 1, transform = 1 })
