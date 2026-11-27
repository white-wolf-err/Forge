-- =============================================================================
-- HYPRLAND KEYBINDINGS (Omarchy Quattro Custom Rewrite)
-- All Omarchy default bindings are disabled via:
--   omarchy_default_bindings = false (in hyprland.lua)
-- Every binding below is your custom setup, cleanly integrated with Omarchy.
-- =============================================================================

local M = "SUPER"
local MA = "SUPER + ALT"
local MS = "SUPER + SHIFT"
local MC = "SUPER + CTRL"

-- =============================================================================
-- §1  PREFERRED APPLICATIONS
-- =============================================================================
local terminal_alt = "kitty"
local terminal = "xdg-terminal-exec"
local browser = "sh -c 'gtk-launch $(xdg-settings get default-web-browser)'"
local browser_alt = "google-chrome-stable"
local filemanager = "xdg-open ~"
local filemanager_alt = "kitty --class yazi-tiled -e yazi"
local texteditor = "gnome-text-editor"
local texteditor_alt = "zeditor"
local codeditor = "zeditor"
local codeditor_alt = "code"
local bookreader = "zathura"

-- =============================================================================
-- §2  APPLICATION LAUNCHERS
-- =============================================================================
o.bind(M .. " + RETURN", "Terminal (Kitty)", terminal)
o.bind(MA .. " + RETURN", "Terminal Alt (Ghostty)", terminal_alt)
o.bind(M .. " + T", "Text Editor (GNOME Text Editor)", texteditor)
o.bind(MA .. " + T", "Text Editor Alt (Kate)", texteditor_alt)
o.bind(M .. " + C", "Code Editor (Zed)", codeditor)
o.bind(MA .. " + C", "Code Editor Alt (VS Code)", codeditor_alt)
o.bind(M .. " + B", "Browser (Brave)", browser)
o.bind(MA .. " + B", "Browser Alt", browser_alt)
o.bind(M .. " + E", "File Manager (Yazi)", filemanager)
o.bind(MA .. " + E", "File Manager Alt (Nautilus)", { launch = filemanager_alt })
o.bind(M .. " + Z", "Document Viewer (Zathura)", bookreader)
o.bind("CTRL + space", "Backslash", "backslash")

-- =============================================================================
-- §3  CORE WINDOW MANAGEMENT
-- =============================================================================
o.bind(M .. " + Q", "Close window", hl.dsp.window.close())
o.bind(M .. " + F", "Fullscreen (Maximized)", hl.dsp.window.fullscreen({ mode = "maximized" }))
o.bind(MA .. " + F", "Fullscreen (True fullscreen)", hl.dsp.window.fullscreen())
o.bind(MS .. " + V", "Toggle floating", hl.dsp.window.float({ action = "toggle" }))
o.bind(M .. " + P", "Pseudo window", hl.dsp.window.pseudo())
o.bind(MS .. " + E", "Exit Hyprland", hl.dsp.exit())

-- =============================================================================
-- §4  FOCUS MOVEMENT (Vim HJKL + Arrow Keys)
-- =============================================================================
-- Vim-style
o.bind(M .. " + H", "Focus left", hl.dsp.focus({ direction = "l" }))
o.bind(M .. " + L", "Focus right", hl.dsp.focus({ direction = "r" }))
o.bind(M .. " + K", "Focus up", hl.dsp.focus({ direction = "u" }))
o.bind(M .. " + J", "Focus down", hl.dsp.focus({ direction = "d" }))

-- Arrow keys
o.bind(M .. " + left", "Focus left", hl.dsp.focus({ direction = "l" }))
o.bind(M .. " + right", "Focus right", hl.dsp.focus({ direction = "r" }))
o.bind(M .. " + up", "Focus up", hl.dsp.focus({ direction = "u" }))
o.bind(M .. " + down", "Focus down", hl.dsp.focus({ direction = "d" }))

-- =============================================================================
-- §5  WINDOW DISPLACEMENT (Move / Swap)
-- =============================================================================
local move_dirs = {
	{ key = "H", arrow = "left", dir = "l" },
	{ key = "L", arrow = "right", dir = "r" },
	{ key = "K", arrow = "up", dir = "u" },
	{ key = "J", arrow = "down", dir = "d" },
}
for _, d in ipairs(move_dirs) do
	o.bind(MA .. " + " .. d.key, "Move window " .. d.dir, hl.dsp.window.move({ direction = d.dir }))
	o.bind(MA .. " + " .. d.arrow, "Move window " .. d.dir, hl.dsp.window.move({ direction = d.dir }))
	o.bind(MS .. " + " .. d.key, "Swap window " .. d.dir, hl.dsp.window.swap({ direction = d.dir }))
	o.bind(MS .. " + " .. d.arrow, "Swap window " .. d.dir, hl.dsp.window.swap({ direction = d.dir }))
end

-- =============================================================================
-- §6  WINDOW RESIZING
-- =============================================================================
-- Horizontal
o.bind(
	M .. " + minus",
	"Resize window width (-100)",
	hl.dsp.window.resize({ x = -100, y = 0, relative = true }),
	{ repeating = true }
)
o.bind(
	M .. " + equal",
	"Resize window width (+100)",
	hl.dsp.window.resize({ x = 100, y = 0, relative = true }),
	{ repeating = true }
)

-- Vertical
o.bind(
	MS .. " + minus",
	"Resize window height (-100)",
	hl.dsp.window.resize({ x = 0, y = -100, relative = true }),
	{ repeating = true }
)
o.bind(
	MS .. " + equal",
	"Resize window height (+100)",
	hl.dsp.window.resize({ x = 0, y = 100, relative = true }),
	{ repeating = true }
)

-- =============================================================================
-- §7  LAYOUT CONTROLS
-- =============================================================================
-- Helper to set workspace layout dynamically and persist it
local function set_workspace_layout(new_layout)
	local ws = hl.get_active_workspace()
	local id = ws and tostring(ws.id) or "1"
	local layouts_dir = (os.getenv("HOME") or "") .. "/.local/state/omarchy/workspace-layouts"
	os.execute(
		"mkdir -p "
			.. layouts_dir
			.. ' && printf \'hl.workspace_rule({ workspace = "%s", layout = "%s" })\\n\' \''
			.. id
			.. "' '"
			.. new_layout
			.. "' > "
			.. layouts_dir
			.. "/"
			.. id
			.. ".lua"
	)
	hl.workspace_rule({ workspace = id, layout = new_layout })
	hl.config({ general = { layout = new_layout } })
	os.execute(
		"omarchy-notification-send -g 󱂬 'Workspace "
			.. id
			.. " layout: "
			.. new_layout:gsub("^%l", string.upper)
			.. "' &"
	)
end

-- Layout-aware Super + R (togglesplit in Dwindle, cycle width in Scrolling)
o.bind(M .. " + R", "Toggle split / cycle width", function()
	local ws = hl.get_active_workspace()
	if ws and ws.tiled_layout == "scrolling" then
		hl.dispatch(hl.dsp.layout("colresize +conf"))
	else
		hl.dispatch(hl.dsp.layout("togglesplit"))
	end
end)

-- Dwindle preselect
o.bind(M .. " + bracketleft", "Preselect split left", hl.dsp.layout("preselect l"))
o.bind(M .. " + bracketright", "Preselect split right", hl.dsp.layout("preselect r"))

-- Switch layouts
o.bind(M .. " + F1", "Switch to Dwindle layout", function()
	set_workspace_layout("dwindle")
end)

o.bind(M .. " + F2", "Switch to Scrolling layout", function()
	set_workspace_layout("scrolling")
end)

o.bind(MA .. " + L", "Toggle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

-- Scrolling ribbon navigation
o.bind(MC .. " + Left", "Scroll ribbon left (-1 col)", hl.dsp.layout("move -col"))
o.bind(MC .. " + Right", "Scroll ribbon right (+1 col)", hl.dsp.layout("move +col"))
o.bind(MC .. " + Up", "Next column width preset", hl.dsp.layout("colresize +conf"))
o.bind(MC .. " + Down", "Prev column width preset", hl.dsp.layout("colresize -conf"))
o.bind(MS .. " + R", "Promote window to column", hl.dsp.layout("promote"))

-- =============================================================================
-- §8  WORKSPACES (1 - 10)
-- =============================================================================
for i = 1, 9 do
	o.bind(M .. " + " .. tostring(i), "Switch to workspace " .. i, hl.dsp.focus({ workspace = i }))
	o.bind(MS .. " + " .. tostring(i), "Move to workspace " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Workspace 10 on key '0'
o.bind(M .. " + 0", "Switch to workspace 10", hl.dsp.focus({ workspace = 10 }))
o.bind(MS .. " + 0", "Move to workspace 10", hl.dsp.window.move({ workspace = 10 }))

-- Workspace Navigation
o.bind(M .. " + Page_Down", "Next workspace", hl.dsp.focus({ workspace = "e+1" }))
o.bind(M .. " + Page_Up", "Previous workspace", hl.dsp.focus({ workspace = "e-1" }))
o.bind(M .. " + U", "Previous workspace", hl.dsp.focus({ workspace = "e-1" }))
o.bind(M .. " + I", "Next workspace", hl.dsp.focus({ workspace = "e+1" }))
o.bind(M .. " + Home", "First window", hl.dsp.focus({ window = "first" }))
o.bind(M .. " + End", "Last window", hl.dsp.focus({ window = "last" }))
o.bind(MS .. " + I", "Move window to next workspace", hl.dsp.window.move({ workspace = "e+1" }))
o.bind(MS .. " + U", "Move window to previous workspace", hl.dsp.window.move({ workspace = "e-1" }))
o.bind(MS .. " + Page_Down", "Move window to next workspace", hl.dsp.window.move({ workspace = "e+1" }))
o.bind(MS .. " + Page_Up", "Move window to previous workspace", hl.dsp.window.move({ workspace = "e-1" }))

-- =============================================================================
-- §9  SPECIAL WORKSPACES (Yazi Smart Scratchpad)
-- =============================================================================
local function toggle_yazi_scratchpad()
	local windows = hl.get_windows({ class = "yazi-float" })
	if #windows == 0 then
		hl.dispatch(hl.dsp.exec_cmd("[workspace special:yazi silent] kitty --class yazi-float -e yazi"))
		local sw = hl.get_active_special_workspace()
		if not (sw and sw.name == "special:yazi") then
			hl.dispatch(hl.dsp.workspace.toggle_special("yazi"))
		end
	else
		local w = windows[1]
		if w.workspace and w.workspace.name ~= "special:yazi" then
			os.execute("kill -9 " .. tostring(w.pid) .. " 2>/dev/null")
			hl.dispatch(hl.dsp.exec_cmd("[workspace special:yazi silent] kitty --class yazi-float -e yazi"))
			local sw = hl.get_active_special_workspace()
			if not (sw and sw.name == "special:yazi") then
				hl.dispatch(hl.dsp.workspace.toggle_special("yazi"))
			end
			return
		end
		hl.dispatch(hl.dsp.workspace.toggle_special("yazi"))
	end
end

o.bind(M .. " + grave", "Toggle Yazi Scratchpad", toggle_yazi_scratchpad)

-- =============================================================================
-- §10  MOUSE BINDINGS (Float & Proportional Drag)
-- =============================================================================
local function float_and_drag()
	local w = hl.get_active_window()
	if not w then
		hl.dispatch(hl.dsp.window.drag())
		return
	end

	if w.fullscreen and w.fullscreen ~= 0 then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "none" }))
	end

	if not w.floating then
		hl.dispatch(hl.dsp.window.float({ action = "set" }))

		local width = 960
		local height = 600

		local mon = hl.get_active_monitor()
		if mon and mon.width and mon.width > 0 then
			width = math.min(1000, math.max(600, math.floor(mon.width * 0.50)))
			height = math.min(700, math.max(450, math.floor(mon.height * 0.55)))
		end

		hl.dispatch(hl.dsp.window.resize({ x = width, y = height, relative = false }))

		local cursor = hl.get_cursor_pos()
		if cursor then
			local target_x = math.floor(cursor.x - (width / 2))
			local target_y = math.floor(cursor.y - 30)
			hl.dispatch(hl.dsp.window.move({ x = target_x, y = target_y, relative = false }))
		end
	end

	hl.dispatch(hl.dsp.window.drag())
end

o.bind(MA .. " + mouse:272", "Float and drag window", float_and_drag)
o.bind(M .. " + mouse:273", "Resize window", hl.dsp.window.resize(), { mouse = true })
o.bind(M .. " + mouse_down", "Next workspace", hl.dsp.focus({ workspace = "e+1" }))
o.bind(M .. " + mouse_up", "Previous workspace", hl.dsp.focus({ workspace = "e-1" }))
o.bind(MC .. " + mouse_down", "Move window to next workspace", hl.dsp.window.move({ workspace = "e+1" }))
o.bind(MC .. " + mouse_up", "Move window to previous workspace", hl.dsp.window.move({ workspace = "e-1" }))

-- =============================================================================
-- §11  SHELL & SYSTEM UTILITIES (Omarchy Dependent)
-- =============================================================================
-- Kept in a separate file to cleanly isolate window-manager binds from shell binds:
local ok = pcall(require, "hypr.modules.omarchy-binds")
if not ok then
	require("modules.omarchy-binds")
end
