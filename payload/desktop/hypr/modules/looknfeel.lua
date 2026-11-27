-- =============================================================================
-- LOOK AND FEEL CONFIGURATION (Omarchy Quattro Custom)
-- Sharp TUI boxy aesthetic (zero rounding), default Omarchy gaps, border resize,
-- glassmorphic blur, subtle smooth animations, and comprehensive dialog window rules.
-- =============================================================================

-- =============================================================================
-- §1  GENERAL & LAYOUT
-- =============================================================================
hl.config({
	general = {
		gaps_in = 3, -- Default Omarchy spacing between windows
		gaps_out = 6, -- Default Omarchy screen-edge margin
		border_size = 2, -- Crisp 2px borders
		layout = "dwindle", -- Default tiling layout
		resize_on_border = true, -- Click and drag window borders to resize with mouse
		allow_tearing = false, -- Prevent screen tearing
	},

	dwindle = {
		preserve_split = true, -- Keeps your split ratio when moving/closing windows
		force_split = 2, -- New windows always split right/bottom (Omarchy default)
	},

	-- Keep scrolling column_width for when Super+L toggles a workspace to scrolling layout
	scrolling = {
		column_width = 0.49, -- Omarchy default
	},

	misc = {
		on_focus_under_fullscreen = 2, -- Unfullscreen/unmaximize when a new window opens
	},

	-- Disable single-window centering — let dwindle fill the whole workspace
	layout = {
		single_window_aspect_ratio = { 0, 0 },
	},
})

-- =============================================================================
-- §2  DECORATION (TUI Box Style: Zero Rounding, Clean Blur)
-- =============================================================================
hl.config({
	decoration = {
		rounding = 0, -- No rounded corners: sharp, boxy TUI aesthetic

		shadow = {
			enabled = false, -- Clean flat edges without blurry shadow halos
		},

		blur = {
			enabled = true, -- Dual-pass Kawase blur for transparent terminals & panels
			size = 6,
			passes = 2,
			new_optimizations = true,
			xray = false, -- Don't bleed blur through stacked windows
		},
	},
})

-- =============================================================================
-- §3  SUBTLE, SMOOTH ANIMATIONS
-- =============================================================================
-- Gentle, organic easing curve (responsive and smooth without aggressive jarring pops)
hl.curve("easeOutCubic", { type = "bezier", points = { { 0.33, 1 }, { 0.68, 1 } } })
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })

-- Kill the sluggish global default and specify subtle per-element animations
hl.animation({ leaf = "global", enabled = false })

-- Window spawn and close: subtle 94% popin, ~220ms
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.2, bezier = "easeOutCubic", style = "popin 94%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.8, bezier = "easeOutQuint", style = "popin 94%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.2, bezier = "easeOutCubic" })

-- Smooth alpha fades
hl.animation({ leaf = "fade", enabled = true, speed = 1.8, bezier = "easeOutCubic" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.8, bezier = "easeOutCubic" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "easeOutQuint" })
hl.animation({ leaf = "border", enabled = true, speed = 2.0, bezier = "easeOutCubic" })

-- Workspaces: smooth directional slide
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.4, bezier = "easeOutCubic" })

-- Special scratchpad slide
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 2.0, bezier = "easeOutCubic", style = "slide top" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 1.8, bezier = "easeOutQuint", style = "slide top" })

-- Layers (Omarchy bar, menus, notifications)
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.0, bezier = "easeOutCubic", style = "slide top" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.6, bezier = "easeOutQuint", style = "slide top" })

-- =============================================================================
-- §4  WINDOW RULES & FLOATING DIALOGS
-- =============================================================================

-- ── Dialogs, File Choosers & System Prompts (Always Float & Centered) ───────
o.window({
	title = "^(Open.*Files?|Open [F|f]older.*|Save.*Files?|Save.*As|Select.*|Choose.*|Confirm.*|File Operation Progress|Extracting.*|Compressing.*|Properties|Preferences)$",
}, { float = true, center = true })

-- Portal file choosers & authentication prompts
o.window("xdg-desktop-portal-gtk", { float = true, center = true })
o.window("^(termfilechooser)$", { float = true, size = { "70%", "70%" }, center = true })
o.window(
	"^(polkit-gnome-authentication-agent-1|hyprpolkitagent|gnome-keyring-prompt|gcr-prompter)$",
	{ float = true, center = true, pin = true }
)

-- ── Calculators & Utility Popups ─────────────────────────────────────────────
o.window("^(gnome-calculator|galculator|kcalc|org.gnome.Calculator)$", { float = true, center = true })
o.window("^(blueman-manager|pavucontrol|nm-connection-editor)$", { float = true, center = true })
o.window("^(kitty-scratchpad)$", { float = true, size = { "50%", "90%" }, center = true })

-- ── Media & Image Viewers ────────────────────────────────────────────────────
o.window("^(imv|mpv|viewnior|feh|eog|loupe)$", { float = true, center = true })
o.window({ class = "^(firefox)$", title = "^(Picture-in-Picture)$" }, { float = true, pin = true })

-- Steam notification toasts
o.window({ class = "^(steam)$", title = "^(notificationtoasts)" }, { pin = true })

-- ── Yazi Floating Scratchpad ─────────────────────────────────────────────────
o.window("^(yazi-float)$", {
	float = true,
	size = { 1071, 705 },
	center = true,
	workspace = "special:yazi",
})

-- ── Opacity Overrides ────────────────────────────────────────────────────────
-- Force crisp 100% opacity on browsers and VMs
o.window("^(brave|brave-origin|com.mitchellh.ghostty|org.gnome.Boxes)$", { opacity = "1.0 1.0" })

-- Disable blur/transparency for Kitty when running Neovim
o.window({ class = "^(kitty)$", title = "^(.*nvim.*)$" }, { opaque = true })

hl.layer_rule({
	match = { namespace = "omarchy-spotlight" },
	blur = true,
	ignore_alpha = 0.4,
})

-- =============================================================================
-- §5  WORKSPACE RULES
-- =============================================================================
-- Workspaces 1–5: persistent (remain alive in the bar when empty)
for i = 1, 5 do
	hl.workspace_rule({
		workspace = tostring(i),
		persistent = true,
	})
end
