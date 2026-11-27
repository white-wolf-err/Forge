-- =============================================================================
-- USER AUTOSTART CONFIGURATION BRIDGE
-- Loads personal background processes from modules/autostart.lua.
-- =============================================================================

local ok = pcall(require, "hypr.modules.autostart")
if not ok then
  require("modules.autostart")
end
