-- lua/plugins/colorscheme.lua
-- Themes, Persistence, Interactive Theme Picker, and Noctalia (Matugen/Base16) Live Sync

-- ── 1. THEME PERSISTENCE ENGINE ─────────────────────────────────────────────
local theme_cache_file = vim.fn.stdpath("state") .. "/atomic_theme.txt"

local function get_saved_theme()
	if vim.fn.filereadable(theme_cache_file) == 1 then
		local lines = vim.fn.readfile(theme_cache_file)
		if lines and #lines > 0 and lines[1] ~= "" then
			return vim.trim(lines[1])
		end
	end
	return "noctalia"
end

local function save_theme(theme_name)
	vim.fn.writefile({ theme_name }, theme_cache_file)
end

-- ── 2. NOCTALIA (MATUGEN BASE16) LIVE THEME LOADER ──────────────────────────
_G.is_noctalia_reloading = false

local function apply_noctalia_theme()
	_G.is_noctalia_reloading = true
	vim.g.noctalia_mode = true

	-- Ensure base16-nvim is loaded before running Noctalia's generated lua/matugen.lua
	pcall(require("lazy").load, { plugins = { "base16-nvim" } })

	package.loaded["matugen"] = nil
	local ok, matugen = pcall(require, "matugen")
	if ok and type(matugen) == "table" and type(matugen.setup) == "function" then
		local setup_ok = pcall(matugen.setup)
		if setup_ok then
			vim.g.colors_name = "noctalia"
			vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "noctalia" })
			vim.cmd("redraw!")
			_G.is_noctalia_reloading = false
			return true
		end
	end

	-- Fallback if Noctalia hasn't generated lua/matugen.lua yet
	pcall(vim.cmd.colorscheme, "tokyonight-moon")
	_G.is_noctalia_reloading = false
	return false
end

_G.reload_noctalia_theme = apply_noctalia_theme

-- ── 3. CURATED THEMES LIST FOR PICKER ───────────────────────────────────────
local available_themes = {
	"noctalia",
	"tokyonight-moon",
	"tokyonight-night",
	"tokyonight-storm",
	"catppuccin-mocha",
	"catppuccin-macchiato",
	"catppuccin-frappe",
	"gruvbox-material",
	"onedark",
	"dracula",
}

local is_previewing = false

local function open_theme_picker()
	is_previewing = true
	local original_theme = vim.g.noctalia_mode and "noctalia" or vim.g.colors_name or "noctalia"
	local confirmed = false

	return Snacks.picker({
		source = "select",
		title = " Select Colorscheme ",
		layout = {
			preset = "select",
			preview = false,
		},
		focus = "list",
		finder = function()
			local items = {}
			for idx, name in ipairs(available_themes) do
				table.insert(items, { text = name, idx = idx })
			end
			return items
		end,
		format = function(item)
			local icon = "󱥚 "
			local label = item.text
			if item.text == "noctalia" then
				icon = " "
				label = "noctalia (System Theme)"
			elseif item.text:match("^tokyonight") then
				icon = "󰄛 "
			elseif item.text:match("^catppuccin") then
				icon = "󰄛 "
			elseif item.text:match("^gruvbox") then
				icon = "󱥚 "
			elseif item.text:match("^onedark") then
				icon = " "
			elseif item.text:match("^dracula") then
				icon = "🧛 "
			end
			return {
				{ icon, "SnacksPickerIcon" },
				{ " " },
				{ label, "SnacksPickerLabel" },
			}
		end,
		on_show = function(picker)
			local cur = vim.g.noctalia_mode and "noctalia" or vim.g.colors_name
			for i, item in ipairs(picker:items()) do
				if item.text == cur then
					picker.list:view(i)
					Snacks.picker.actions.list_scroll_center(picker)
					break
				end
			end
		end,
		on_change = function(_, item)
			if item and item.text then
				if item.text == "noctalia" then
					apply_noctalia_theme()
				else
					vim.g.noctalia_mode = false
					pcall(vim.cmd.colorscheme, item.text)
				end
			end
		end,
		win = {
			input = {
				keys = {
					["<Esc>"] = { "focus_list", mode = { "n", "i" }, desc = "Back to navigation" },
					["//"] = { "focus_list", mode = { "i", "n" }, desc = "Exit search" },
				},
			},
			list = {
				keys = {
					["/"] = { "focus_input", mode = { "n" }, desc = "Search" },
				},
			},
		},
		confirm = function(picker, item)
			picker:close()
			if item then
				confirmed = true
				is_previewing = false
				vim.schedule(function()
					if item.text == "noctalia" then
						vim.g.noctalia_mode = true
						save_theme("noctalia")
						apply_noctalia_theme()
						vim.notify("Theme set to: noctalia (System Synced)", vim.log.levels.INFO, { title = "Colorscheme" })
					else
						vim.g.noctalia_mode = false
						pcall(vim.cmd.colorscheme, item.text)
						save_theme(item.text)
						vim.notify("Theme set to: " .. item.text, vim.log.levels.INFO, { title = "Colorscheme" })
					end
				end)
			end
		end,
		on_close = function()
			vim.schedule(function()
				if not confirmed then
					if original_theme == "noctalia" then
						apply_noctalia_theme()
					else
						vim.g.noctalia_mode = false
						pcall(vim.cmd.colorscheme, original_theme)
					end
				end
				is_previewing = false
			end)
		end,
	})
end

-- ── 4. LAZY PLUGIN SPECIFICATIONS ───────────────────────────────────────────
return {
	-- 0. Base16 (used by Noctalia's generated lua/matugen.lua)
	{
		"RRethy/base16-nvim",
		name = "base16-nvim",
		lazy = false,
		priority = 1000,
	},

	-- 1. Tokyonight
	{
		"folke/tokyonight.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			style = "moon",
			transparent = false,
			styles = {
				sidebars = "dark",
				floats = "dark",
			},
		},
	},

	-- 2. Catppuccin
	{
		"catppuccin/nvim",
		name = "catppuccin",
		lazy = false,
		priority = 1000,
		opts = {
			flavour = "mocha",
			transparent_background = false,
			integrations = {
				treesitter = true,
				native_lsp = { enabled = true },
				gitsigns = true,
				which_key = true,
			},
		},
	},

	-- 3. Gruvbox Material
	{
		"sainnhe/gruvbox-material",
		lazy = false,
		priority = 1000,
		init = function()
			vim.g.gruvbox_material_background = "medium"
			vim.g.gruvbox_material_better_performance = 1
			vim.g.gruvbox_material_transparent_background = 0
		end,
	},

	-- 4. OneDark (NvChad classic style)
	{
		"navarasu/onedark.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			style = "deep",
			transparent = false,
		},
	},

	-- 5. Dracula
	{
		"Mofiqul/dracula.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			transparent_bg = false,
		},
	},

	-- Theme Bootstrapper & Noctalia Live Watcher
	{
		"atomic-theme-bootstrap",
		virtual = true,
		lazy = false,
		priority = 1000,
		init = function()
			local theme = get_saved_theme()
			if theme == "noctalia" then
				apply_noctalia_theme()
			else
				vim.g.noctalia_mode = false
				local ok = pcall(vim.cmd.colorscheme, theme)
				if not ok then
					apply_noctalia_theme()
				end
			end

			-- Persist manual `:colorscheme <name>` commands (bypassed during live picker preview)
			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("AtomicThemePersist", { clear = true }),
				callback = function(args)
					if is_previewing then
						return
					end
					if _G.is_noctalia_reloading or args.match == "noctalia" then
						vim.g.noctalia_mode = true
						save_theme("noctalia")
					else
						vim.g.noctalia_mode = false
						if args.match and args.match ~= "" then
							save_theme(args.match)
						end
					end
				end,
			})

			_G.atomic_theme_picker = open_theme_picker

			-- Watch ~/.config/nvim/lua/matugen.lua for Noctalia theme updates
			local matugen_file = vim.fn.stdpath("config") .. "/lua/matugen.lua"
			local lua_dir = vim.fn.stdpath("config") .. "/lua"
			local uv = vim.uv or vim.loop
			local debounce_timer = nil

			local function schedule_reload()
				if not vim.g.noctalia_mode then
					return
				end
				if debounce_timer then
					debounce_timer:stop()
					debounce_timer:close()
					debounce_timer = nil
				end
				debounce_timer = uv.new_timer()
				if debounce_timer then
					debounce_timer:start(150, 0, vim.schedule_wrap(function()
						if vim.g.noctalia_mode and vim.fn.filereadable(matugen_file) == 1 then
							apply_noctalia_theme()
						end
						if debounce_timer then
							debounce_timer:stop()
							debounce_timer:close()
							debounce_timer = nil
						end
					end))
				end
			end

			if vim.fn.isdirectory(lua_dir) == 1 then
				local ev = uv.new_fs_event()
				if ev then
					ev:start(lua_dir, {}, function(err, filename)
						if not err and filename == "matugen.lua" then
							schedule_reload()
						end
					end)
				end
			end
		end,
	},
}
