-- =============================================================================
-- INPUT CONFIGURATION (Omarchy Quattro Custom)
-- Hardware device calibrations, keyd isolation, touchpad tuning, and gestures.
-- =============================================================================

-- ── 1. KEYD VIRTUAL KEYBOARD ISOLATION ────────────────────────────────────────
-- Forces Hyprland to pass keyd input completely clean to windows and Neovim.
-- Clears Omarchy's default 'compose:caps' XKB option so your CapsLock -> Escape
-- (tap) / Control (hold) remap works flawlessly without interference.
hl.device({
  name = "keyd-virtual-keyboard",
  kb_layout = "us",
  kb_variant = "",
  kb_options = "",
})

-- ── 2. CALIBRATED ELAN TOUCHPAD DEVICE ────────────────────────────────────────
-- Hardware-specific calibration for your laptop's ELAN touchpad.
-- Uses adaptive acceleration (slow moves = pixel precision; quick flick = fast traverse).
-- Scroll factor dampened to 0.45 so scrolling is smooth and readable, not jumpy.
hl.device({
  name = "elan1200:00-04f3:30f7-touchpad",
  sensitivity = 0.32,          -- Smooth, controlled pointer speed
  scroll_factor = 0.35,        -- Controlled scrolling velocity (macOS feel)
  accel_profile = "adaptive",  -- Precision on slow moves, speed on quick flicks
  disable_while_typing = true, -- Rejects accidental palm touches while typing
})

-- ── 3. GLOBAL TOUCHPAD BEHAVIOR ───────────────────────────────────────────────
hl.config({
  input = {
    touchpad = {
      natural_scroll = true,       -- Modern inverse scrolling
      disable_while_typing = true, -- Rejects accidental palm touches while typing
      clickfinger_behavior = true, -- 2-finger click anywhere = right click
      tap_to_click = true,         -- Tap-to-click (no heavy mechanical button press)
      tap_and_drag = true,         -- Double-tap and hold to drag text/windows
      drag_3fg = 1,                -- 3-finger drag (macOS style window dragging)
    },
  },
})

-- ── 4. TOUCHPAD GESTURES ──────────────────────────────────────────────────────
-- 3-finger horizontal swipe to cycle workspaces smoothly.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- ── 5. TERMINAL-SPECIFIC TOUCHPAD SCROLL ADJUSTMENTS ─────────────────────────
-- Kitty scrolls slower by default, so we boost it.
-- Ghostty scrolls very fast natively, so we tone it down.
o.window("(Alacritty|kitty)", { scroll_touchpad = 1.5 })
o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.2 })
