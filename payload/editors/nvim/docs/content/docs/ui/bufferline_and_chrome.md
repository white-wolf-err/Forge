---
weight: 240
title: "Buffer Tabs & UI Chrome"
description: "Slanted Bufferline tabs, animated HlChunk scope guides, Dropbar breadcrumbs, Snacks dashboard, mini.nvim, and inline color swatches."
icon: "tab"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

Beyond colorschemes and statuslines, **`lua/plugins/ui.lua` (Lines 347–778)** configures the editor's visual chrome: slanted buffer tabs, animated code scope brackets, winbar AST breadcrumbs, startup dashboard, inline color previews, and `mini.nvim` micro-editing utilities.

---

## 📋 Components Covered

| Component | Plugin | Lines in `ui.lua` | Purpose |
| :--- | :--- | :--- | :--- |
| **Icons** | `nvim-tree/nvim-web-devicons` | 353–357 | Colored filetype icons across Neo-tree, Bufferline, Lualine, Snacks, Oil |
| **Indent & Scope** | `shellRaining/hlchunk.nvim` | 365–475 | Animated scope bracket tracing (`━`, `┃`, `┏`, `┗`) + dynamic theme colors |
| **Micro-Utilities** | `echasnovski/mini.nvim` | 487–546 | `mini.pairs`, `mini.surround`, `mini.ai` textobjects, `mini.cursorword` |
| **Undo Flash** | `tzachar/highlight-undo.nvim` | 552–561 | 300ms visual highlight on undo/redo operations |
| **Dashboard** | `folke/snacks.nvim` | 571–663 | "ATOMIC" ASCII header, quick actions, startup stats |
| **Breadcrumbs** | `Bekaboo/dropbar.nvim` | 671–704 | Clickable winbar file path and AST symbol hierarchy |
| **Buffer Tabs** | `akinsho/bufferline.nvim` | 712–755 | Slanted tabs, LSP diagnostic badges, Neo-tree offset, `Snacks.bufdelete` |
| **Color Swatches** | `brenoprata10/nvim-highlight-colors` | 763–777 | Inline virtual color previews (`■`) for Hex, RGB, HSL, CSS, Tailwind |

---

## 💻 Complete Source Code: Chrome & Bufferline Specs (`ui.lua` Lines 347–778)

**Source:** `lua/plugins/ui.lua (Lines 347-778)`

```lua {linenos=true, linenostart=347}
	-- ─────────────────────────────────────────────
	-- ◈ 1. DEVICONS
	--   Colored File-Type Icons
	--   Used by: neo-tree, bufferline, lualine,
	--   snacks picker, oil
	-- ─────────────────────────────────────────────
	{
		"nvim-tree/nvim-web-devicons",
		lazy = true,
		opts = { color_icons = true, default = true },
	},

	-- ─────────────────────────────────────────────
	-- ◈ 2. HLCHUNK.NVIM
	--   Smooth Animated Scope Chunk & Indent Guides
	--   Renders connected ┏━ ┃ ┗━ code brackets
	--   without overflowing into passive lines.
	-- ─────────────────────────────────────────────
	{
		"shellRaining/hlchunk.nvim",
		event = { "BufReadPost", "BufNewFile" },
		opts = function()
			local function hl_fg(group, fallback)
				local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
				return hl.fg and string.format("#%06x", hl.fg) or fallback
			end

			local chunk_accent = hl_fg("Special", "#00f5d4")
			local error_accent = hl_fg("DiagnosticError", "#ff557f")

			-- Passive indent lines: Subtle, non-distracting background guide
			local passive_indent = hl_fg("LineNr", "#3b4261")

			return {
				chunk = {
					enable = true,
					use_treesitter = true,
					chars = {
						horizontal_line = "━",
						vertical_line = "┃",
						left_top = "┏",
						left_bottom = "┗",
						left_arrow = "━",
						right_arrow = "━",
					},
					style = {
						chunk_accent,
						error_accent,
					},
					duration = 350,
					delay = 80,
					error_sign = true,
					textobject = "ic",
					exclude_filetypes = {
						snacks_dashboard = true,
						neo_tree = true,
						["neo-tree"] = true,
						help = true,
						lazy = true,
						mason = true,
						trouble = true,
						oil = true,
					},
				},
				indent = {
					enable = true,
					use_treesitter = false,
					chars = { "│" },
					style = {
						passive_indent,
					},
					ahead_lines = 12,
					delay = 80,
					exclude_filetypes = {
						snacks_dashboard = true,
						neo_tree = true,
						["neo-tree"] = true,
						help = true,
						lazy = true,
						mason = true,
						trouble = true,
						oil = true,
					},
				},
				line_num = {
					enable = true,
					use_treesitter = true,
					style = chunk_accent,
					priority = 10,
				},
				blank = {
					enable = false,
				},
			}
		end,
		config = function(_, opts)
			require("hlchunk").setup(opts)

			-- Dynamically update all highlight colors when colorscheme changes
			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("HLChunkDynamicColors", { clear = true }),
				callback = function()
					local function hl_fg(group, fallback)
						local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
						return hl.fg and string.format("#%06x", hl.fg) or fallback
					end

					local chunk_accent = hl_fg("Special", "#00f5d4")
					local error_accent = hl_fg("DiagnosticError", "#ff557f")

					local indent_palette = {
						hl_fg("Function", "#7aa2f7"),
						hl_fg("Keyword", "#bb9af7"),
						hl_fg("Operator", "#7dcfff"),
						hl_fg("String", "#9ece6a"),
						hl_fg("Constant", "#e0af68"),
						hl_fg("DiagnosticWarn", "#f7768e"),
					}

					vim.api.nvim_set_hl(0, "HLChunk1", { fg = chunk_accent })
					vim.api.nvim_set_hl(0, "HLChunk2", { fg = error_accent })
					vim.api.nvim_set_hl(0, "HLLineNum1", { fg = chunk_accent, bold = true })
					for idx, color in ipairs(indent_palette) do
						vim.api.nvim_set_hl(0, "HLIndent" .. idx, { fg = color })
					end
				end,
			})
		end,
	},

	-- ─────────────────────────────────────────────
	-- ◈ 3. MINI.NVIM
	--   Curated Sub-Modules
	--   pairs: Auto-close brackets/quotes
	--   surround: Add/delete/change surrounding
	--   characters
	--   ai: Smart Treesitter textobjects
	--   cursorword: Auto-highlight word under
	--   cursor across buffer
	-- ─────────────────────────────────────────────
	{
		"echasnovski/mini.nvim",
		event = { "BufReadPost", "BufNewFile" },
		config = function()
			require("mini.pairs").setup()

			-- Surround operations (sa, sd, sr, sf, sh)
			require("mini.surround").setup()

			-- Advanced AI textobjects (vif/vaf, via/vaa, vic/vac, vio/vao, etc.)
			local ai = require("mini.ai")
			ai.setup({
				n_lines = 500,
				custom_textobjects = {
					o = ai.gen_spec.treesitter({
						a = { "@block.outer", "@conditional.outer", "@loop.outer" },
						i = { "@block.inner", "@conditional.inner", "@loop.inner" },
					}),
					f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
					c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
					t = { "<([%p%w]-)%f[^<%w][^<>]->.-</%1>", "^<.->().*()</[^/]->$" },
					d = { "%f[%d]%d+" },
					e = {
						{
							"%u[%l%d]+%f[^%l%d]",
							"%f[%S][%l%d]+%f[^%l%d]",
							"%f[%P][%l%d]+%f[^%l%d]",
							"^[%l%d]+%f[^%l%d]",
						},
						"^().*()$",
					},
					u = ai.gen_spec.function_call(),
					U = ai.gen_spec.function_call({ name_pattern = "[%w_]" }),
				},
			})

			-- Auto-highlight word under cursor
			require("mini.cursorword").setup({ delay = 150 })

			-- Theme-aware cursorword highlighting
			local function set_cursorword_hl()
				vim.api.nvim_set_hl(0, "MiniCursorword", { link = "LspReferenceText" })
				vim.api.nvim_set_hl(0, "MiniCursorwordCurrent", { link = "LspReferenceText" })
			end
			set_cursorword_hl()
			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("MiniCursorwordThemeSync", { clear = true }),
				callback = set_cursorword_hl,
			})
		end,
		init = function()
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("MiniCursorwordDisable", { clear = true }),
				pattern = { "snacks_dashboard", "neo-tree", "help", "lazy", "mason", "trouble", "oil" },
				callback = function(data)
					vim.b[data.buf].minicursorword_disable = true
				end,
			})
		end,
	},

	-- ─────────────────────────────────────────────
	-- ◈ 4. HIGHLIGHT-UNDO
	--   Flash Changed Text on Undo/Redo
	-- ─────────────────────────────────────────────
	{
		"tzachar/highlight-undo.nvim",
		-- event = { "BufReadPost", "BufNewFile" },
		opts = {
			hlgroup = "HighlightUndo",
			duration = 300,
			pattern = { "*" },
			ignored_filetypes = { "neo-tree", "fugitive", "mason", "lazy", "oil", "snacks_dashboard" },
		},
	},

	-- ─────────────────────────────────────────────
	-- ◈ 5. SNACKS DASHBOARD
	--   Startup Screen
	--   ATOMIC ASCII header + quick actions +
	--   startup time footer.
	--   NOTE: Extends snacks.nvim opts from
	--   search.lua via lazy.nvim merge.
	-- ─────────────────────────────────────────────
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		opts = {
			words = { enabled = true },
			dashboard = {
				width = 60,
				row = nil,
				col = nil,
				pane_gap = 4,
				autokeys = "1234567890abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ",
				preset = {
					pick = nil,
					keys = {
						{
							icon = " ",
							key = "f",
							desc = "Find File",
							action = ":lua Snacks.dashboard.pick('files')",
						},
						{ icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
						{
							icon = " ",
							key = "ft",
							desc = "Find Text",
							action = ":lua Snacks.dashboard.pick('grep')",
						},
						{
							icon = " ",
							key = "r",
							desc = "Recent Files",
							action = ":lua Snacks.dashboard.pick('oldfiles')",
						},
						{
							icon = " ",
							key = "c",
							desc = "Config",
							action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})",
						},
						{ icon = " ", key = "s", desc = "Restore Session", section = "session" },
						{
							icon = "󰒲 ",
							key = "L",
							desc = "Lazy",
							action = ":Lazy",
							enabled = package.loaded.lazy ~= nil,
						},
						{ icon = " ", key = "q", desc = "Quit", action = ":qa" },
					},
					header = [[
 █████╗ ████████╗ ██████╗ ███╗   ███╗██╗ ██████╗            
██╔══██╗╚══██╔══╝██╔═══██╗████╗ ████║██║██╔════╝            
███████║   ██║   ██║   ██║██╔████╔██║██║██║                 
██╔══██║   ██║   ██║   ██║██║╚██╔╝██║██║██║                 
██║  ██║   ██║   ╚██████╔╝██║ ╚═╝ ██║██║╚██████╗██╗██╗██╗██╗
╚═╝  ╚═╝   ╚═╝    ╚═════╝ ╚═╝     ╚═╝╚═╝ ╚═════╝╚═╝╚═╝╚═╝╚═╝]],
				},
				formats = {
					icon = function(item)
						if item.file and item.icon == "file" or item.icon == "directory" then
							return Snacks.dashboard.icon(item.file, item.icon)
						end
						return { item.icon, width = 2, hl = "icon" }
					end,
					footer = { "%s", align = "center" },
					header = { "%s", align = "center" },
					file = function(item, ctx)
						local fname = vim.fn.fnamemodify(item.file, ":~")
						fname = ctx.width and #fname > ctx.width and vim.fn.pathshorten(fname) or fname
						if #fname > ctx.width then
							local dir = vim.fn.fnamemodify(fname, ":h")
							local file = vim.fn.fnamemodify(fname, ":t")
							if dir and file then
								file = file:sub(-(ctx.width - #dir - 2))
								fname = dir .. "/…" .. file
							end
						end
						local dir, file = fname:match("^(.*)/(.+)$")
						return dir and { { dir .. "/", hl = "dir" }, { file, hl = "file" } }
							or { { fname, hl = "file" } }
					end,
				},
				sections = {
					{ section = "header" },
					{ section = "keys", gap = 1, padding = 1 },
					{ section = "startup" },
				},
			},
			notifier = { enabled = true },
			input = { enabled = false }, -- kept false since dressing.nvim handles this
		},
	},

	-- ─────────────────────────────────────────────
	-- ◈ 6. DROPBAR.NVIM
	--   Breadcrumb Navigation Bar
	--   File > Module > Class > Function at the top
	--   of each window.
	-- ─────────────────────────────────────────────
	{
		"Bekaboo/dropbar.nvim",
		event = { "BufReadPost", "BufNewFile" },
		opts = {
			bar = {
				enable = function(buf, win, _)
					if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_win_is_valid(win) then
						return false
					end
					-- Never attach winbar breadcrumbs to terminals or special non-file buffers
					local bt = vim.bo[buf].buftype
					local ft = vim.bo[buf].filetype
					if bt == "terminal" or bt == "nofile" or bt == "prompt" or ft == "snacks_terminal" or ft == "help" then
						return false
					end
					return true
				end,
				sources = function(buf, _)
					local sources = require("dropbar.sources")
					local utils = require("dropbar.utils")
					if vim.bo[buf].ft == "markdown" then
						return { sources.markdown }
					end
					return {
						sources.path,
						utils.source.fallback({
							sources.lsp,
							sources.treesitter,
						}),
					}
				end,
			},
		},
	},

	-- ─────────────────────────────────────────────
	-- ◈ 7. BUFFERLINE
	--   Tab Bar with Slant Separators
	--   LSP diagnostics per tab, Neo-tree offset,
	--   safe buffer close.
	-- ─────────────────────────────────────────────
	{
		"akinsho/bufferline.nvim",
		version = "*",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		event = "VeryLazy",
		opts = {
			options = {
				mode = "buffers",
				separator_style = "slant",
				diagnostics = "nvim_lsp",
				diagnostics_indicator = function(count, level)
					local icon = level:match("error") and " " or " "
					return " " .. icon .. count
				end,
				always_show_bufferline = false,
				show_buffer_close_icons = true,
				show_close_icon = false,
				color_icons = true,

				-- Safe buffer close via Snacks
				close_command = function(n)
					Snacks.bufdelete(n)
				end,
				right_mouse_command = function(n)
					Snacks.bufdelete(n)
				end,

				themable = true,

				-- Offset the tab bar when Neo-tree sidebar is open (seamless, no || separator)
				offsets = {
					{
						filetype = "neo-tree",
						text = "󰉓 Explorer",
						text_align = "left",
						highlight = "BufferLineOffset",
						separator = "│",
					},
				},
			},
		},
		-- Keymaps (e.g. <Tab>/<S-Tab> cycle, <leader>bP pin, <leader>br close right)
		-- will be registered during the central keymaps phase.
	},

	-- ─────────────────────────────────────────────
	-- ◈ 8. NVIM-HIGHLIGHT-COLORS
	--   Inline Color Previews
	--   Shows colored ■ squares next to hex, RGB,
	--   HSL, CSS, Tailwind values.
	-- ─────────────────────────────────────────────
	{
		"brenoprata10/nvim-highlight-colors",
		event = { "BufReadPost", "BufNewFile" },
		opts = {
			render = "virtual",
			virtual_symbol = "■",
			virtual_symbol_position = "inline",
			enable_named_colors = false,
			enable_hex = true,
			enable_rgb = true,
			enable_hsl = true,
			enable_css = true,
			enable_tailwind = true,
		},
	},

```

---

## 🔍 Detailed Component Analysis

### 1. Slanted Buffer Tabs (`bufferline.nvim`, `Lines 712-755`)

**Source:** `lua/plugins/ui.lua (Lines 712-755)`

```lua {linenos=true, linenostart=712}
	{
		"akinsho/bufferline.nvim",
		version = "*",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		event = "VeryLazy",
		opts = {
			options = {
				mode = "buffers",
				separator_style = "slant",
				diagnostics = "nvim_lsp",
				diagnostics_indicator = function(count, level)
					local icon = level:match("error") and " " or " "
					return " " .. icon .. count
				end,
				always_show_bufferline = false,
				show_buffer_close_icons = true,
				show_close_icon = false,
				color_icons = true,

				-- Safe buffer close via Snacks
				close_command = function(n)
					Snacks.bufdelete(n)
				end,
				right_mouse_command = function(n)
					Snacks.bufdelete(n)
				end,

				themable = true,

				-- Offset the tab bar when Neo-tree sidebar is open (seamless, no || separator)
				offsets = {
					{
						filetype = "neo-tree",
						text = "󰉓 Explorer",
						text_align = "left",
						highlight = "BufferLineOffset",
						separator = "│",
					},
				},
			},
		},
		-- Keymaps (e.g. <Tab>/<S-Tab> cycle, <leader>bP pin, <leader>br close right)
		-- will be registered during the central keymaps phase.
	},
```

#### Why it matters:
- **`separator_style = "slant"`**: Gives open buffers diagonal slant separators while keeping `always_show_bufferline = false` so a single-file view stays distraction-free.
- **Neo-tree Offset (`Lines 742-750`)**: When Neo-tree is open on the left, Bufferline renders an offset header titled `󰉓 Explorer` styled with `BufferLineOffset`.
- **`Snacks.bufdelete` Integration (`Lines 732-737`)**: Closing tabs via Bufferline clicks or `<leader>bd` / `<leader>bx` delegates to `Snacks.bufdelete(n)` so window splits never collapse.

---

### 2. Animated Scope Guides (`hlchunk.nvim`, `Lines 365-475`)

- **Scope Tracing**: Draws animated Tree-sitter scope brackets (`┏`, `┃`, `┗`, `━`) over `duration = 350` ms with `delay = 80` ms, automatically highlighting broken scopes in `DiagnosticError` (`error_sign = true`).
- **Passive Indent Lines**: Thin vertical rules (`│`) pulled from `LineNr` with `ahead_lines = 12`, disabled on `snacks_dashboard`, `neo-tree`, `help`, `lazy`, `mason`, `trouble`, and `oil`.
- **Dynamic Color Sync (`HLChunkDynamicColors`, `Lines 446-473`)**: Updates `HLChunk1`, `HLChunk2`, `HLLineNum1`, and `HLIndent1..6` automatically whenever `:colorscheme` changes.

---

### 3. Clickable Winbar Breadcrumbs (`dropbar.nvim`, `Lines 671-704`)

- Attaches a clickable winbar hierarchy (`path` + `lsp` / `treesitter` fallback, or `markdown` headings for Markdown buffers).
- Explicitly disabled on `terminal`, `nofile`, `prompt`, `snacks_terminal`, and `help` buffers (`Lines 681-685`).

---

### 4. High-Speed Startup Dashboard (`snacks.dashboard`, `Lines 571-663`)

When launching Neovim without file arguments, `snacks.dashboard` presents the `"ATOMIC"` ASCII banner and 8 instant action keys (`Lines 585-620`):
- `f` — Find File (`Snacks.dashboard.pick('files')`)
- `n` — New File (`:ene | startinsert`)
- `ft` — Find Text (`Snacks.dashboard.pick('grep')`)
- `r` — Recent Files (`Snacks.dashboard.pick('oldfiles')`)
- `c` — Config (`Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})`)
- `s` — Restore Session (`section = "session"`)
- `L` — Lazy Plugin Manager (`:Lazy`)
- `q` — Quit (`:qa`)

---

### 5. Essential Micro-Utilities (`mini.nvim`, `Lines 487-546`)

| Module | Configuration | Purpose |
| :--- | :--- | :--- |
| `mini.pairs` | Default setup | Auto-closes brackets, quotes, and backticks |
| `mini.surround` | Default setup (`sa`, `sd`, `sr`, `sf`, `sh`) | Manipulates surrounding delimiters |
| `mini.ai` | `n_lines = 500`, Tree-sitter `o`/`f`/`c`, tags `t`, digits `d`, subwords `e`, calls `u`/`U` | Enhanced textobjects across functions, classes, blocks, and calls |
| `mini.cursorword` | `delay = 150`, linked to `LspReferenceText`, disabled on UI buffers | Highlights matching words under cursor dynamically |
