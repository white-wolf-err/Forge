---
weight: 230
title: "The 5-Style Lualine Engine"
description: "Runtime-switchable :LLStyle 1..5 statuslines persisted to disk, wrapped with transparent b/c sections via lualine-transparent.lua."
icon: "linear_scale"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

The statusline in Atomic Neovim v2 is powered by a multi-style **Lualine** architecture inside **`lua/plugins/ui.lua` (Lines 779–1307)** paired with **`lua/plugins/lualine-transparent.lua` (21 lines)**. Rather than locking you into one static bar, you can switch between **5 distinct visual aesthetics** at runtime without restarting Neovim, while your active selection persists to `~/.local/state/nvim/lualine_style.txt`.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/ui.lua` (Lines 779–1307) & `lua/plugins/lualine-transparent.lua` (21 lines) | Complete 5-style Lualine engine + transparent theme wrapper |
| **Runtime Command** | `:LLStyle [1-5]`, `:Llstyle [1-5]`, `:StatuslineStyle [1-5]` (or `:llstyle [1-5]`) | Switches statusline design on the fly and saves to disk |
| **State Persistence** | `~/.local/state/nvim/lualine_style.txt` | Remembers your chosen style across restarts |
| **Component Integrations** | Gitsigns, DAP, LSP, Lazy Updates, Macro recording, Search count | Live indicators for all subsystem states |

---

## 🎨 The 5 Visual Styles

| Style | Name | Separators | Aesthetic Description |
| :--- | :--- | :--- | :--- |
| **Style 1** | **Classic Powerline Arrows** | `` / `` (`` / ``) | Classic Powerline triangular arrows. High visual momentum. |
| **Style 2** | **Rounded Bubbles / Modern Pills** | `` / `` | Floating rounded capsule ends (`mode` and `location`/`clock` pills). |
| **Style 3** | **Slanted Diagonal** | `` / `` (`` / ``) | Slanted diagonal cuts across sections. Sleek and architectural. |
| **Style 4** | **Block Badges** | `` / `` per component | Individual colored pill capsules for mode, filename, branch, diff, diagnostics, LSP, cwd, location, and clock. |
| **Style 5** | **Minimalist Pro** | `│` | Quiet thin vertical rules, 1-letter mode indicator (`str:sub(1, 1)`), high density. |

---

## 🪟 Transparent Middle Sections (`lua/plugins/lualine-transparent.lua`)

To let the terminal background show cleanly through the middle of the statusline while keeping mode pills and position badges saturated, `lua/plugins/lualine-transparent.lua` injects a dynamic theme function into `opts.options.theme`:

**Source:** `lua/plugins/lualine-transparent.lua`

```lua {linenos=true}
-- Let the status line show the terminal background, like the rest of the
-- editor. Lualine's auto theme paints its middle sections a solid colour, so
-- they are cleared on each theme it builds, which it does again on every
-- colorscheme change. The mode and position sections keep their colours.
return {
	"nvim-lualine/lualine.nvim",
	opts = function(_, opts)
		opts.options = opts.options or {}
		opts.options.theme = function()
			local theme = require("lualine.utils.loader").load_theme("auto")
			for _, mode in pairs(theme) do
				for _, section in ipairs({ "b", "c" }) do
					if mode[section] then
						mode[section].bg = "None"
					end
				end
			end
			return theme
		end
	end,
}
```

### How It Integrates with `ui.lua`:
1. `lualine-transparent.lua` sets `opts.options.theme` to a function that calls `require("lualine.utils.loader").load_theme("auto")` on every colorscheme refresh.
2. It clears `bg = "None"` exclusively on sections **`b`** and **`c`** across all editor modes (`normal`, `insert`, `visual`, `replace`, `command`).
3. Inside `lua/plugins/ui.lua` (line 808), `local theme_opt = (opts and opts.options and opts.options.theme) or "auto"` preserves that wrapper so all 5 switchable styles inherit transparent middle sections automatically!

---

## 💻 Complete Source Code: Lualine Engine (`ui.lua` Lines 779–1307)

**Source:** `lua/plugins/ui.lua (Lines 779-1307)`

```lua {linenos=true, linenostart=779}
	-- ─────────────────────────────────────────────
	-- ◈ 9. LUALINE
	--   Multi-Style Statusline Engine
	--   5 switchable styles via statusline_style
	--   variable (1-5), persisted in
	--   ~/.local/state/nvim/lualine_style.txt, or
	--   at runtime via :llstyle 1..5 / :LLStyle 1..5.
	--   Style 1: Classic Powerline Arrows ( )
	--   Style 2: Rounded Bubbles / Modern Pills ( )
	--   Style 3: Slanted / Diagonal Angle ( )
	--   Style 4: Block Badges / Multi-Color Pills ( )
	--   Style 5: Clean Minimalist Pro (│ thin lines)
	-- ─────────────────────────────────────────────
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		event = "VeryLazy",
		init = function()
			vim.g.lualine_laststatus = vim.o.laststatus
			if vim.fn.argc(-1) > 0 then
				vim.o.statusline = " "
			else
				vim.o.laststatus = 0
			end
		end,
		config = function(_, opts)
			vim.o.laststatus = vim.g.lualine_laststatus

			-- Preserve theme wrapper injected by lualine-transparent.lua (if present)
			local theme_opt = (opts and opts.options and opts.options.theme) or "auto"

			-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
			--  STATUSLINE STYLE: Default (1..5), persisted in lualine_style.txt
			--    1 = Classic Powerline Arrows ( )
			--    2 = Rounded Bubbles / Modern Pills ( )
			--    3 = Slanted / Diagonal Angle ( )
			--    4 = Block Badges / Multi-Color Pills ( )
			--    5 = Clean Minimalist Pro (│ thin lines)
			-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
			local default_style = 1
			local style_cache_file = vim.fn.stdpath("state") .. "/lualine_style.txt"

			local function save_style(n)
				vim.fn.mkdir(vim.fn.stdpath("state"), "p")
				vim.fn.writefile({ tostring(n) }, style_cache_file)
			end

			-- ── Shared Components (used across styles) ────
			local macro_component = {
				function()
					return "󰑋 " .. vim.fn.reg_recording()
				end,
				cond = function()
					return vim.fn.reg_recording() ~= ""
				end,
				color = { fg = "#ff6666" },
			}

			local search_component = {
				function()
					local ok, sc = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 500 })
					if ok and sc.total and sc.total > 0 then
						return string.format(" 󰍉 %d/%d", sc.current, sc.total)
					end
					return ""
				end,
				cond = function()
					return vim.v.hlsearch == 1
				end,
			}

			local lsp_component = {
				function()
					local clients = vim.lsp.get_clients({ bufnr = 0 })
					if #clients == 0 then
						return ""
					end
					local names = {}
					for _, client in ipairs(clients) do
						if client.name ~= "null-ls" and client.name ~= "copilot" then
							table.insert(names, client.name)
						end
					end
					if #names == 0 then
						return ""
					end
					return " " .. table.concat(names, " ~ ")
				end,
			}

			local dap_component = {
				function()
					return " " .. require("dap").status()
				end,
				cond = function()
					return package.loaded["dap"] and require("dap").status() ~= ""
				end,
				color = { fg = "#ff9e64" },
			}

			local lazy_component = {
				require("lazy.status").updates,
				cond = require("lazy.status").has_updates,
				color = { fg = "#7aa2f7" },
			}

			local diff_component = {
				"diff",
				symbols = { added = " ", modified = " ", removed = " " },
				source = function()
					local gs = vim.b.gitsigns_status_dict
					if gs then
						return { added = gs.added, modified = gs.changed, removed = gs.removed }
					end
				end,
			}

			local diagnostics_component = {
				"diagnostics",
				symbols = { error = " ", warn = " ", info = " ", hint = " " },
			}

			local encoding_component = {
				"encoding",
				fmt = string.upper,
				cond = function()
					return vim.opt.fileencoding:get() ~= "utf-8"
				end,
			}

			local fileformat_component = {
				"fileformat",
				cond = function()
					return vim.bo.fileformat ~= "unix"
				end,
			}

			local clock_component = {
				function()
					return " " .. os.date("%R")
				end,
			}

			-- ─────────────────────────────────────────────
			-- ◈ STYLE 1: Classic Powerline Arrows ( )
			-- ─────────────────────────────────────────────
			local function style_nvchad_arrow()
				return {
					options = {
						theme = theme_opt,
						globalstatus = true,
						section_separators = { left = "", right = "" },
						component_separators = { left = "", right = "" },
						disabled_filetypes = { statusline = { "snacks_dashboard" } },
					},
					sections = {
						lualine_a = {
							{ "mode", icon = "" },
						},
						lualine_b = {
							{ "branch", icon = "" },
							diff_component,
						},
						lualine_c = {
							{ "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
							{
								"filename",
								path = 1,
								symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[No Name]" },
							},
							diagnostics_component,
						},
						lualine_x = {
							macro_component,
							search_component,
							lsp_component,
							dap_component,
							lazy_component,
						},
						lualine_y = {
							encoding_component,
							fileformat_component,
							{
								"filetype",
								colored = true,
								icon_only = false,
								icon = { align = "left" },
							},
							{ "progress", separator = " ", padding = { left = 1, right = 0 } },
							{ "location", padding = { left = 0, right = 1 } },
						},
						lualine_z = {
							clock_component,
						},
					},
					extensions = { "lazy", "mason", "trouble", "oil", "neo-tree" },
				}
			end

			-- ─────────────────────────────────────────────
			-- ◈ STYLE 2: Rounded Bubbles / Modern Pills ( )
			-- ─────────────────────────────────────────────
			local function style_bubbles()
				return {
					options = {
						theme = theme_opt,
						globalstatus = true,
						component_separators = "",
						section_separators = { left = "", right = "" },
						disabled_filetypes = { statusline = { "snacks_dashboard" } },
					},
					sections = {
						lualine_a = {
							{ "mode", separator = { left = "", right = "" }, icon = "" },
						},
						lualine_b = {
							{ "branch", icon = "" },
							diff_component,
							diagnostics_component,
						},
						lualine_c = {
							{ "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
							{
								"filename",
								path = 1,
								symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[No Name]" },
							},
							macro_component,
							search_component,
						},
						lualine_x = {
							dap_component,
							lazy_component,
							lsp_component,
							encoding_component,
							fileformat_component,
						},
						lualine_y = {
							{ "filetype", colored = true, icon_only = false, icon = { align = "left" } },
							{ "progress" },
						},
						lualine_z = {
							{ "location", separator = { left = "" }, left_padding = 2 },
							{
								function()
									return " " .. os.date("%R")
								end,
								separator = { right = "" },
								right_padding = 2,
							},
						},
					},
					extensions = { "lazy", "mason", "trouble", "oil", "neo-tree" },
				}
			end

			-- ─────────────────────────────────────────────
			-- ◈ STYLE 3: Slanted / Diagonal Angle ( )
			-- ─────────────────────────────────────────────
			local function style_slanted()
				return {
					options = {
						theme = theme_opt,
						globalstatus = true,
						section_separators = { left = "", right = "" },
						component_separators = { left = "", right = "" },
						disabled_filetypes = { statusline = { "snacks_dashboard" } },
					},
					sections = {
						lualine_a = {
							{ "mode", icon = "" },
						},
						lualine_b = {
							{ "branch", icon = "" },
							diff_component,
						},
						lualine_c = {
							{ "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
							{
								"filename",
								path = 1,
								symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[No Name]" },
							},
							diagnostics_component,
						},
						lualine_x = {
							macro_component,
							search_component,
							lsp_component,
							dap_component,
							lazy_component,
						},
						lualine_y = {
							encoding_component,
							fileformat_component,
							{ "filetype", colored = true, icon_only = false, icon = { align = "left" } },
							{ "progress" },
							{ "location" },
						},
						lualine_z = {
							clock_component,
						},
					},
					extensions = { "lazy", "mason", "trouble", "oil", "neo-tree" },
				}
			end

			-- ─────────────────────────────────────────────
			-- ◈ STYLE 4: Block Badges / Multi-Color Pills ( )
			-- ─────────────────────────────────────────────
			local function style_block_badges()
				return {
					options = {
						theme = theme_opt,
						globalstatus = true,
						section_separators = { left = "", right = "" },
						component_separators = "",
						disabled_filetypes = { statusline = { "snacks_dashboard" } },
					},
					sections = {
						lualine_a = {
							{ "mode", separator = { left = "", right = "" }, icon = "" },
						},
						lualine_b = {
							{
								"filename",
								path = 0,
								symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[No Name]" },
								separator = { left = "", right = "" },
								color = { bg = "#e06c75", fg = "#1e222a", gui = "bold" },
							},
						},
						lualine_c = {
							{ "branch", icon = "", separator = { left = "", right = "" } },
							{
								"diff",
								symbols = { added = " ", modified = " ", removed = " " },
								source = function()
									local gs = vim.b.gitsigns_status_dict
									if gs then
										return { added = gs.added, modified = gs.changed, removed = gs.removed }
									end
								end,
								separator = { left = "", right = "" },
							},
							{
								"diagnostics",
								symbols = { error = " ", warn = " ", info = " ", hint = " " },
								separator = { left = "", right = "" },
							},
							macro_component,
							search_component,
						},
						lualine_x = {
							dap_component,
							lazy_component,
							{
								function()
									local clients = vim.lsp.get_clients({ bufnr = 0 })
									if #clients == 0 then
										return ""
									end
									local names = {}
									for _, c in ipairs(clients) do
										if c.name ~= "null-ls" and c.name ~= "copilot" then
											table.insert(names, c.name)
										end
									end
									if #names == 0 then
										return ""
									end
									return "󰒋 " .. table.concat(names, " ~ ")
								end,
								separator = { left = "", right = "" },
								color = { bg = "#98c379", fg = "#1e222a", gui = "bold" },
							},
							{
								function()
									return " " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
								end,
								separator = { left = "", right = "" },
								color = { bg = "#e5c07b", fg = "#1e222a", gui = "bold" },
							},
						},
						lualine_y = {
							{ "location", separator = { left = "", right = "" } },
						},
						lualine_z = {
							{
								function()
									return " " .. os.date("%R")
								end,
								separator = { left = "", right = "" },
							},
						},
					},
					extensions = { "lazy", "mason", "trouble", "oil", "neo-tree" },
				}
			end

			-- ─────────────────────────────────────────────
			-- ◈ STYLE 5: Clean Minimalist Pro (│ thin lines)
			-- ─────────────────────────────────────────────
			local function style_minimal_pro()
				return {
					options = {
						theme = theme_opt,
						globalstatus = true,
						section_separators = "",
						component_separators = { left = "│", right = "│" },
						disabled_filetypes = { statusline = { "snacks_dashboard" } },
					},
					sections = {
						lualine_a = {
							{
								"mode",
								fmt = function(str)
									return str:sub(1, 1)
								end,
							},
						},
						lualine_b = {
							{ "branch", icon = "" },
						},
						lualine_c = {
							{ "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
							{
								"filename",
								path = 0,
								symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[No Name]" },
							},
							diff_component,
							diagnostics_component,
							macro_component,
							search_component,
						},
						lualine_x = {
							dap_component,
							lazy_component,
							lsp_component,
							encoding_component,
							fileformat_component,
							{ "filetype", colored = true, icon_only = false, icon = { align = "left" } },
						},
						lualine_y = {
							{ "progress" },
							{ "location" },
						},
						lualine_z = {
							clock_component,
						},
					},
					extensions = { "lazy", "mason", "trouble", "oil", "neo-tree" },
				}
			end

			-- ── Style Registry ───────────────────────
			local styles = {
				[1] = style_nvchad_arrow,
				[2] = style_bubbles,
				[3] = style_slanted,
				[4] = style_block_badges,
				[5] = style_minimal_pro,
			}

			local function get_saved_style()
				if vim.fn.filereadable(style_cache_file) == 1 then
					local lines = vim.fn.readfile(style_cache_file)
					local n = lines and tonumber(vim.trim(lines[1] or ""))
					if n and styles[n] then
						return n
					end
				end
				return nil
			end

			local function get_active_style()
				local n = vim.g.statusline_style or get_saved_style() or default_style
				return (styles[n] and n) or 1
			end

			-- Apply lualine with the chosen style
			local active_n = get_active_style()
			vim.g.statusline_style = active_n
			require("lualine").setup(styles[active_n]())
			require("lualine").refresh({ force = true })

			-- ── Commands to switch styles on the fly: :llstyle [1-5] or :LLStyle [1-5] ────
			local function apply_style_command(cmd)
				local n = tonumber(cmd.args)
				if n and styles[n] then
					vim.g.statusline_style = n
					save_style(n)
					require("lualine").setup(styles[n]())
					require("lualine").refresh({ force = true })
					vim.cmd("redrawstatus")
					local names = {
						[1] = "Classic Powerline Arrows",
						[2] = "Rounded Bubbles",
						[3] = "Slanted Diagonal",
						[4] = "Block Badges",
						[5] = "Minimalist Pro",
					}
					vim.notify("Statusline → Style " .. n .. ": " .. (names[n] or ""), vim.log.levels.INFO)
				else
					vim.notify(
						"Usage: :llstyle [1-5] (or :LLStyle [1-5])\n  1=Powerline Arrow  2=Bubbles  3=Slanted  4=Block Badges  5=Minimal Pro",
						vim.log.levels.INFO
					)
				end
			end

			local cmd_opts = {
				nargs = "?",
				complete = function()
					return { "1", "2", "3", "4", "5" }
				end,
				desc = "Switch statusline style (1=Arrow, 2=Bubbles, 3=Slanted, 4=Badges, 5=Minimal)",
			}

			vim.api.nvim_create_user_command("LLStyle", apply_style_command, cmd_opts)
			vim.api.nvim_create_user_command("Llstyle", apply_style_command, cmd_opts)
			vim.api.nvim_create_user_command("StatuslineStyle", apply_style_command, cmd_opts)
			vim.cmd(
				[[cnoreabbrev <expr> llstyle (getcmdtype() == ":" && getcmdline() =~ "^llstyle") ? "LLStyle" : "llstyle"]]
			)
		end,
	},
}
```

---

## 🔍 Detailed Component Breakdown

### 1. Macro Recording Indicator (`Lines 827-835`)

**Source:** `lua/plugins/ui.lua (Lines 827-835)`

```lua {linenos=true, linenostart=827}
			local macro_component = {
				function()
					return "󰑋 " .. vim.fn.reg_recording()
				end,
				cond = function()
					return vim.fn.reg_recording() ~= ""
				end,
				color = { fg = "#ff6666" },
			}
```
Displays a bright `󰑋 <reg>` badge whenever `vim.fn.reg_recording() ~= ""`.

---

### 2. Live Search Result Counter (`Lines 837-848`)

**Source:** `lua/plugins/ui.lua (Lines 837-848)`

```lua {linenos=true, linenostart=837}
			local search_component = {
				function()
					local ok, sc = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 500 })
					if ok and sc.total and sc.total > 0 then
						return string.format(" 󰍉 %d/%d", sc.current, sc.total)
					end
					return ""
				end,
				cond = function()
					return vim.v.hlsearch == 1
				end,
			}
```
Uses `pcall(vim.fn.searchcount, { maxcount = 999, timeout = 500 })` when `vim.v.hlsearch == 1` to show `󰍉 current/total`.

---

### 3. Live LSP Client List (`Lines 850-867`)

**Source:** `lua/plugins/ui.lua (Lines 850-867)`

```lua {linenos=true, linenostart=850}
			local lsp_component = {
				function()
					local clients = vim.lsp.get_clients({ bufnr = 0 })
					if #clients == 0 then
						return ""
					end
					local names = {}
					for _, client in ipairs(clients) do
						if client.name ~= "null-ls" and client.name ~= "copilot" then
							table.insert(names, client.name)
						end
					end
					if #names == 0 then
						return ""
					end
					return " " .. table.concat(names, " ~ ")
				end,
			}
```
Queries `vim.lsp.get_clients({ bufnr = 0 })`, filters out `null-ls` and `copilot`, and joins attached clients with ` ~ ` (e.g. ` lua_ls ~ ruff`).

---

### 4. Integrated DAP, Lazy & Diff Components (`Lines 869-899`)

- **DAP Status (`Lines 869-877`)**: Shows active `require("dap").status()` when a debugging session is running.
- **Lazy Updates (`Lines 879-883`)**: Shows pending plugin updates via `require("lazy.status")`.
- **Gitsigns Diff (`Lines 885-894`)**: Reads `vim.b.gitsigns_status_dict` for added/modified/removed line counts without spawning extra `git` processes.

---

### 5. Style Persistence & Runtime Switching (`Lines 1235-1305`)

**Source:** `lua/plugins/ui.lua (Lines 1236-1289)`

```lua {linenos=true, linenostart=1236}
			local styles = {
				[1] = style_nvchad_arrow,
				[2] = style_bubbles,
				[3] = style_slanted,
				[4] = style_block_badges,
				[5] = style_minimal_pro,
			}

			local function get_saved_style()
				if vim.fn.filereadable(style_cache_file) == 1 then
					local lines = vim.fn.readfile(style_cache_file)
					local n = lines and tonumber(vim.trim(lines[1] or ""))
					if n and styles[n] then
						return n
					end
				end
				return nil
			end

			local function get_active_style()
				local n = vim.g.statusline_style or get_saved_style() or default_style
				return (styles[n] and n) or 1
			end

			-- Apply lualine with the chosen style
			local active_n = get_active_style()
			vim.g.statusline_style = active_n
			require("lualine").setup(styles[active_n]())
			require("lualine").refresh({ force = true })

			-- ── Commands to switch styles on the fly: :llstyle [1-5] or :LLStyle [1-5] ────
			local function apply_style_command(cmd)
				local n = tonumber(cmd.args)
				if n and styles[n] then
					vim.g.statusline_style = n
					save_style(n)
					require("lualine").setup(styles[n]())
					require("lualine").refresh({ force = true })
					vim.cmd("redrawstatus")
					local names = {
						[1] = "Classic Powerline Arrows",
						[2] = "Rounded Bubbles",
						[3] = "Slanted Diagonal",
						[4] = "Block Badges",
						[5] = "Minimalist Pro",
					}
					vim.notify("Statusline → Style " .. n .. ": " .. (names[n] or ""), vim.log.levels.INFO)
				else
					vim.notify(
						"Usage: :llstyle [1-5] (or :LLStyle [1-5])\n  1=Powerline Arrow  2=Bubbles  3=Slanted  4=Block Badges  5=Minimal Pro",
						vim.log.levels.INFO
					)
				end
			end
```

- On startup, `get_active_style()` checks `vim.g.statusline_style`, then reads `~/.local/state/nvim/lualine_style.txt`, falling back to `default_style` (`1`).
- Running `:LLStyle 1..5` (or lowercase `:llstyle 1..5` via `cnoreabbrev`, `:Llstyle`, `:StatuslineStyle`) saves the choice, re-runs `lualine.setup(styles[n]())`, forces a refresh, and redraws immediately.

---

## ⌨️ Switching Styles at Runtime

```vim
" Switch to Style 1 (Classic Powerline Arrows)
:LLStyle 1

" Switch to Style 2 (Rounded Bubbles / Pills)
:LLStyle 2

" Switch to Style 3 (Slanted Diagonal Angle)
:LLStyle 3

" Switch to Style 4 (Block Badges)
:LLStyle 4

" Switch to Style 5 (Clean Minimalist Pro)
:LLStyle 5
```
