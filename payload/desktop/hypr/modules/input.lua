-- =============================================================================
-- INPUT CONFIGURATION (Pure Hyprland Lua)
-- Keyboard defaults, keyd isolation, ELAN touchpad tuning, gestures, scroll.
-- =============================================================================

-- ── 1. KEYBOARD & GLOBAL TOUCHPAD DEFAULTS ──────────────────────────────────
hl.config({
	input = {
		kb_layout = "us",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",
		follow_mouse = 1,
		sensitivity = 0,
		repeat_rate = 40,
		repeat_delay = 250,
		numlock_by_default = true,

		touchpad = {
			natural_scroll = true,       -- Natural inverse scrolling
			disable_while_typing = true, -- Reject accidental palm touches
			clickfinger_behavior = true, -- 2-finger click = right click
			tap_to_click = true,         -- Tap-to-click
			tap_and_drag = true,         -- Double-tap and hold to drag
			drag_3fg = 1,                -- 3-finger drag
			scroll_factor = 0.4,
		},
	},

	misc = {
		key_press_enables_dpms = true,
		mouse_move_enables_dpms = true,
	},
})

-- ── 2. KEYD VIRTUAL KEYBOARD ISOLATION ───────────────────────────────────────
-- Passes keyd (CapsLock -> Esc tap / Ctrl hold) cleanly to apps and Neovim.
hl.device({
	name = "keyd-virtual-keyboard",
	kb_layout = "us",
	kb_variant = "",
	kb_options = "",
})

-- ── 3. CALIBRATED ELAN TOUCHPAD DEVICE ───────────────────────────────────────
hl.device({
	name = "elan1200:00-04f3:30f7-touchpad",
	sensitivity = 0.32,
	scroll_factor = 0.35,
	accel_profile = "adaptive",
	disable_while_typing = true,
})

-- ── 4. TOUCHPAD GESTURES ─────────────────────────────────────────────────────
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- ── 5. TERMINAL-SPECIFIC TOUCHPAD SCROLL ADJUSTMENTS ────────────────────────
hl.window_rule({ match = { class = "^(Alacritty|kitty)$" }, scroll_touchpad = 1.5 })
hl.window_rule({ match = { class = "^(foot)$" }, scroll_touchpad = 2.0 })
hl.window_rule({ match = { class = "^(com\\.mitchellh\\.ghostty)$" }, scroll_touchpad = 0.2 })
