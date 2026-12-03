-- =============================================================================
-- USER AUTOSTART PROCESSES (Pure Hyprland Lua + Noctalia)
-- =============================================================================

hl.on("hyprland.start", function()
	-- 1. Propagate Wayland environment to systemd and D-Bus activation
	hl.exec_cmd("dbus-update-activation-environment --systemd --all")

	-- 2. XWayland permissions (needed for root GUI apps like GParted)
	hl.exec_cmd("xhost +si:localuser:$(whoami)")
	hl.exec_cmd("xhost +SI:localuser:root")

	-- 3. Start Noctalia desktop shell if not already running via systemd
	hl.exec_cmd("pgrep -x noctalia >/dev/null || uwsm-app -- noctalia")

	-- 4. Start polkit authentication agent if not already running
	hl.exec_cmd("pgrep -x hyprpolkitagent >/dev/null || uwsm-app -- /usr/lib/hyprpolkitagent/hyprpolkitagent")
end)
