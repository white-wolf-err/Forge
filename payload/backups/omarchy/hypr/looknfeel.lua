-- =============================================================================
-- USER LOOK AND FEEL CONFIGURATION BRIDGE
-- Loads consolidated visual settings (TUI boxy aesthetic, gaps, borders, blur,
-- subtle animations, dialog rules) and misc options from modules/.
-- =============================================================================

local ok = pcall(require, "hypr.modules.looknfeel")
if not ok then
  require("modules.looknfeel")
end

local ok_misc = pcall(require, "hypr.modules.misc")
if not ok_misc then
  pcall(require, "modules.misc")
end

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.
