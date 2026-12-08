-- =============================================================================
-- NOCTALIA SHELL KEYBINDINGS (1-to-1 Shell Controls, Menus, OSD & Capture)
-- Isolated from core WM/app keybindings (modules/binds.lua) for maintainability.
-- Loaded from hyprland.lua; swap this file out to switch desktop shells.
-- =============================================================================

-- =============================================================================
-- §1  MENUS, LAUNCHER & PANELS
-- =============================================================================
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("noctalia msg panel-toggle launcher"), { description = "App launcher" })
hl.bind("SUPER + ALT + SPACE", hl.dsp.exec_cmd("noctalia msg settings-toggle"), { description = "Noctalia settings" })
hl.bind(
	"SUPER + ESCAPE",
	hl.dsp.exec_cmd("noctalia msg panel-toggle session"),
	{ description = "Session / power menu" }
)

-- Wallpaper & Theme Plugins
hl.bind(
	"SUPER + W",
	hl.dsp.exec_cmd("noctalia msg panel-toggle ishan0121/wallpaper-deck:picker"),
	{ description = "Wallpaper Deck picker" }
)
hl.bind(
	"SUPER + SHIFT + T",
	hl.dsp.exec_cmd("noctalia msg panel-toggle theblackdon/theme-switcher:carousel"),
	{ description = "Theme Switcher carousel" }
)
hl.bind(
	"SUPER + ALT + SHIFT + T",
	hl.dsp.exec_cmd("noctalia msg panel-toggle wallpaper"),
	{ description = "Built-in wallpaper & theme picker" }
)
hl.bind(
	"SUPER + SHIFT + CTRL + T",
	hl.dsp.exec_cmd("noctalia msg theme-mode-toggle"),
	{ description = "Toggle dark/light theme mode" }
)
hl.bind("SUPER + CTRL + SPACE", hl.dsp.exec_cmd("noctalia msg wallpaper-next"), { description = "Next wallpaper" })

-- Control Center Tabs & Utilities
hl.bind(
	"SUPER + CTRL + P",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center power"),
	{ description = "Power panel" }
)
hl.bind(
	"SUPER + CTRL + A",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center audio"),
	{ description = "Audio panel" }
)
hl.bind(
	"SUPER + CTRL + B",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center bluetooth"),
	{ description = "Bluetooth panel" }
)
hl.bind(
	"SUPER + CTRL + W",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center network"),
	{ description = "Network panel" }
)
hl.bind(
	"SUPER + CTRL + D",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center monitor"),
	{ description = "Display panel" }
)
hl.bind(
	"SUPER + CTRL + H",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center system"),
	{ description = "System panel" }
)
hl.bind(
	"SUPER + CTRL + C",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center"),
	{ description = "Control center" }
)
hl.bind(
	"SUPER + CTRL + E",
	hl.dsp.exec_cmd("noctalia msg panel-toggle launcher /emo"),
	{ description = "Emoji picker" }
)
hl.bind(
	"SUPER + CTRL + R",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center calendar"),
	{ description = "Calendar & reminders" }
)

-- window Switcher
hl.bind("ALT + TAB", hl.dsp.exec_cmd("noctalia msg window-switcher"))

-- =============================================================================
-- §2  CLIPBOARD MANAGER
-- =============================================================================
hl.bind("SUPER + V", hl.dsp.exec_cmd("noctalia msg panel-toggle clipboard"), { description = "Clipboard history" })

-- =============================================================================
-- §3  SCREEN CAPTURE & SCREEN TOOLKIT (Screenshot, Lens, OCR, Record, Color)
-- =============================================================================
hl.bind("PRINT", hl.dsp.exec_cmd("noctalia msg screenshot-region"), { description = "Screenshot (region)" })
hl.bind(
	"SUPER + SHIFT + PRINT",
	hl.dsp.exec_cmd("noctalia msg screenshot-window"),
	{ description = "Screenshot (window)" }
)
hl.bind(
	"SUPER + SHIFT + CTRL + PRINT",
	hl.dsp.exec_cmd("noctalia msg screenshot-fullscreen"),
	{ description = "Screenshot (fullscreen)" }
)
hl.bind(
	"SUPER + ALT + PRINT",
	hl.dsp.exec_cmd("noctalia msg screenshot-annotate"),
	{ description = "Screen annotation" }
)
hl.bind("SUPER + PRINT", hl.dsp.exec_cmd("noctalia msg color-pick"), { description = "Color picker" })
hl.bind(
	"SUPER + CTRL + PRINT",
	hl.dsp.exec_cmd("noctalia msg plugin alexander/screen-toolkit:service all ocr"),
	{ description = "Screen Toolkit: OCR" }
)
hl.bind(
	"SUPER + S",
	hl.dsp.exec_cmd("noctalia msg panel-toggle alexander/screen-toolkit:panel"),
	{ description = "Screen Toolkit panel" }
)
hl.bind(
	"SUPER + ALT + S",
	hl.dsp.exec_cmd("noctalia msg plugin alexander/screen-toolkit:service all lens"),
	{ description = "Screen Toolkit: Google Lens" }
)
hl.bind(
	"SUPER + SHIFT + S",
	hl.dsp.exec_cmd("noctalia msg plugin alexander/screen-toolkit:service all recordMp4"),
	{ description = "Screen Toolkit: Record region (MP4)" }
)

-- =============================================================================
-- §4  SHELL & UTILITY TOGGLES
-- =============================================================================
hl.bind("SUPER + SHIFT + SPACE", hl.dsp.exec_cmd("noctalia msg bar-toggle"), { description = "Toggle top bar" })
hl.bind(
	"SUPER + CTRL + N",
	hl.dsp.exec_cmd("noctalia msg nightlight-force-toggle"),
	{ description = "Toggle night light" }
)
hl.bind(
	"SUPER + CTRL + I",
	hl.dsp.exec_cmd("noctalia msg caffeine-toggle"),
	{ description = "Toggle caffeine (idle inhibitor)" }
)

-- =============================================================================
-- §5  NOTIFICATIONS MANAGEMENT
-- =============================================================================
hl.bind(
	"SUPER + comma",
	hl.dsp.exec_cmd("noctalia msg notification-clear-active"),
	{ description = "Dismiss active notifications" }
)
hl.bind(
	"SUPER + ALT + comma",
	hl.dsp.exec_cmd("noctalia msg notification-invoke-latest"),
	{ description = "Invoke latest notification" }
)
hl.bind(
	"SUPER + CTRL + comma",
	hl.dsp.exec_cmd("noctalia msg notification-dnd-toggle"),
	{ description = "Toggle Do Not Disturb" }
)
hl.bind(
	"SUPER + SHIFT + comma",
	hl.dsp.exec_cmd("noctalia msg notification-clear-history"),
	{ description = "Clear notification history" }
)
hl.bind(
	"SUPER + SHIFT + ALT + comma",
	hl.dsp.exec_cmd("noctalia msg panel-toggle control-center notifications"),
	{ description = "Open notification history" }
)

-- =============================================================================
-- §6  HARDWARE CONTROLS (Audio, Brightness, Media with Noctalia OSD)
-- =============================================================================
-- Audio Volume & Mic
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("noctalia msg volume-up"),
	{ description = "Volume up", locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("noctalia msg volume-down"),
	{ description = "Volume down", locked = true, repeating = true }
)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("noctalia msg volume-mute"), { description = "Mute audio", locked = true })
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("noctalia msg mic-mute"),
	{ description = "Mute microphone", locked = true }
)

-- Precise Audio Volume (+/- 1%)
hl.bind(
	"ALT + XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("noctalia msg volume-up 1"),
	{ description = "Volume up precise", locked = true, repeating = true }
)
hl.bind(
	"ALT + XF86AudioLowerVolume",
	hl.dsp.exec_cmd("noctalia msg volume-down 1"),
	{ description = "Volume down precise", locked = true, repeating = true }
)

-- Display Brightness
hl.bind(
	"XF86MonBrightnessUp",
	hl.dsp.exec_cmd("noctalia msg brightness-up"),
	{ description = "Brightness up", locked = true, repeating = true }
)
hl.bind(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd("noctalia msg brightness-down"),
	{ description = "Brightness down", locked = true, repeating = true }
)
hl.bind(
	"SHIFT + XF86MonBrightnessUp",
	hl.dsp.exec_cmd("noctalia msg brightness-set 100"),
	{ description = "Brightness maximum", locked = true }
)
hl.bind(
	"SHIFT + XF86MonBrightnessDown",
	hl.dsp.exec_cmd("noctalia msg brightness-set 1"),
	{ description = "Brightness minimum", locked = true }
)

-- Media Playback
hl.bind(
	"XF86AudioPlay",
	hl.dsp.exec_cmd("noctalia msg media toggle"),
	{ description = "Play/Pause media", locked = true }
)
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("noctalia msg media toggle"), { description = "Pause media", locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("noctalia msg media next"), { description = "Next track", locked = true })
hl.bind(
	"XF86AudioPrev",
	hl.dsp.exec_cmd("noctalia msg media previous"),
	{ description = "Previous track", locked = true }
)
hl.bind(
	"ALT + XF86AudioPlay",
	hl.dsp.exec_cmd("noctalia msg media next"),
	{ description = "Next track", locked = true }
)
hl.bind(
	"ALT + SHIFT + XF86AudioPlay",
	hl.dsp.exec_cmd("noctalia msg media previous"),
	{ description = "Previous track", locked = true }
)

-- Keyboard Backlight
hl.bind(
	"XF86KbdBrightnessUp",
	hl.dsp.exec_cmd("noctalia msg keyboard-backlight-up"),
	{ description = "Keyboard brightness up", locked = true, repeating = true }
)
hl.bind(
	"XF86KbdBrightnessDown",
	hl.dsp.exec_cmd("noctalia msg keyboard-backlight-down"),
	{ description = "Keyboard brightness down", locked = true, repeating = true }
)
hl.bind(
	"XF86KbdLightOnOff",
	hl.dsp.exec_cmd("noctalia msg keyboard-backlight-toggle"),
	{ description = "Keyboard backlight toggle", locked = true }
)

-- =============================================================================
-- §7  SYSTEM POWER & LOCK
-- =============================================================================
hl.bind("SUPER + CTRL + L", hl.dsp.exec_cmd("noctalia msg session lock"), { description = "Lock screen" })
hl.bind(
	"XF86PowerOff",
	hl.dsp.exec_cmd("noctalia msg panel-toggle session"),
	{ description = "Session / power menu", locked = true }
)
