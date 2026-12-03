-- =============================================================================
-- USER INPUT CONFIGURATION BRIDGE
-- Loads calibrated input and touchpad settings from modules/input.lua.
-- =============================================================================

local ok = pcall(require, "hypr.modules.input")
if not ok then
  require("modules.input")
end
