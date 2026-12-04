-- lua/plugins/ui.lua
-- Complete Visual UI: devicons, indent guides, mini modules, highlight-undo,
-- dashboard, breadcrumbs, statusline, bufferline, color previews,
-- and NvChad-style global theme overrides.

-- ─────────────────────────────────────────────
-- ◈ GLOBAL NvChad-STYLE THEME ENGINE
--   Dynamically derives darker/lighter shades
--   from the active colorscheme
--   and applies NvChad's signature "depth
--   effect" to all floating UI.
--   Re-applies automatically on every
--   :colorscheme change.
-- ─────────────────────────────────────────────

local function hex_to_rgb(hex)
	hex = hex:gsub("#", "")
	return tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
end

local function rgb_to_hex(r, g, b)
	return string.format("#%02x%02x%02x", math.floor(r), math.floor(g), math.floor(b))
end

local function darken(hex, factor)
	local r, g, b = hex_to_rgb(hex)
	return rgb_to_hex(r * factor, g * factor, b * factor)
end

local function lighten(hex, amount)
	local r, g, b = hex_to_rgb(hex)
	return rgb_to_hex(
		math.min(255, r + (255 - r) * amount),
		math.min(255, g + (255 - g) * amount),
		math.min(255, b + (255 - b) * amount)
	)
end

local function mix(fg_hex, bg_hex, alpha)
	local fr, fg, fb = hex_to_rgb(fg_hex)
	local br, bg_c, bb = hex_to_rgb(bg_hex)
	local a = alpha / 100
	return rgb_to_hex(fr * a + br * (1 - a), fg * a + bg_c * (1 - a), fb * a + bb * (1 - a))
end

local function get_hl_fg(name)
	local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
	return hl.fg and string.format("#%06x", hl.fg) or nil
end

local function apply_global_highlights()
	local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
	local bg = normal.bg and string.format("#%06x", normal.bg) or "#1a1b26"
	local fg = normal.fg and string.format("#%06x", normal.fg) or "#c0caf5"

	-- Core derived colors (NvChad-style palette derivation)
	local darker_bg = darken(bg, 0.82) -- Floating panels, sidebars
	local slightly_dark = darken(bg, 0.92) -- Subtle elevation (completion, popups)
	local cursor_line = lighten(bg, 0.05) -- Very subtle current line
	local line_sep = lighten(bg, 0.10) -- Window separators
	local dimmed = lighten(bg, 0.30) -- Muted text, indent markers
	local subtle_fg = lighten(bg, 0.50) -- Comments, non-essential text

	-- Diagnostic colors (from theme or fallback)
	local diag_error = get_hl_fg("DiagnosticError") or "#f38ba8"
	local diag_warn = get_hl_fg("DiagnosticWarn") or "#f9e2af"
	local diag_info = get_hl_fg("DiagnosticInfo") or "#89b4fa"
	local diag_hint = get_hl_fg("DiagnosticHint") or "#a6e3a1"

	local hl_groups = {
		-- ── Core Window Overrides ──────────────────
		NormalFloat = { bg = darker_bg },
		FloatBorder = { fg = dimmed, bg = darker_bg },
		FloatTitle = { fg = fg, bg = darker_bg, bold = true },
		WinSeparator = { fg = line_sep },
		CursorLine = { bg = cursor_line },
		CursorLineNr = { fg = fg, bold = true },
		LineNr = { fg = dimmed },
		SignColumn = { bg = "NONE" },

		-- ── Completion Menu (Pmenu) ────────────────
		Pmenu = { bg = slightly_dark },
		PmenuSel = { bg = lighten(bg, 0.15), bold = true },
		PmenuSbar = { bg = slightly_dark },
		PmenuThumb = { bg = dimmed },

		-- ── Blink.cmp Highlight Groups ─────────────
		-- The atom_colored pill effect: kind icon bg is a tinted version of kind color
		BlinkCmpMenu = { bg = slightly_dark },
		BlinkCmpMenuBorder = { fg = dimmed, bg = slightly_dark },
		BlinkCmpMenuSelection = { bg = lighten(bg, 0.15), bold = true },
		BlinkCmpDoc = { bg = darker_bg },
		BlinkCmpDocBorder = { fg = dimmed, bg = darker_bg },
		BlinkCmpSignatureHelp = { bg = darker_bg },
		BlinkCmpSignatureHelpBorder = { fg = dimmed, bg = darker_bg },

		-- Atom-colored kind icon backgrounds (tinted pills)
		BlinkCmpKindFunction = {
			fg = get_hl_fg("Function") or "#89b4fa",
			bg = mix(get_hl_fg("Function") or "#89b4fa", bg, 18),
		},
		BlinkCmpKindMethod = {
			fg = get_hl_fg("Function") or "#89b4fa",
			bg = mix(get_hl_fg("Function") or "#89b4fa", bg, 18),
		},
		BlinkCmpKindVariable = {
			fg = get_hl_fg("@variable") or "#cba6f7",
			bg = mix(get_hl_fg("@variable") or "#cba6f7", bg, 18),
		},
		BlinkCmpKindField = {
			fg = get_hl_fg("@variable.member") or "#f38ba8",
			bg = mix(get_hl_fg("@variable.member") or "#f38ba8", bg, 18),
		},
		BlinkCmpKindClass = { fg = get_hl_fg("Type") or "#f9e2af", bg = mix(get_hl_fg("Type") or "#f9e2af", bg, 18) },
		BlinkCmpKindStruct = { fg = get_hl_fg("Type") or "#f9e2af", bg = mix(get_hl_fg("Type") or "#f9e2af", bg, 18) },
		BlinkCmpKindInterface = {
			fg = get_hl_fg("Type") or "#a6e3a1",
			bg = mix(get_hl_fg("Type") or "#a6e3a1", bg, 18),
		},
		BlinkCmpKindModule = {
			fg = get_hl_fg("@module") or "#fab387",
			bg = mix(get_hl_fg("@module") or "#fab387", bg, 18),
		},
		BlinkCmpKindProperty = {
			fg = get_hl_fg("@property") or "#f38ba8",
			bg = mix(get_hl_fg("@property") or "#f38ba8", bg, 18),
		},
		BlinkCmpKindKeyword = {
			fg = get_hl_fg("Keyword") or "#cba6f7",
			bg = mix(get_hl_fg("Keyword") or "#cba6f7", bg, 18),
		},
		BlinkCmpKindSnippet = {
			fg = get_hl_fg("Special") or "#f38ba8",
			bg = mix(get_hl_fg("Special") or "#f38ba8", bg, 18),
		},
		BlinkCmpKindText = { fg = get_hl_fg("String") or "#a6e3a1", bg = mix(get_hl_fg("String") or "#a6e3a1", bg, 18) },
		BlinkCmpKindConstant = {
			fg = get_hl_fg("Constant") or "#fab387",
			bg = mix(get_hl_fg("Constant") or "#fab387", bg, 18),
		},
		BlinkCmpKindEnum = { fg = get_hl_fg("Type") or "#89b4fa", bg = mix(get_hl_fg("Type") or "#89b4fa", bg, 18) },
		BlinkCmpKindEnumMember = {
			fg = get_hl_fg("@constant") or "#cba6f7",
			bg = mix(get_hl_fg("@constant") or "#cba6f7", bg, 18),
		},
		BlinkCmpKindConstructor = {
			fg = get_hl_fg("@constructor") or "#89b4fa",
			bg = mix(get_hl_fg("@constructor") or "#89b4fa", bg, 18),
		},
		BlinkCmpKindValue = {
			fg = get_hl_fg("Number") or "#fab387",
			bg = mix(get_hl_fg("Number") or "#fab387", bg, 18),
		},
		BlinkCmpKindFile = { fg = subtle_fg, bg = mix(subtle_fg, bg, 18) },
		BlinkCmpKindFolder = { fg = subtle_fg, bg = mix(subtle_fg, bg, 18) },
		BlinkCmpKindReference = {
			fg = get_hl_fg("@markup.link") or "#89b4fa",
			bg = mix(get_hl_fg("@markup.link") or "#89b4fa", bg, 18),
		},
		BlinkCmpKindOperator = {
			fg = get_hl_fg("Operator") or "#94e2d5",
			bg = mix(get_hl_fg("Operator") or "#94e2d5", bg, 18),
		},
		BlinkCmpKindTypeParameter = {
			fg = get_hl_fg("Type") or "#f38ba8",
			bg = mix(get_hl_fg("Type") or "#f38ba8", bg, 18),
		},
		BlinkCmpKindEvent = {
			fg = get_hl_fg("Special") or "#f9e2af",
			bg = mix(get_hl_fg("Special") or "#f9e2af", bg, 18),
		},
		BlinkCmpKindUnit = { fg = get_hl_fg("Number") or "#cba6f7", bg = mix(get_hl_fg("Number") or "#cba6f7", bg, 18) },
		BlinkCmpKindColor = { fg = fg, bg = mix(fg, bg, 18) },
		BlinkCmpKindNamespace = {
			fg = get_hl_fg("@module") or "#fab387",
			bg = mix(get_hl_fg("@module") or "#fab387", bg, 18),
		},

		-- ── Diagnostic Virtual Text (subtle tinted backgrounds) ────
		DiagnosticVirtualTextError = { fg = diag_error, bg = mix(diag_error, bg, 10) },
		DiagnosticVirtualTextWarn = { fg = diag_warn, bg = mix(diag_warn, bg, 10) },
		DiagnosticVirtualTextInfo = { fg = diag_info, bg = mix(diag_info, bg, 10) },
		DiagnosticVirtualTextHint = { fg = diag_hint, bg = mix(diag_hint, bg, 10) },

		-- ── Plugin Panel Backgrounds (darker depth effect) ────
		LazyNormal = { bg = darker_bg },
		MasonNormal = { bg = darker_bg },
		WhichKeyFloat = { bg = darker_bg },
		TroubleNormal = { bg = darker_bg },

		-- ── Winbar / Breadcrumbs ───────────────────
		WinBar = { bg = "NONE" },
		WinBarNC = { bg = "NONE" },

		-- ── BufferLine (NvChad Tabufline Aesthetics) ────
		BufferLineOffset = { fg = dimmed, bg = darker_bg, bold = true },
		BufferLineOffsetSeparator = { fg = line_sep, bg = darker_bg },
		BufferLineFill = { fg = dimmed, bg = darker_bg },
		BufferLineBackground = { fg = subtle_fg, bg = darker_bg },
		BufferLineBufferSelected = { fg = fg, bg = bg, bold = true },
		BufferLineBufferVisible = { fg = subtle_fg, bg = darker_bg },
		BufferlineIndicatorSelected = { fg = diag_info, bg = bg },
		BufferlineIndicatorVisible = { fg = darker_bg, bg = darker_bg },
		BufferLineCloseButton = { fg = subtle_fg, bg = darker_bg },
		BufferLineCloseButtonVisible = { fg = subtle_fg, bg = darker_bg },
		BufferLineCloseButtonSelected = { fg = diag_error, bg = bg },
		BufferLineModified = { fg = diag_error, bg = darker_bg },
		BufferLineModifiedVisible = { fg = diag_error, bg = darker_bg },
		BufferLineModifiedSelected = { fg = diag_hint, bg = bg },
		BufferLineSeparator = { fg = darker_bg, bg = darker_bg },
		BufferLineSeparatorVisible = { fg = darker_bg, bg = darker_bg },
		BufferLineSeparatorSelected = { fg = darker_bg, bg = bg },
		BufferLineTab = { fg = subtle_fg, bg = darker_bg },
		BufferLineTabSelected = { fg = bg, bg = diag_info, bold = true },
		BufferLineTabClose = { fg = diag_error, bg = bg },
		BufferLineDuplicate = { fg = subtle_fg, bg = darker_bg },
		BufferLineDuplicateSelected = { fg = diag_error, bg = bg },
		BufferLineDuplicateVisible = { fg = diag_info, bg = darker_bg },

		-- BufferLine Diagnostics
		BufferLineError = { fg = diag_error, bg = darker_bg },
		BufferLineErrorDiagnostic = { fg = diag_error, bg = darker_bg },
		BufferLineErrorSelected = { fg = diag_error, bg = bg, bold = true },
		BufferLineErrorDiagnosticSelected = { fg = diag_error, bg = bg },
		BufferLineWarning = { fg = diag_warn, bg = darker_bg },
		BufferLineWarningDiagnostic = { fg = diag_warn, bg = darker_bg },
		BufferLineWarningSelected = { fg = diag_warn, bg = bg, bold = true },
		BufferLineWarningDiagnosticSelected = { fg = diag_warn, bg = bg },
		BufferLineInfo = { fg = diag_info, bg = darker_bg },
		BufferLineInfoDiagnostic = { fg = diag_info, bg = darker_bg },
		BufferLineInfoSelected = { fg = diag_info, bg = bg, bold = true },
		BufferLineInfoDiagnosticSelected = { fg = diag_info, bg = bg },
		BufferLineHint = { fg = diag_hint, bg = darker_bg },
		BufferLineHintDiagnostic = { fg = diag_hint, bg = darker_bg },
		BufferLineHintSelected = { fg = diag_hint, bg = bg, bold = true },
		BufferLineHintDiagnosticSelected = { fg = diag_hint, bg = bg },

		-- ── Which-Key Internals (NvChad styles these distinctly) ────
		WhichKey = { fg = diag_info },
		WhichKeySeparator = { fg = dimmed },
		WhichKeyDesc = { fg = fg },
		WhichKeyGroup = { fg = diag_hint },
		WhichKeyValue = { fg = diag_hint },

		-- ── Mason Internals (headers, buttons, sections) ────
		MasonHeader = { fg = bg, bg = diag_error, bold = true },
		MasonHighlight = { fg = diag_info },
		MasonHighlightBlock = { fg = bg, bg = diag_hint },
		MasonHighlightBlockBold = { fg = bg, bg = diag_hint, bold = true },
		MasonHeaderSecondary = { fg = bg, bg = diag_hint },
		MasonMuted = { fg = subtle_fg },
		MasonMutedBlock = { fg = subtle_fg, bg = slightly_dark },

		-- ── Lazy.nvim Internals (buttons, headers, reasons) ────
		LazyH1 = { fg = bg, bg = diag_hint, bold = true },
		LazyH2 = { fg = diag_error, bold = true, underline = true },
		LazyButton = { fg = subtle_fg, bg = slightly_dark },
		LazySpecial = { fg = diag_info },
		LazyCommit = { fg = diag_hint },
		LazyReasonPlugin = { fg = diag_error },
		LazyReasonEvent = { fg = diag_warn },
		LazyReasonKeys = { fg = get_hl_fg("@variable") or "#94e2d5" },
		LazyReasonCmd = { fg = get_hl_fg("Special") or "#fab387" },
		LazyReasonFt = { fg = get_hl_fg("@keyword") or "#cba6f7" },
		LazyProgressDone = { fg = diag_hint },

		-- ── Flash.nvim Labels ──────────────────────
		FlashLabel = { fg = bg, bg = diag_error, bold = true },
		FlashMatch = { fg = diag_info },
		FlashCurrent = { fg = diag_warn },
		FlashBackdrop = { fg = dimmed },

		-- ── LSP References (word under cursor highlights) ────
		LspReferenceText = { bg = cursor_line },
		LspReferenceRead = { bg = cursor_line },
		LspReferenceWrite = { bg = cursor_line, underline = true },

		-- ── Search / IncSearch / Folded ────────────
		Search = { fg = bg, bg = diag_warn },
		IncSearch = { fg = bg, bg = get_hl_fg("Special") or "#fab387" },
		Folded = { fg = subtle_fg, bg = slightly_dark },
		FoldColumn = { fg = dimmed, bg = "NONE" },

		-- ── Cheatsheet (NvChad Multi-Column Grid Aesthetics) ────
		NvChWindow = { bg = darker_bg },
		NvChBorder = { fg = dimmed, bg = darker_bg },
		NvChTitle = { fg = diag_info, bg = darker_bg, bold = true },
		NvChSubTitle = { fg = subtle_fg, bg = darker_bg },
		NvChGutter = { bg = darker_bg },
		NvChSection = { bg = slightly_dark },
		NvChDesc = { fg = fg, bg = slightly_dark },
		NvChKey = { fg = get_hl_fg("Special") or "#00f5d4", bg = slightly_dark, bold = true },
		NvChHeading = { fg = darker_bg, bg = diag_info, bold = true },
		NvChHeadblue = { fg = darker_bg, bg = diag_info, bold = true },
		NvChHeadred = { fg = darker_bg, bg = diag_error, bold = true },
		NvChHeadgreen = { fg = darker_bg, bg = diag_hint, bold = true },
		NvChHeadyellow = { fg = darker_bg, bg = diag_warn, bold = true },
		NvChHeadorange = { fg = darker_bg, bg = get_hl_fg("Special") or "#fab387", bold = true },
		NvChHeadpurple = { fg = darker_bg, bg = get_hl_fg("@keyword") or "#cba6f7", bold = true },
		NvChHeadcyan = { fg = darker_bg, bg = get_hl_fg("Operator") or "#94e2d5", bold = true },
		NvChHeadteal = { fg = darker_bg, bg = get_hl_fg("Type") or "#89dceb", bold = true },

		-- ── Yank Highlight (vibrant, high contrast) ────
		YankHighlight = { fg = bg, bg = get_hl_fg("Special") or "#fab387", bold = true },

		-- ── Snacks Indent & Scope (VS Code-style animated chunk) ────
		SnacksIndent = { fg = line_sep },
		SnacksIndentScope = { fg = diag_info },
		SnacksIndentChunk = { fg = get_hl_fg("Special") or "#89b4fa" },
	}

	for group, opts in pairs(hl_groups) do
		vim.api.nvim_set_hl(0, group, opts)
	end
end

return {
	-- ─────────────────────────────────────────────
	-- ◈ 0. GLOBAL THEME ENGINE
	--   Apply NvChad-style highlights on every
	--   theme
	-- ─────────────────────────────────────────────
	{
		"atomic-theme-overrides",
		virtual = true,
		lazy = false,
		priority = 900, -- After colorschemes (1000) but before other UI plugins
		init = function()
			-- Apply now and on every colorscheme change
			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("AtomicGlobalTheme", { clear = true }),
				callback = apply_global_highlights,
			})
			-- Defer initial apply to ensure colorscheme is loaded first
			vim.defer_fn(apply_global_highlights, 10)
		end,
	},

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
	--   Renders connected ┌── │ └── code brackets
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
	--   indentscope: Animated vertical scope
	--   indicator for current block
	--   cursorword: Auto-highlight word under
	--   cursor across buffer
	-- ─────────────────────────────────────────────
	{
		"echasnovski/mini.nvim",
		event = { "BufReadPost", "BufNewFile" },
		config = function()
			require("mini.pairs").setup()

			-- Surround operations — keybinds finalized in keymaps phase.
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
			vim.api.nvim_create_autocmd("ColorScheme", { callback = set_cursorword_hl })
		end,
		init = function()
			vim.api.nvim_create_autocmd("FileType", {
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
			ignored_filetypes = { "neo-tree", "fugitive", "mason", "lazy", "oil", "TelescopePrompt" },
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
	-- Snacks Dashboard: Provides the startup screen, notifications, and input UI
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		opts = {
			-- in ui.lua's Snacks opts:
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

	-- Web Devicons: Essential icon support for sidebar, tabs, and statusline
	{
		"nvim-tree/nvim-web-devicons",
		config = function()
			require("nvim-web-devicons").setup({ color_icons = true, default = true })
		end,
	},

	-- Lualine: Aesthetic, modular, and sharp statusline
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		event = "VeryLazy",
		init = function()
			vim.g.lualine_laststatus = vim.o.laststatus
			if vim.fn.argc(-1) > 0 then
				-- Set an empty statusline until lualine loads when opening a file
				vim.o.statusline = " "
			else
				-- Hide the statusline on the starter page (dashboard/alpha)
				vim.o.laststatus = 0
			end
		end,
		opts = function()
			-- Restore the global statusline setting
			vim.o.laststatus = vim.g.lualine_laststatus

			return {
				options = {
					theme = "auto",
					globalstatus = true,
					-- Using the sharp, classic Powerline arrows from your image
					section_separators = { left = "", right = "" },
					component_separators = { left = "", right = "" },
					padding = 1,
					-- Ensure Lualine doesn't randomly pop up on dashboard plugins
					disabled_filetypes = { statusline = { "dashboard", "alpha", "ministarter" } },
				},
				sections = {
					lualine_a = {
						{ "mode", icon = "" },
					},
					lualine_b = {
						{ "branch", icon = "" },
					},
					lualine_c = {
						{ "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
						{ "filename", path = 1, symbols = { modified = "  ", readonly = "  ", unnamed = "" } },
						{
							"diagnostics",
							symbols = { error = " ", warn = " ", info = " ", hint = " " },
						},
					},
					lualine_x = {
						-- Noice mode (shows macro recording message if you use Noice)
						{
							function()
								return require("noice").api.status.mode.get()
							end,
							cond = function()
								return package.loaded["noice"] and require("noice").api.status.mode.has()
							end,
							color = { fg = "#ff9e64" },
						},
						-- DAP (Debugging) Status
						{
							function()
								return "  " .. require("dap").status()
							end,
							cond = function()
								return package.loaded["dap"] and require("dap").status() ~= ""
							end,
							color = { fg = "#ff9e64" },
						},
						-- Shows pending lazy.nvim updates
						{
							require("lazy.status").updates,
							cond = require("lazy.status").has_updates,
							color = { fg = "#7aa2f7" },
						},
						-- Git Diff
						{
							"diff",
							symbols = { added = " ", modified = " ", removed = " " },
							source = function()
								local gitsigns = vim.b.gitsigns_status_dict
								if gitsigns then
									return {
										added = gitsigns.added,
										modified = gitsigns.changed,
										removed = gitsigns.removed,
									}
								end
							end,
						},
					},
					lualine_y = {
						{ "progress", separator = " ", padding = { left = 1, right = 0 } },
						{ "location", padding = { left = 0, right = 1 } },
					},
					lualine_z = {
						{
							function()
								return " " .. os.date("%R")
							end,
						},
					},
				},
				extensions = { "neo-tree", "lazy", "fzf", "mason" },
			}
		end,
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
					local icon = level:match("error") and " " or " "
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

	-- ─────────────────────────────────────────────
	-- ◈ 9. LUALINE
	--   Multi-Style Statusline Engine
	--   5 switchable styles via statusline_style
	--   variable (1-5) or
	--   at runtime via :llstyle 1..5 or :LLStyle
	--   1..5
	--   Style 1: Classic Powerline Arrows ( )
	--   [Reference Image 2]
	--   Style 2: Rounded Bubbles / Modern Pills (
	--   ) [Image 3, Row 3]
	--   Style 3: Slanted / Diagonal Angle ( )
	--   [Image 3, Rows 1-2]
	--   Style 4: Block Badges / Multi-Color Pills
	--   ( ) [Image 3, Rows 6-7]
	--   Style 5: Clean Minimalist Pro (│ thin
	--   lines) [Image 3, Rows 4-5]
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
		config = function()
			vim.o.laststatus = vim.g.lualine_laststatus

			-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
			--  STATUSLINE STYLE: Change this variable (1 to 5) to set your default:
			--    1 = Classic Powerline Arrows ( ) [Reference Image 2]
			--    2 = Rounded Bubbles / Modern Pills ( ) [Image 3, Row 3]
			--    3 = Slanted / Diagonal Angle ( ) [Image 3, Rows 1-2]
			--    4 = Block Badges / Multi-Color Pills ( ) [Image 3, Rows 6-7]
			--    5 = Clean Minimalist Pro (│ thin lines) [Image 3, Rows 4-5]
			-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
			local statusline_style = 1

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
			-- ◈ STYLE 1
			--   Classic Powerline Arrows (Reference Image
			--   2)
			--   Sharp  /  powerline arrows,  /  thin
			--   component separators.
			--   Left:  MODE   branch  diff  file 
			--   diagnostics
			--   Right: macro  search  LSP  DAP  % loc 
			--    clock
			-- ─────────────────────────────────────────────
			local function style_nvchad_arrow()
				return {
					options = {
						theme = "auto",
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
			-- ◈ STYLE 2
			--   Rounded Bubbles / Modern Pills (Image 3,
			--   Row 3)
			--   Rounded pill ends ( / ), floating island
			--   aesthetic.
			--   Left: ( MODE)  branch diff │ file
			--   diagnostics
			--   Right: LSP │ filetype │ (loc  clock)
			-- ─────────────────────────────────────────────
			local function style_bubbles()
				return {
					options = {
						theme = "auto",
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
			-- ◈ STYLE 3
			--   Slanted / Diagonal Angle (Image 3, Rows
			--   1-2)
			--   Sharp diagonal cuts ( / ) between
			--   sections,  /  dividers.
			--   Left:  MODE   branch  diff  file 
			--   diagnostics
			--   Right: macro  search  LSP  % loc  
			--   clock
			-- ─────────────────────────────────────────────
			local function style_slanted()
				return {
					options = {
						theme = "auto",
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
			-- ◈ STYLE 4
			--   Block Badges / Multi-Color Pills (Image 3,
			--   Rows 6-7)
			--   Each component is an individual pill with
			--   distinct badge colors:
			--   [MODE] [filename] [branch+diff] ... [LSP]
			--   [cwd] [loc] [clock]
			-- ─────────────────────────────────────────────
			local function style_block_badges()
				return {
					options = {
						theme = "auto",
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
			-- ◈ STYLE 5
			--   Clean Minimalist Pro (Image 3, Rows 4-5)
			--   Clean thin dividers (│), compact mode, high
			--   density.
			--   Left: MODE │ branch │ file │ diff │
			--   diagnostics
			--   Right: macro │ search │ LSP │ encoding │
			--   filetype │ loc │ clock
			-- ─────────────────────────────────────────────
			local function style_minimal_pro()
				return {
					options = {
						theme = "auto",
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

			local function get_active_style()
				local n = vim.g.statusline_style or statusline_style
				return (styles[n] and n) or 1
			end

			-- Apply lualine with the chosen style
			local active_n = get_active_style()
			require("lualine").setup(styles[active_n]())
			require("lualine").refresh({ force = true })

			-- ── Commands to switch styles on the fly: :llstyle [1-5] or :LLStyle [1-5] ────
			local function apply_style_command(opts)
				local n = tonumber(opts.args)
				if n and styles[n] then
					vim.g.statusline_style = n
					require("lualine").setup(styles[n]())
					require("lualine").refresh({ force = true })
					vim.cmd("redrawstatus")
					local names = {
						[1] = "Classic Powerline Arrows (Image 2)",
						[2] = "Rounded Bubbles (Image 3 row 3)",
						[3] = "Slanted Diagonal (Image 3 rows 1-2)",
						[4] = "Block Badges (Image 3 rows 6-7)",
						[5] = "Minimalist Pro (Image 3 rows 4-5)",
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
			-- Allow lowercase :llstyle in command-line via command abbreviation
			vim.cmd(
				[[cnoreabbrev <expr> llstyle (getcmdtype() == ":" && getcmdline() =~ "^llstyle") ? "LLStyle" : "llstyle"]]
			)
		end,
	},
}
