-- =============================================================================
-- USER MONITOR CONFIGURATION BRIDGE
-- Loads display configurations from modules/monitor.lua.
-- =============================================================================

local ok = pcall(require, "hypr.modules.monitor")
if not ok then
  require("modules.monitor")
end
