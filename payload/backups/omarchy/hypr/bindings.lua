-- =============================================================================
-- USER KEYBINDINGS BRIDGE
-- Loads modular keybindings from modules/binds.lua and modules/omarchy-binds.lua.
-- =============================================================================

local ok = pcall(require, "hypr.modules.binds")
if not ok then
	require("modules.binds")
end

-- -- >>> spotlight setup tour (managed; rerun via "Run Setup Tour") >>>
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Spotlight", "omarchy-shell shell toggle io.github.maajix.spotlight '{}'")
-- -- <<< spotlight setup tour <<<
-- strata-installer: file-manager start
hl.unbind("SUPER + SHIFT + F")
hl.unbind("SUPER + ALT + SHIFT + F")
o.bind("SUPER + SHIFT + F", "File manager", { launch = "/usr/bin/strata" })
o.bind("SUPER + ALT + SHIFT + F", "File manager (cwd)",
  "uwsm-app -- /usr/bin/strata \"$(omarchy-cmd-terminal-cwd)\"")
-- strata-installer: file-manager end
