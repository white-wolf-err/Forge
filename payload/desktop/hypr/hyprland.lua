-- Hyprland Lua Entrypoint
-- https://wiki.hypr.land/Configuring/Start/

local home = os.getenv("HOME") or ""
local config_dir = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/hypr"

-- Clear cached user modules on config reload so edits apply cleanly
local reload_prefixes = { "modules", "noctalia" }
for name in pairs(package.loaded) do
	for _, prefix in ipairs(reload_prefixes) do
		if name == prefix or name:sub(1, #prefix + 1) == prefix .. "." then
			package.loaded[name] = nil
		end
	end
end

package.path = config_dir .. "/?.lua;" .. config_dir .. "/?/init.lua;" .. package.path

-- ── Core Wayland & Desktop Environment (kept in sync with uwsm/env) ──────────
local function read_cmd(cmd)
	local p = io.popen(cmd)
	if not p then
		return nil
	end
	local out = p:read("*l")
	p:close()
	if out and out ~= "" then
		return out
	end
	return nil
end

local cursor_theme = os.getenv("XCURSOR_THEME")
	or read_cmd('gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null | tr -d "\'"')
	or "Adwaita"
local cursor_size = os.getenv("XCURSOR_SIZE")
	or read_cmd("gsettings get org.gnome.desktop.interface cursor-size 2>/dev/null")
	or "24"

-- Session Identity
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")

-- Toolkit Backends
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("SDL_VIDEODRIVER", "wayland,x11")
hl.env("SDL_VIDEO_DRIVER", "wayland,x11")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")

-- Electron / Chromium Apps
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("OZONE_PLATFORM", "wayland")

-- Java AWT
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")

-- GTK & Qt Integration
hl.env("GTK_CSD", "1")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

-- Preferred Apps
hl.env("TERMINAL", "kitty")
hl.env("EDITOR", "nvim")
hl.env("VISUAL", "nvim")

-- Cursors
hl.env("XCURSOR_THEME", cursor_theme)
hl.env("HYPRCURSOR_THEME", cursor_theme)
hl.env("XCURSOR_SIZE", cursor_size)
hl.env("HYPRCURSOR_SIZE", cursor_size)

hl.config({
	xwayland = {
		force_zero_scaling = true,
	},
	ecosystem = {
		no_update_news = true,
		no_donation_nag = true,
	},
})

-- ── Configuration Modules ───────────────────────────────────────────────────
require("modules.monitor")
require("modules.input")
require("modules.looknfeel")
require("modules.misc")
require("modules.binds")
require("modules.floating-de")
pcall(require, "modules.noctalia-binds")
require("modules.autostart")

-- ── Noctalia Color Template Theme (generated on theme/wallpaper update) ─────
local ok_noctalia, noctalia = pcall(require, "noctalia")
if ok_noctalia and type(noctalia) == "table" and type(noctalia.apply_theme) == "function" then
	noctalia.apply_theme()
end




-- For Noctalia Color templates
require("noctalia").apply_theme()
