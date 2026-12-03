-- =============================================================================
-- FLOATING DESKTOP WORKFLOW & HYPRBARS (Pure Hyprland Lua + Noctalia)
-- Official `hyprbars` titlebars on floating windows only (macOS traffic-light
-- buttons right-aligned), magnetic edge/window snapping, per-workspace
-- floating/tiling toggle (SUPER + F2), minimize workspace, and usable-area
-- keyboard half-snapping.
-- =============================================================================

local function shell_quote(value)
	return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function notify(msg)
	os.execute("notify-send -u low -a Hyprland " .. shell_quote(msg) .. " >/dev/null 2>&1 &")
end

-- =============================================================================
-- §1  OFFICIAL HYPRBARS PLUGIN SETUP (Floating-Only + Right Traffic Lights)
-- =============================================================================
local function load_hyprbars()
	local home = os.getenv("HOME") or ""
	local candidates = {
		"/usr/lib/libhyprbars.so",
		"/usr/lib/hyprland-plugins/libhyprbars.so",
		home .. "/.local/share/hyprpm/hyprland-plugins/hyprbars.so",
	}

	-- Must call hl.plugin.load() on EVERY config pass whenever the .so exists:
	-- Hyprland clears m_registeredPlugins before each reload and unloads any
	-- previously loaded plugin not re-registered, which otherwise triggers an
	-- infinite load/unload reload loop until stack overflow.
	local found = false
	for _, path in ipairs(candidates) do
		local f = io.open(path, "r")
		if f then
			f:close()
			pcall(hl.plugin.load, path)
			found = true
			break
		end
	end

	return found and hl.plugin ~= nil and hl.plugin.hyprbars ~= nil
end

local function configure_hyprbars()
	if not load_hyprbars() then
		return
	end

	-- Keep `bar_part_of_window = false`, `bar_precedence_over_border = false`,
	-- and `rounding = 0` on hyprbars d2427d4 (which predates #717's stencil-mask
	-- fix for rounding > 0 + global blur). `bar_blur = true` with translucent
	-- TokyoNight tint matches Kitty's glass blur without triggering stencil bugs.
	hl.config({
		decoration = {
			shadow = {
				enabled = true,
				range = 20,
				render_power = 3,
				color = "rgba(00000066)",
				color_inactive = "rgba(00000030)",
			},
		},
		plugin = {
			hyprbars = {
				enabled = true,
				bar_height = 25,
				bar_color = "rgba(1a1b26cc)",
				bar_blur = true,
				col = { text = "rgb(c0caf5)" },
				bar_text_font = "JetBrainsMono Nerd Font",
				bar_text_size = 10,
				bar_text_align = "left",
				bar_buttons_alignment = "right",
				bar_part_of_window = false,
				bar_precedence_over_border = false,
				bar_padding = 10,
				bar_button_padding = 6,
				icon_on_hover = true,
				inactive_button_color = "rgb(403d52)",
				on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
			},
		},
	})

	-- Tiled: crisp 2px border, no shadow, no titlebar
	hl.window_rule({
		name = "hyprbars-no-tiled",
		match = { float = false },
		no_shadow = true,
		["hyprbars:no_bar"] = true,
	})

	-- Floating: seamless titlebar + drop shadow + subtle rounding (no inner border)
	hl.window_rule({
		name = "floating-native-frame",
		match = { float = true },
		border_size = 0,
		no_shadow = false,
		rounding = 8,
	})

	-- Avoid double titlebars on client-side decorated (CSD) browsers and GNOME apps
	hl.window_rule({
		name = "hyprbars-no-csd",
		match = {
			class = "^(brave|brave-browser|brave-origin|google-chrome|google-chrome-stable|chromium|chromium-browser|org\\.gnome\\.(DiskUtility|Papers|Nautilus|Calculator|TextEditor))$",
		},
		["hyprbars:no_bar"] = true,
	})

	-- macOS-style traffic lights on the right side (Minimize + Maximize + Close).
	-- With bar_buttons_alignment = "right", hyprbars draws buttons Right -> Left,
	-- so registering Close -> Maximize -> Minimize displays [Yellow] [Green] [Red].
	if hl.plugin.hyprbars and type(hl.plugin.hyprbars.add_button) == "function" then
		-- Close (Red, rightmost)
		hl.plugin.hyprbars.add_button({
			bg_color = "rgb(ff5f57)",
			fg_color = "rgb(191724)",
			size = 13,
			icon = "󰅖",
			action = [[hyprctl dispatch 'hl.dsp.window.close()']],
		})

		-- Monocle Maximize toggle (Green, middle)
		hl.plugin.hyprbars.add_button({
			bg_color = "rgb(28c840)",
			fg_color = "rgb(191724)",
			size = 13,
			icon = "󰊓",
			action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
		})

		-- Minimize dot (Yellow, innermost — visual no-op)
		hl.plugin.hyprbars.add_button({
			bg_color = "rgb(febc2e)",
			fg_color = "rgb(191724)",
			size = 13,
			icon = "󰍴",
			action = "true",
		})
	end
end

configure_hyprbars()

-- =============================================================================
-- §2  MAGNETIC EDGE/WINDOW SNAPPING & MOUSE INTERACTION
-- =============================================================================
hl.config({
	general = {
		resize_on_border = true,
		snap = {
			enabled = true,
			window_gap = 10,
			monitor_gap = 10,
			border_overlap = false,
			respect_gaps = true,
		},
	},
})

-- Native mouse drag/resize omit conflicting `{ drag = true }` hooks so `bindm`
-- works without swallowing events; snapping uses native `general.snap` + keys.
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { description = "Drag window", mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { description = "Resize window", mouse = true })

-- =============================================================================
-- §3  USABLE MONITOR GEOMETRY HELPERS (Respects Noctalia Bar + Gaps)
-- =============================================================================
local function read_gap(value, fallback)
	if type(value) == "number" then
		return value
	end
	if type(value) == "table" then
		return value.top or value[1] or fallback
	end
	if type(value) == "string" then
		local first = tonumber(value:match("^%s*(%d+)"))
		if first then
			return first
		end
	end
	return fallback
end

local function get_usable_area(mon)
	mon = mon or hl.get_active_monitor()
	if not mon or not mon.width or mon.width <= 0 then
		return nil
	end

	local scale = (mon.scale and mon.scale > 0) and mon.scale or 1
	local logical_w = math.floor(mon.width / scale)
	local logical_h = math.floor(mon.height / scale)
	if (mon.transform or 0) % 2 == 1 then
		logical_w, logical_h = logical_h, logical_w
	end

	local res = mon.reserved or {}
	local res_l = res.left or res[1] or 0
	local res_t = res.top or res[2] or 0
	local res_r = res.right or res[3] or 0
	local res_b = res.bottom or res[4] or 0

	local gaps_in = read_gap(hl.get_config("general.gaps_in"), 3)
	local gaps_out = read_gap(hl.get_config("general.gaps_out"), 6)
	local border = read_gap(hl.get_config("general.border_size"), 2)

	local mon_x = mon.x or (type(mon.position) == "table" and (mon.position.x or mon.position[1])) or 0
	local mon_y = mon.y or (type(mon.position) == "table" and (mon.position.y or mon.position[2])) or 0

	return {
		x = mon_x + res_l + gaps_out,
		y = mon_y + res_t + gaps_out,
		w = math.max(200, logical_w - res_l - res_r - (gaps_out * 2)),
		h = math.max(150, logical_h - res_t - res_b - (gaps_out * 2)),
		gaps_in = gaps_in,
		gaps_out = gaps_out,
		border = border,
	}
end

-- =============================================================================
-- §4  PER-WORKSPACE FLOATING / TILING TOGGLE (SUPER + F2)
-- =============================================================================
local floating_workspaces = {}
local floated_by_mode = {}
local cascade_step = 0

local UTILITY_POPUP_PATTERN = "^(gnome%-calculator|galculator|kcalc|org%.gnome%.Calculator|blueman%-manager|pavucontrol|nm%-connection%-editor|xdg%-desktop%-portal%-gtk|termfilechooser|polkit%-gnome%-authentication%-agent%-1|hyprpolkitagent|gnome%-keyring%-prompt|gcr%-prompter)$"

local function is_utility_popup(win)
	if not win then
		return false
	end
	if win.pinned then
		return true
	end
	local cls = win.class or ""
	if cls ~= "" and cls:match(UTILITY_POPUP_PATTERN) then
		return true
	end
	return false
end

local function place_initial_float(win)
	local area = get_usable_area(win.monitor)
	if not area then
		return
	end

	local target_w = math.min(1100, math.max(600, math.floor(area.w * 0.64)))
	local target_h = math.min(760, math.max(450, math.floor(area.h * 0.68)))

	hl.dispatch(hl.dsp.window.resize({
		x = target_w,
		y = target_h,
		relative = false,
		window = win,
	}))

	cascade_step = (cascade_step + 1) % 5
	local offset = (cascade_step - 2) * 24
	local target_x = math.max(area.x, math.floor(area.x + (area.w - target_w) / 2 + offset))
	local target_y = math.max(area.y, math.floor(area.y + (area.h - target_h) / 2 + offset))

	hl.dispatch(hl.dsp.window.move({
		x = target_x,
		y = target_y,
		relative = false,
		window = win,
	}))
end

local function float_window_for_workspace(win)
	if not win or win.floating or win.pinned or (win.fullscreen or 0) ~= 0 then
		return
	end
	floated_by_mode[win.address] = true
	hl.dispatch(hl.dsp.window.float({ action = "on", window = win }))
	place_initial_float(win)
end

hl.on("window.open", function(win)
	if not win or not win.workspace or not win.workspace.id then
		return
	end
	if floating_workspaces[win.workspace.id] then
		float_window_for_workspace(win)
	end
end)

local pre_snap_geometry = {}
local snapped_windows = {}

hl.on("window.destroy", function(win)
	if not win or not win.address then
		return
	end
	floated_by_mode[win.address] = nil
	pre_snap_geometry[win.address] = nil
	snapped_windows[win.address] = nil
end)

local function exit_floating_workspace(ws_id)
	if not ws_id or not floating_workspaces[ws_id] then
		return false
	end

	floating_workspaces[ws_id] = nil
	local windows = hl.get_workspace_windows(ws_id) or {}
	for _, win in ipairs(windows) do
		if win.floating and (floated_by_mode[win.address] or not is_utility_popup(win)) then
			floated_by_mode[win.address] = nil
			pre_snap_geometry[win.address] = nil
			snapped_windows[win.address] = nil
			hl.dispatch(hl.dsp.window.float({ action = "off", window = win }))
		end
	end
	return true
end

_G.is_floating_workspace = function(ws_id)
	return ws_id ~= nil and floating_workspaces[ws_id] == true
end

_G.exit_floating_workspace = exit_floating_workspace

hl.bind("SUPER + F2", function()
	local ws = hl.get_active_workspace()
	if not ws or not ws.id or ws.id < 1 then
		return
	end

	local ws_id = ws.id
	local id_str = tostring(ws_id)

	if not floating_workspaces[ws_id] then
		hl.workspace_rule({ workspace = id_str, layout = "dwindle" })
		floating_workspaces[ws_id] = true
		cascade_step = 0
		local windows = hl.get_workspace_windows(ws_id) or {}
		local to_float = {}
		for _, win in ipairs(windows) do
			if not win.floating and (win.fullscreen or 0) == 0 then
				table.insert(to_float, win)
			end
		end
		for _, win in ipairs(to_float) do
			float_window_for_workspace(win)
		end
		notify("Workspace " .. id_str .. ": Floating")
	else
		exit_floating_workspace(ws_id)
		hl.workspace_rule({ workspace = id_str, layout = "dwindle" })
		notify("Workspace " .. id_str .. ": Tiling")
	end
end, { description = "Toggle workspace Floating / Tiling" })

-- =============================================================================
-- §5  WINDOW MAXIMIZE, FLOAT, MINIMIZE & KEYBOARD EDGE SNAPPING
-- =============================================================================
hl.bind(
	"SUPER + F",
	hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),
	{ description = "Toggle monocle maximize (keep bar)" }
)
hl.bind(
	"SUPER + ALT + F",
	hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }),
	{ description = "Toggle true fullscreen" }
)
hl.bind("SUPER + SHIFT + V", function()
	local win = hl.get_active_window()
	if win and win.address then
		floated_by_mode[win.address] = nil
		pre_snap_geometry[win.address] = nil
		snapped_windows[win.address] = nil
	end
	hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
end, { description = "Toggle active window floating" })

hl.bind(
	"SUPER + M",
	hl.dsp.window.move({ workspace = "special:minimized", follow = false }),
	{ description = "Minimize window" }
)
hl.bind(
	"SUPER + SHIFT + M",
	hl.dsp.workspace.toggle_special("minimized"),
	{ description = "Toggle minimized windows workspace" }
)

local function snap_active_window(side)
	local win = hl.get_active_window()
	if not win then
		return
	end

	local area = get_usable_area(win.monitor)
	if not area then
		return
	end

	-- Save original pre-snap geometry once per snap session
	if not snapped_windows[win.address] then
		local at = type(win.at) == "table" and win.at or { area.x, area.y }
		local sz = type(win.size) == "table" and win.size or { math.floor(area.w * 0.6), math.floor(area.h * 0.7) }
		pre_snap_geometry[win.address] = {
			x = at[1] or area.x,
			y = at[2] or area.y,
			w = sz[1] or math.floor(area.w * 0.6),
			h = sz[2] or math.floor(area.h * 0.7),
		}
		snapped_windows[win.address] = true
	end

	if win.fullscreen and win.fullscreen ~= 0 then
		local fs_mode = win.fullscreen == 1 and "maximized" or "fullscreen"
		hl.dispatch(hl.dsp.window.fullscreen({ mode = fs_mode, action = "unset", window = win }))
	end

	if not win.floating then
		hl.dispatch(hl.dsp.window.float({ action = "on", window = win }))
	end

	local border_pad = area.border * 2
	local half_w = math.floor((area.w - area.gaps_in) / 2) - border_pad
	local half_h = math.floor((area.h - area.gaps_in) / 2) - border_pad
	local full_w = area.w - border_pad
	local full_h = area.h - border_pad

	local x, y, w, h
	if side == "left" then
		x, y, w, h = area.x + area.border, area.y + area.border, half_w, full_h
	elseif side == "right" then
		x = area.x + math.floor((area.w + area.gaps_in) / 2) + area.border
		y, w, h = area.y + area.border, half_w, full_h
	elseif side == "up" then
		x, y, w, h = area.x + area.border, area.y + area.border, full_w, half_h
	elseif side == "down" then
		x = area.x + area.border
		y = area.y + math.floor((area.h + area.gaps_in) / 2) + area.border
		w, h = full_w, half_h
	else
		return
	end

	hl.dispatch(hl.dsp.window.resize({ x = w, y = h, relative = false, window = win }))
	hl.dispatch(hl.dsp.window.move({ x = x, y = y, relative = false, window = win }))
end

local function restore_and_center_window()
	local win = hl.get_active_window()
	if not win then
		return
	end

	if win.fullscreen and win.fullscreen ~= 0 then
		local fs_mode = win.fullscreen == 1 and "maximized" or "fullscreen"
		hl.dispatch(hl.dsp.window.fullscreen({ mode = fs_mode, action = "unset", window = win }))
	end

	if not win.floating then
		hl.dispatch(hl.dsp.window.float({ action = "on", window = win }))
	end

	local saved = pre_snap_geometry[win.address]
	if saved then
		hl.dispatch(hl.dsp.window.resize({ x = saved.w, y = saved.h, relative = false, window = win }))
		pre_snap_geometry[win.address] = nil
	end
	snapped_windows[win.address] = nil

	hl.dispatch(hl.dsp.window.center({ window = win }))
end

hl.bind("SUPER + ALT + SHIFT + Left", function() snap_active_window("left") end, { description = "Snap window left 50%" })
hl.bind("SUPER + ALT + SHIFT + Right", function() snap_active_window("right") end, { description = "Snap window right 50%" })
hl.bind("SUPER + ALT + SHIFT + Up", function() snap_active_window("up") end, { description = "Snap window top 50%" })
hl.bind("SUPER + ALT + SHIFT + Down", function() snap_active_window("down") end, { description = "Snap window bottom 50%" })
hl.bind("SUPER + ALT + SHIFT + C", restore_and_center_window, { description = "Restore pre-snap size and center" })
