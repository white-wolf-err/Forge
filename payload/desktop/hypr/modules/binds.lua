-- =============================================================================
-- HYPRLAND CORE KEYBINDINGS (Shell-Independent, Pure Hyprland Lua)
-- Desktop shell bindings live in modules/noctalia-binds.lua for easy swapping.
-- =============================================================================

-- =============================================================================
-- §1  PREFERRED APPLICATIONS
-- =============================================================================
local function shell_quote(value)
	return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function notify(msg)
	os.execute("notify-send -u low -a Hyprland " .. shell_quote(msg) .. " >/dev/null 2>&1 &")
end

local terminal = "uwsm-app -- kitty"
local terminal_alt = "uwsm-app -- ghostty"
-- local browser = "sh -c 'gtk-launch $(xdg-settings get default-web-browser)'"
local browser = "helium-browser --force-device-scale-factor=1.25"
local browser_alt = "uwsm-app -- google-chrome-stable"
local filemanager = "uwsm-app -- luciole"
local filemanager_alt = "uwsm-app -- nautilus --new-window"
local texteditor = "uwsm-app -- zeditor"
local texteditor_alt = "uwsm-app -- gnome-text-editor"
local codeditor_alt = "uwsm-app -- zeditor"
local codeditor = "uwsm-app -- code"
local bookreader = "uwsm-app -- zathura"
local ai_application = "t3code"
-- =============================================================================
-- §2  APPLICATION LAUNCHERS
-- =============================================================================
hl.bind("SUPER + RETURN", hl.dsp.exec_cmd(terminal), { description = "Terminal (Kitty)" })
hl.bind("SUPER + ALT + RETURN", hl.dsp.exec_cmd(terminal_alt), { description = "Terminal Alt (Ghostty)" })
hl.bind("SUPER + T", hl.dsp.exec_cmd(texteditor), { description = "Text Editor (GNOME Text Editor)" })
hl.bind("SUPER + ALT + T", hl.dsp.exec_cmd(texteditor_alt), { description = "Text Editor Alt (Zed)" })
hl.bind("SUPER + C", hl.dsp.exec_cmd(codeditor), { description = "Code Editor (Zed)" })
hl.bind("SUPER + ALT + C", hl.dsp.exec_cmd(codeditor_alt), { description = "Code Editor Alt (VS Code)" })
hl.bind("SUPER + B", hl.dsp.exec_cmd(browser), { description = "Browser (Default)" })
hl.bind("SUPER + ALT + B", hl.dsp.exec_cmd(browser_alt), { description = "Browser Alt (Chrome)" })
hl.bind("SUPER + E", hl.dsp.exec_cmd(filemanager), { description = "File Manager (Luciole)" })
hl.bind("SUPER + ALT + E", hl.dsp.exec_cmd(filemanager_alt), { description = "File Manager Alt (Files)" })
hl.bind("SUPER + Z", hl.dsp.exec_cmd(bookreader), { description = "Document Viewer (Zathura)" })
hl.bind("SUPER + A", hl.dsp.exec_cmd(ai_application), { description = "Unifined AI agent runner like T3 code or other AI harnesses" })

-- =============================================================================
-- §3  CORE WINDOW MANAGEMENT
-- =============================================================================
hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "Close window" })
hl.bind("SUPER + P", hl.dsp.window.pseudo(), { description = "Pseudo window" })
hl.bind("SUPER + SHIFT + E", hl.dsp.exit(), { description = "Exit Hyprland" })

-- Pure compositor visual toggles
hl.bind("SUPER + BACKSPACE", hl.dsp.window.set_prop({ prop = "opaque", value = "toggle" }), { description = "Toggle window opacity" })

local gaps_enabled = true
hl.bind("SUPER + SHIFT + BACKSPACE", function()
	gaps_enabled = not gaps_enabled
	if gaps_enabled then
		hl.config({ general = { gaps_in = 3, gaps_out = 6 } })
	else
		hl.config({ general = { gaps_in = 0, gaps_out = 0 } })
	end
end, { description = "Toggle window gaps" })

-- =============================================================================
-- §4  FOCUS MOVEMENT (Vim HJKL + Arrow Keys)
-- =============================================================================
hl.bind("SUPER + H", hl.dsp.focus({ direction = "l" }), { description = "Focus left" })
hl.bind("SUPER + L", hl.dsp.focus({ direction = "r" }), { description = "Focus right" })
hl.bind("SUPER + K", hl.dsp.focus({ direction = "u" }), { description = "Focus up" })
hl.bind("SUPER + J", hl.dsp.focus({ direction = "d" }), { description = "Focus down" })

hl.bind("SUPER + left", hl.dsp.focus({ direction = "l" }), { description = "Focus left" })
hl.bind("SUPER + right", hl.dsp.focus({ direction = "r" }), { description = "Focus right" })
hl.bind("SUPER + up", hl.dsp.focus({ direction = "u" }), { description = "Focus up" })
hl.bind("SUPER + down", hl.dsp.focus({ direction = "d" }), { description = "Focus down" })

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
	hl.bind("SUPER + ALT + " .. d.key, hl.dsp.window.move({ direction = d.dir }), { description = "Move window " .. d.dir })
	hl.bind("SUPER + ALT + " .. d.arrow, hl.dsp.window.move({ direction = d.dir }), { description = "Move window " .. d.dir })
	hl.bind("SUPER + SHIFT + " .. d.key, hl.dsp.window.swap({ direction = d.dir }), { description = "Swap window " .. d.dir })
	hl.bind("SUPER + SHIFT + " .. d.arrow, hl.dsp.window.swap({ direction = d.dir }), { description = "Swap window " .. d.dir })
end

-- =============================================================================
-- §6  WINDOW RESIZING
-- =============================================================================
hl.bind("SUPER + minus", hl.dsp.window.resize({ x = -100, y = 0, relative = true }), { description = "Expand window left (-100)", repeating = true })
hl.bind("SUPER + equal", hl.dsp.window.resize({ x = 100, y = 0, relative = true }), { description = "Shrink window left (+100)", repeating = true })
hl.bind("SUPER + SHIFT + minus", hl.dsp.window.resize({ x = 0, y = -100, relative = true }), { description = "Shrink window up (-100)", repeating = true })
hl.bind("SUPER + SHIFT + equal", hl.dsp.window.resize({ x = 0, y = 100, relative = true }), { description = "Expand window down (+100)", repeating = true })

-- =============================================================================
-- §7  LAYOUT CONTROLS
-- =============================================================================
local function set_workspace_layout(new_layout, label)
	local ws = hl.get_active_workspace()
	local ws_id = ws and ws.id or 1
	local id = tostring(ws_id)
	if type(_G.exit_floating_workspace) == "function" then
		_G.exit_floating_workspace(ws_id)
	end
	hl.workspace_rule({ workspace = id, layout = new_layout })
	notify("Workspace " .. id .. ": " .. (label or new_layout:gsub("^%l", string.upper)))
end

hl.bind("SUPER + R", function()
	local ws = hl.get_active_workspace()
	if ws and ws.tiled_layout == "scrolling" then
		hl.dispatch(hl.dsp.layout("colresize +conf"))
	else
		hl.dispatch(hl.dsp.layout("togglesplit"))
	end
end, { description = "Toggle split / cycle width" })

hl.bind("SUPER + bracketleft", hl.dsp.layout("preselect l"), { description = "Preselect split left" })
hl.bind("SUPER + bracketright", hl.dsp.layout("preselect r"), { description = "Preselect split right" })

hl.bind("SUPER + F1", function()
	set_workspace_layout("dwindle", "Tiling (Dwindle)")
end, { description = "Switch to Dwindle tiling" })

local function toggle_scrolling_tiling()
	local ws = hl.get_active_workspace()
	local ws_id = ws and ws.id
	if type(_G.is_floating_workspace) == "function" and _G.is_floating_workspace(ws_id) then
		set_workspace_layout("scrolling", "Scrolling")
		return
	end
	local current = ws and ws.tiled_layout or "dwindle"
	if current == "scrolling" then
		set_workspace_layout("dwindle", "Tiling")
	else
		set_workspace_layout("scrolling", "Scrolling")
	end
end

hl.bind("SUPER + F3", toggle_scrolling_tiling, { description = "Toggle workspace Scrolling / Tiling" })
hl.bind("SUPER + ALT + L", toggle_scrolling_tiling, { description = "Toggle workspace Scrolling / Tiling" })

-- Scrolling ribbon navigation
hl.bind("SUPER + CTRL + Left", hl.dsp.layout("move -col"), { description = "Scroll ribbon left (-1 col)" })
hl.bind("SUPER + CTRL + Right", hl.dsp.layout("move +col"), { description = "Scroll ribbon right (+1 col)" })
hl.bind("SUPER + CTRL + Up", hl.dsp.layout("colresize +conf"), { description = "Next column width preset" })
hl.bind("SUPER + CTRL + Down", hl.dsp.layout("colresize -conf"), { description = "Prev column width preset" })
hl.bind("SUPER + SHIFT + R", hl.dsp.layout("promote"), { description = "Promote window to column" })

-- =============================================================================
-- §8  WORKSPACES (1 - 10)
-- =============================================================================
for i = 1, 9 do
	hl.bind("SUPER + " .. tostring(i), hl.dsp.focus({ workspace = i }), { description = "Switch to workspace " .. i })
	hl.bind("SUPER + SHIFT + " .. tostring(i), hl.dsp.window.move({ workspace = i }), { description = "Move to workspace " .. i })
end

hl.bind("SUPER + 0", hl.dsp.focus({ workspace = 10 }), { description = "Switch to workspace 10" })
hl.bind("SUPER + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }), { description = "Move to workspace 10" })

hl.bind("SUPER + Page_Down", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
hl.bind("SUPER + Page_Up", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
hl.bind("SUPER + U", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
hl.bind("SUPER + I", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
hl.bind("SUPER + SHIFT + I", hl.dsp.window.move({ workspace = "e+1" }), { description = "Move window to next workspace" })
hl.bind("SUPER + SHIFT + U", hl.dsp.window.move({ workspace = "e-1" }), { description = "Move window to previous workspace" })
hl.bind("SUPER + SHIFT + Page_Down", hl.dsp.window.move({ workspace = "e+1" }), { description = "Move window to next workspace" })
hl.bind("SUPER + SHIFT + Page_Up", hl.dsp.window.move({ workspace = "e-1" }), { description = "Move window to previous workspace" })

-- =============================================================================
-- §9  MOUSE BINDINGS (Float & Proportional Drag)
-- =============================================================================
local function float_and_drag()
	local w = hl.get_active_window()
	if not w then
		hl.dispatch(hl.dsp.window.drag())
		return
	end

	if w.fullscreen and w.fullscreen ~= 0 then
		local fs_mode = w.fullscreen == 1 and "maximized" or "fullscreen"
		hl.dispatch(hl.dsp.window.fullscreen({ mode = fs_mode, action = "unset" }))
	end

	if not w.floating then
		hl.dispatch(hl.dsp.window.float({ action = "on" }))

		local width = 960
		local height = 600

		local mon = hl.get_active_monitor()
		if mon and mon.width and mon.width > 0 then
			local scale = (mon.scale and mon.scale > 0) and mon.scale or 1
			local logical_w = math.floor(mon.width / scale)
			local logical_h = math.floor(mon.height / scale)
			width = math.min(1000, math.max(600, math.floor(logical_w * 0.50)))
			height = math.min(700, math.max(450, math.floor(logical_h * 0.55)))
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

hl.bind("SUPER + ALT + mouse:272", float_and_drag, { description = "Float and drag window", mouse = true })
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
hl.bind("SUPER + CTRL + mouse_down", hl.dsp.window.move({ workspace = "e+1" }), { description = "Move window to next workspace" })
hl.bind("SUPER + CTRL + mouse_up", hl.dsp.window.move({ workspace = "e-1" }), { description = "Move window to previous workspace" })
