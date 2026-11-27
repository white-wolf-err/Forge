-- =============================================================================
-- USER AUTOSTART PROCESSES (Omarchy Quattro Custom)
-- Only user-specific background tasks belong here.
-- Core system services (bar, menus, clipboard, polkit, pipewire, monitor watch)
-- are automatically handled by Omarchy's system autostart and systemd.
-- =============================================================================

hl.on("hyprland.start", function()
	-- ── 1. XWayland Permissions ────────────────────────────────────────────────
	-- Grants local user & root access to XWayland (needed for root GUI apps like GParted)
	hl.exec_cmd("xhost +si:localuser:$(whoami)")
	hl.exec_cmd("xhost +SI:localuser:root")

	-- ── 2. Yazi Floating Scratchpad Preload ────────────────────────────────────
	-- Preloads Yazi silently in the background into 'special:yazi'.
	-- This ensures SUPER + grave opens your file manager scratchpad instantaneously.
	hl.exec_cmd("[workspace special:yazi silent] kitty --class yazi-float -e yazi")

	-- ── 3. Removable Drives Notification Daemon ────────────────────────────────
	-- Listens for USB drive insertions/removals and displays desktop notifications.
	hl.exec_cmd("python3 " .. (os.getenv("HOME") or "") .. "/.config/hypr/scripts/automount.py")

	-- ── 4. Optional: Night Light (Hyprsunset) ──────────────────────────────────
	-- Uncomment if you want automatic night light / blue light filter running at startup:
	-- o.launch_on_start("hyprsunset")
end)
