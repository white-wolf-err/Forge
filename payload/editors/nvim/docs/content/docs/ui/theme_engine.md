---
weight: 220
title: "Global Theme Elevation Engine"
description: "Pure Lua RGB color math and luminance guards deriving recessed floats, Atom pills, and plugin highlight groups dynamically."
icon: "contrast"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

One of the defining aesthetic features of Atomic Neovim v2 is its **Global Dynamic Theme Elevation Engine**. Rather than relying on hardcoded hex palettes, this engine uses RGB color math—with automatic luminance detection for dark and light themes—to derive secondary and tertiary surfaces directly from whatever colorscheme is active.

Every time you change themes—whether through `:colorscheme` or the interactive `<leader>tc` picker—the `AtomicGlobalTheme` augroup recalculates all custom UI, BufferLine, Blink.cmp, Which-Key, Mason, Lazy, Flash, and Cheatsheet highlight groups in real time.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/ui.lua` (Lines 1–345) | Foundational highlight derivation module |
| **Execution Trigger** | `ColorScheme` event (`AtomicGlobalTheme` augroup) + 10ms startup defer | Re-evaluates dynamically whenever a theme changes |
| **Color Math Primitives** | `hex_to_rgb`, `rgb_to_hex`, `darken`, `lighten`, `mix` | Pure Lua RGB manipulation + luminance light-theme guard |
| **Target Subsystems** | Floating windows, Blink.cmp, BufferLine, Lazy, Mason, WhichKey, Trouble, Flash, Cheatsheet, SnacksIndent | Enforces seamless depth and contrast across all popups |

---

## 💻 Full Source Code: Theme Engine Section

**Source:** `lua/plugins/ui.lua (Lines 1-345)`

```lua {linenos=true}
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

	-- Guard light backgrounds so derived surfaces & borders stay high-contrast
	local r, g, b = hex_to_rgb(bg)
	local is_light = (0.299 * r + 0.587 * g + 0.114 * b) > 128

	-- Core derived colors (NvChad-style palette derivation)
	local darker_bg = is_light and darken(bg, 0.93) or darken(bg, 0.82) -- Floating panels, sidebars
	local slightly_dark = is_light and darken(bg, 0.96) or darken(bg, 0.92) -- Subtle elevation (completion, popups)
	local cursor_line = is_light and darken(bg, 0.95) or lighten(bg, 0.05) -- Very subtle current line
	local line_sep = is_light and darken(bg, 0.88) or lighten(bg, 0.10) -- Window separators
	local dimmed = is_light and darken(bg, 0.65) or lighten(bg, 0.30) -- Muted text, indent markers
	local subtle_fg = is_light and darken(bg, 0.45) or lighten(bg, 0.50) -- Comments, non-essential text
	local sel_bg = is_light and darken(bg, 0.86) or lighten(bg, 0.15)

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
		PmenuSel = { bg = sel_bg, bold = true },
		PmenuSbar = { bg = slightly_dark },
		PmenuThumb = { bg = dimmed },

		-- ── Blink.cmp Highlight Groups ─────────────
		-- The atom_colored pill effect: kind icon bg is a tinted version of kind color
		BlinkCmpMenu = { bg = slightly_dark },
		BlinkCmpMenuBorder = { fg = dimmed, bg = slightly_dark },
		BlinkCmpMenuSelection = { bg = sel_bg, bold = true },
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
		WhichKeyNormal = { bg = darker_bg },
		WhichKeyBorder = { fg = dimmed, bg = darker_bg },
		TroubleNormal = { bg = darker_bg },
		TroubleNormalNC = { bg = darker_bg },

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
```

---

## 🔍 Detailed Technical Analysis

### 1. The Color Math Primitives (`Lines 16-49`)

**Source:** `lua/plugins/ui.lua (Lines 16-44)`

```lua {linenos=true, linenostart=16}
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
```

#### Why these math routines are needed:
1. **`darken(hex, factor)`**: Scales RGB channels toward black, creating recessed sidebars (`darker_bg`) and subtle elevation surfaces (`slightly_dark`).
2. **`lighten(hex, amount)`**: Interpolates RGB channels toward `#ffffff`, creating cursor line highlights, hairline separators, and muted chrome text in dark palettes.
3. **`mix(fg_hex, bg_hex, alpha)`**: Blends foreground syntax hues into the background at a specified percentage (18% for `BlinkCmpKind*` pills, 10% for `DiagnosticVirtualText*`).

---

### 2. Luminance-Aware Palette Derivation (`Lines 51-73`)

**Source:** `lua/plugins/ui.lua (Lines 51-73)`

```lua {linenos=true, linenostart=51}
local function apply_global_highlights()
	local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
	local bg = normal.bg and string.format("#%06x", normal.bg) or "#1a1b26"
	local fg = normal.fg and string.format("#%06x", normal.fg) or "#c0caf5"

	-- Guard light backgrounds so derived surfaces & borders stay high-contrast
	local r, g, b = hex_to_rgb(bg)
	local is_light = (0.299 * r + 0.587 * g + 0.114 * b) > 128

	-- Core derived colors (NvChad-style palette derivation)
	local darker_bg = is_light and darken(bg, 0.93) or darken(bg, 0.82) -- Floating panels, sidebars
	local slightly_dark = is_light and darken(bg, 0.96) or darken(bg, 0.92) -- Subtle elevation (completion, popups)
	local cursor_line = is_light and darken(bg, 0.95) or lighten(bg, 0.05) -- Very subtle current line
	local line_sep = is_light and darken(bg, 0.88) or lighten(bg, 0.10) -- Window separators
	local dimmed = is_light and darken(bg, 0.65) or lighten(bg, 0.30) -- Muted text, indent markers
	local subtle_fg = is_light and darken(bg, 0.45) or lighten(bg, 0.50) -- Comments, non-essential text
	local sel_bg = is_light and darken(bg, 0.86) or lighten(bg, 0.15)

	-- Diagnostic colors (from theme or fallback)
	local diag_error = get_hl_fg("DiagnosticError") or "#f38ba8"
	local diag_warn = get_hl_fg("DiagnosticWarn") or "#f9e2af"
	local diag_info = get_hl_fg("DiagnosticInfo") or "#89b4fa"
	local diag_hint = get_hl_fg("DiagnosticHint") or "#a6e3a1"
```

By checking perceived luminance `(0.299 * r + 0.587 * g + 0.114 * b) > 128`, the engine automatically adapts whether the active theme is dark (Tokyo Night, Catppuccin Mocha, Osaka Jade) or light (Clean Light, Flexoki Light):
- **Dark themes**: `darker_bg = darken(bg, 0.82)`, `cursor_line = lighten(bg, 0.05)`, `dimmed = lighten(bg, 0.30)`.
- **Light themes**: `darker_bg = darken(bg, 0.93)`, `cursor_line = darken(bg, 0.95)`, `dimmed = darken(bg, 0.65)`, `sel_bg = darken(bg, 0.86)`—guaranteeing crisp borders and legible selection highlights even on bright canvases.

---

### 3. "Atom Colored" Completion Pills (`BlinkCmpKind*`, `Lines 92-182`)

**Source:** `lua/plugins/ui.lua (Lines 94-110)`

```lua {linenos=true, linenostart=94}
		BlinkCmpMenu = { bg = slightly_dark },
		BlinkCmpMenuBorder = { fg = dimmed, bg = slightly_dark },
		BlinkCmpMenuSelection = { bg = sel_bg, bold = true },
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
```

Each completion kind icon in `blink.cmp` receives:
- Vibrant foreground color pulled live from syntax groups (`Function`, `@variable`, `Type`, `@module`, `Keyword`, `Special`, `String`, `Constant`, `Operator`).
- An 18% alpha-blended background (`mix(kind_fg, bg, 18)`) creating rounded, tinted icon pills inside the completion popup.

---

### 4. Cohesive UI Elevation for Subsystems (`Lines 184-322`)

| Plugin Subsystem | Highlight Groups Affected | Visual Effect |
| :--- | :--- | :--- |
| **Floating Windows** | `NormalFloat`, `FloatBorder`, `FloatTitle`, `WinSeparator` | Sunken background with hairline border |
| **Blink.cmp** | `BlinkCmpMenu*`, `BlinkCmpDoc*`, `BlinkCmpSignatureHelp*`, `BlinkCmpKind*` | Elevated menu + 26 tinted Atom pills |
| **BufferLine** | `BufferLineOffset`, `BufferLineFill`, `BufferLineBufferSelected`, `BufferLineError*` | Recessed tab bar matching sidebar depth |
| **Which-Key** | `WhichKeyFloat`, `WhichKeyNormal`, `WhichKeyBorder`, `WhichKey*` | Single-border popup card with darker bg |
| **Trouble / Lazy / Mason** | `TroubleNormal`, `TroubleNormalNC`, `LazyNormal`, `MasonNormal`, `MasonHeader` | Consistent depth with accent headers |
| **Cheatsheet** | `NvChWindow`, `NvChBorder`, `NvChSection`, `NvChHead*` | Multi-column masonry tiles with derived borders |
| **Flash & Yank** | `FlashLabel`, `YankHighlight`, `SnacksIndent*` | High-contrast labels, yank flash, and indent scope accents |
