-- =============================================================================
-- LOOK AND FEEL CONFIGURATION (Pure Hyprland Lua)
-- Boxy TUI aesthetic (zero rounding), gaps, borders, Kawase blur, smooth
-- animations, window/dialog rules, and persistent workspaces.
-- =============================================================================

-- =============================================================================
-- §1  GENERAL, LAYOUT, CURSOR & BINDS
-- =============================================================================
hl.config({
	general = {
		gaps_in = 3,
		gaps_out = 6,
		border_size = 2,
		layout = "dwindle",
		resize_on_border = true,
		extend_border_grab_area = 8,
		hover_icon_on_border = true,
		allow_tearing = false,

		-- Default fallback border colors (overridden live by Noctalia's noctalia.lua)
		col = {
			active_border = { colors = { "rgba(7aa2f7ee)", "rgba(bb9af7ee)" }, angle = 45 },
			inactive_border = "rgba(3b4261aa)",
		},
	},

	dwindle = {
		preserve_split = true,
		force_split = 2, -- New windows always split right/bottom
	},

	scrolling = {
		column_width = 0.49,
	},

	layout = {
		single_window_aspect_ratio = { 0, 0 },
	},

	cursor = {
		hide_on_key_press = true,
		warp_on_change_workspace = 1,
	},

	binds = {
		hide_special_on_workspace_change = true,
	},

	render = {
		cm_auto_hdr = 0,
	},
})

-- =============================================================================
-- §2  DECORATION (TUI Box Style: Zero Rounding, Clean Blur)
-- =============================================================================
hl.config({
	decoration = {
		rounding = 0,

		shadow = {
			enabled = false,
		},

		blur = {
			enabled = true,
			size = 6,
			passes = 2,
			new_optimizations = true,
			xray = false,
		},
	},
})

-- =============================================================================
-- §3  SUBTLE, SMOOTH ANIMATIONS
-- =============================================================================
hl.curve("easeOutCubic", { type = "bezier", points = { { 0.33, 1 }, { 0.68, 1 } } })
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })

hl.animation({ leaf = "global", enabled = false })

hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.2, bezier = "easeOutCubic", style = "popin 94%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.8, bezier = "easeOutQuint", style = "popin 94%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.2, bezier = "easeOutCubic" })

hl.animation({ leaf = "fade", enabled = true, speed = 1.8, bezier = "easeOutCubic" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.8, bezier = "easeOutCubic" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "easeOutQuint" })
hl.animation({ leaf = "border", enabled = true, speed = 2.0, bezier = "easeOutCubic" })

hl.animation({ leaf = "workspaces", enabled = true, speed = 2.4, bezier = "easeOutCubic" })

hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 2.0, bezier = "easeOutCubic", style = "slide top" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 1.8, bezier = "easeOutQuint", style = "slide top" })

hl.animation({ leaf = "layersIn", enabled = true, speed = 2.0, bezier = "easeOutCubic", style = "slide top" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.6, bezier = "easeOutQuint", style = "slide top" })

-- =============================================================================
-- §4  WINDOW RULES & FLOATING DIALOGS
-- =============================================================================
-- Suppress unwanted maximize events and fix ghost XWayland popups
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},
	no_focus = true,
})

-- Dialogs, file choosers & system prompts
hl.window_rule({
	match = {
		title = "^(Open.*Files?|Open [F|f]older.*|Save.*Files?|Save.*As|Select.*|Choose.*|Confirm.*|File Operation Progress|Extracting.*|Compressing.*|Properties|Preferences)$",
	},
	float = true,
	center = true,
})

hl.window_rule({ match = { class = "^(xdg-desktop-portal-gtk)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^(termfilechooser)$" }, float = true, size = { "70%", "70%" }, center = true })
hl.window_rule({
	match = { class = "^(polkit-gnome-authentication-agent-1|hyprpolkitagent|gnome-keyring-prompt|gcr-prompter)$" },
	float = true,
	center = true,
	pin = true,
})

-- Calculators & utility popups
hl.window_rule({ match = { class = "^(gnome-calculator|galculator|kcalc|org\\.gnome\\.Calculator)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^(blueman-manager|pavucontrol|nm-connection-editor)$" }, float = true, center = true })

-- Media & image viewers
hl.window_rule({ match = { class = "^(imv|mpv|viewnior|feh|eog|loupe)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^(firefox)$", title = "^(Picture-in-Picture)$" }, float = true, pin = true })

-- Steam notification toasts
hl.window_rule({ match = { class = "^(steam)$", title = "^(notificationtoasts)" }, pin = true })

-- Opacity overrides: keep browsers, Ghostty, VMs, and Kitty running Neovim crisp
hl.window_rule({
	match = { class = "^(brave|brave-origin|com\\.mitchellh\\.ghostty|org\\.gnome\\.Boxes)$" },
	opacity = "1.0 1.0",
})
hl.window_rule({ match = { class = "^(kitty)$", title = "^(.*nvim.*)$" }, opaque = true })

-- =============================================================================
-- §5  WORKSPACE RULES
-- =============================================================================
for i = 1, 5 do
	hl.workspace_rule({
		workspace = tostring(i),
		persistent = true,
	})
end
