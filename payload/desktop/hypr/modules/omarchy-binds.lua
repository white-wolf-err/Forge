-- =============================================================================
-- OMARCHY SHELL & SYSTEM KEYBINDINGS
-- Separate file for all shell-dependent, menu, OSD, and utility keybindings.
-- Kept distinct from your core window-manager/tiling keybindings (binds.lua).
-- =============================================================================

local M = "SUPER"
local MA = "SUPER + ALT"
local MS = "SUPER + SHIFT"
local MC = "SUPER + CTRL"
local MSC = "SUPER + SHIFT + CTRL"
local MSA = "SUPER + SHIFT + ALT"

-- =============================================================================
-- §1  OMARCHY MENUS & APP LAUNCHERS
-- =============================================================================
-- Main Root / Launcher Menu
o.bind(M .. " + SPACE", "Apps menu", "omarchy-menu toggle apps")
o.bind(MA .. " + SPACE", "Omarchy menu", "omarchy-menu toggle")
o.bind(M .. " + ESCAPE", "System menu", "omarchy-menu toggle system")

-- Theme & Appearance Menus
o.bind(MS .. " + T", "Theme menu", "omarchy-menu toggle theme")
o.bind(MC .. " + SPACE", "Cycle background wallpaper", "omarchy theme bg next")

-- Quick Settings & Hardware Sub-Menus / Panels
o.bind(MC .. " + P", "Power panel", "omarchy-shell shell toggle omarchy.power")
o.bind(MC .. " + A", "Audio panel", "omarchy-shell shell toggle omarchy.audio")
o.bind(MC .. " + B", "Bluetooth panel", "omarchy-shell shell toggle omarchy.bluetooth")
o.bind(MC .. " + W", "Network panel", "omarchy-shell shell toggle omarchy.network")
o.bind(MC .. " + D", "Display panel", "omarchy-shell shell toggle omarchy.monitor")
o.bind(MC .. " + H", "Hardware menu", "omarchy-menu toggle hardware")
o.bind(MC .. " + C", "Capture menu", "omarchy-menu toggle capture")
o.bind(MC .. " + E", "Emojis overlay", "omarchy-shell shell toggle omarchy.emojis")
o.bind(MC .. " + R", "Set reminder", "omarchy-menu toggle reminder-set")

-- =============================================================================
-- §2  CLIPBOARD MANAGER
-- =============================================================================
o.bind("SUPER + V", "Clipboard Plus", "omarchy-shell shell toggle io.github.idr4n.clipboard-plus")
o.bind(M .. " + V", "Clipboard manager (alt)", "omarchy-shell shell toggle omarchy.clipboard")

-- o.bind(M .. " + V", "clipdeck-plugin-toggle", "omarchy-shell shell toggle io.github.mersadmoghaddam.clipdeck")
-- =============================================================================
-- §3  SCREEN CAPTURE (Screenshot, Recording, OCR, Color Picker)
-- =============================================================================
-- Screenshot (Print key)
o.bind("PRINT", "Screenshot", "omarchy-capture-screenshot")

-- Search Screen with google lens
o.bind(
	"ALT + PRINT",
	"Search screen with Google Lens",
	"~/.config/omarchy/plugins/sinkeat.image-search/omarchy-capture-image-search"
)
o.bind(
	"SUPER + SHIFT + ALT + PRINT",
	"Search screen with Google Lens (private)",
	"~/.config/omarchy/plugins/sinkeat.image-search/omarchy-capture-image-search --private"
)

-- Screen recording
o.bind(
	"SUPER + ALT + PRINT",
	"Screen recording",
	"omarchy-capture-screenrecording --stop-recording || omarchy-menu toggle trigger.capture.screenrecord"
)

-- Color picker
o.bind(M .. " + PRINT", "Color picker", "pkill hyprpicker || hyprpicker -a")

-- OCR text extraction
o.bind(MC .. " + PRINT", "Extract text (OCR)", "omarchy-capture-text")

-- Keyboard control for the slurp region picker (omasnap / omarchy-capture-region)
local selection_layers = 0
local selection_binds = {}

hl.on("layer.opened", function(layer)
	if layer.namespace == "selection" then
		selection_layers = selection_layers + 1
		if selection_layers == 1 then
			selection_binds = {
				hl.bind(
					"RETURN",
					hl.dsp.exec_cmd("omarchy-capture-region --take-window"),
					{ description = "Capture highlighted window" }
				),
				hl.bind(
					"CTRL + RETURN",
					hl.dsp.exec_cmd("omarchy-capture-region --take-fullscreen"),
					{ description = "Capture entire screen" }
				),
				hl.bind(
					"TAB",
					hl.dsp.exec_cmd("omarchy-capture-region --select-window next"),
					{ description = "Select next window to capture" }
				),
				hl.bind(
					"CTRL + TAB",
					hl.dsp.exec_cmd("omarchy-capture-region --select-window prev"),
					{ description = "Select previous window to capture" }
				),
			}
			for _, direction in ipairs({ "left", "right", "up", "down" }) do
				table.insert(
					selection_binds,
					hl.bind(
						direction:upper(),
						hl.dsp.exec_cmd("omarchy-capture-region --select-window " .. direction),
						{ description = "Select window to capture" }
					)
				)
			end
		end
	end
end)

hl.on("layer.closed", function(layer)
	if layer.namespace == "selection" and selection_layers > 0 then
		selection_layers = selection_layers - 1
		if selection_layers == 0 then
			for _, keybind in ipairs(selection_binds) do
				keybind:unbind()
			end
			selection_binds = {}
		end
	end
end)

-- =============================================================================
-- §4  DESKTOP SHELL & UI TOGGLES
-- =============================================================================
o.bind_toggle(MS .. " + SPACE", "Toggle top bar", "bar")
o.bind_toggle(MC .. " + N", "Toggle nightlight", "nightlight")
o.bind_toggle(MC .. " + I", "Toggle locking on idle", "idle")
o.bind(M .. " + BACKSPACE", "Toggle window transparency", "omarchy-hyprland-window-transparency-toggle")
o.bind(MS .. " + BACKSPACE", "Toggle window gaps", "omarchy-hyprland-window-gaps-toggle")
o.bind(
	MC .. " + BACKSPACE",
	"Toggle single-window square aspect",
	"omarchy-hyprland-window-single-square-aspect-toggle"
)

-- =============================================================================
-- §5  NOTIFICATIONS MANAGEMENT
-- =============================================================================
o.bind(M .. " + comma", "Dismiss last notification", "omarchy-shell notifications dismissOne")
o.bind(MA .. " + comma", "Invoke last notification", "omarchy-shell notifications invokeLast")
o.bind_toggle(MC .. " + comma", "Toggle silencing notifications", "notification-silencing")
o.bind(MS .. " + comma", "Dismiss all notifications", "omarchy-shell notifications dismissAll")
o.bind(MSA .. " + comma", "Open notification history", "omarchy-shell notifications showHistory")

-- =============================================================================
-- §6  HARDWARE CONTROLS (Audio, Brightness, Media with Omarchy OSD)
-- =============================================================================
-- Audio Volume & Mic
o.bind("XF86AudioRaiseVolume", "Volume up", "omarchy-audio-output-volume raise", { locked = true, repeating = true })
o.bind("XF86AudioLowerVolume", "Volume down", "omarchy-audio-output-volume lower", { locked = true, repeating = true })
o.bind("XF86AudioMute", "Mute audio", "omarchy-audio-output-volume mute-toggle", { locked = true })
o.bind("XF86AudioMicMute", "Mute microphone", "omarchy-audio-input-mute", { locked = true })

-- Precise Audio Volume (+/- 1%)
o.bind(
	"ALT + XF86AudioRaiseVolume",
	"Volume up precise",
	"omarchy-audio-output-volume +1",
	{ locked = true, repeating = true }
)
o.bind(
	"ALT + XF86AudioLowerVolume",
	"Volume down precise",
	"omarchy-audio-output-volume -1",
	{ locked = true, repeating = true }
)

-- Display Brightness
o.bind("XF86MonBrightnessUp", "Brightness up", "omarchy-brightness-display +5%", { locked = true, repeating = true })
o.bind(
	"XF86MonBrightnessDown",
	"Brightness down",
	"omarchy-brightness-display 5%-",
	{ locked = true, repeating = true }
)
o.bind(
	"SHIFT + XF86MonBrightnessUp",
	"Brightness maximum",
	"omarchy-brightness-display 100%",
	{ locked = true, repeating = true }
)
o.bind(
	"SHIFT + XF86MonBrightnessDown",
	"Brightness minimum",
	"omarchy-brightness-display 1%",
	{ locked = true, repeating = true }
)

-- Media Playback
o.bind("XF86AudioPlay", "Play/Pause media", "omarchy-shell media playPause", { locked = true })
o.bind("XF86AudioPause", "Pause media", "omarchy-shell media playPause", { locked = true })
o.bind("XF86AudioNext", "Next track", "omarchy-shell media next", { locked = true })
o.bind("XF86AudioPrev", "Previous track", "omarchy-shell media previous", { locked = true })
o.bind("ALT + XF86AudioPlay", "Next track", "omarchy-shell media next", { locked = true })
o.bind("ALT + SHIFT + XF86AudioPlay", "Previous track", "omarchy-shell media previous", { locked = true })

-- Keyboard Backlight
o.bind(
	"XF86KbdBrightnessUp",
	"Keyboard brightness up",
	"omarchy-brightness-keyboard up",
	{ locked = true, repeating = true }
)
o.bind(
	"XF86KbdBrightnessDown",
	"Keyboard brightness down",
	"omarchy-brightness-keyboard down",
	{ locked = true, repeating = true }
)
o.bind("XF86KbdLightOnOff", "Keyboard backlight cycle", "omarchy-brightness-keyboard cycle", { locked = true })

-- Touchpad hardware toggle
o.bind_toggle("XF86TouchpadToggle", "Toggle touchpad", "touchpad", { locked = true })

-- =============================================================================
-- §7  SYSTEM POWER & LOCK
-- =============================================================================
o.bind(MC .. " + L", "Lock Screen", "omarchy-system-lock")
o.bind("XF86PowerOff", "Power menu", "omarchy-menu toggle system", { locked = true })
