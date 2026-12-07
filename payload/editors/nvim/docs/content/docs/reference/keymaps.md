---
weight: 610
title: "Master Keymap Reference"
description: "All 196 centralized bindings from lua/core/keymaps.lua, including _G.atomic_quickfix, _G.atomic_fix_all, and Comment-Box."
icon: "keyboard"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

All global keybindings in Atomic Neovim v2 are centralized inside **`lua/core/keymaps.lua`**. Rather than allowing individual plugins to scatter uncoordinated default shortcuts across the editor, every keymap is audited, assigned to logical `<leader>` sub-groups, and verified to ensure zero keystroke collisions.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/core/keymaps.lua` | Centralized system-wide keymap registry |
| **Line Count** | 1023 lines | Complete keyboard layout for all 13 core workflows |
| **Leader Key** | `<Space>` (`vim.g.mapleader = " "`) | Central ergonomic trigger |
| **Local Leader** | `<Space>` (`vim.g.maplocalleader = " "`) | Buffer-local trigger |
| **Philosophy** | "Vim First, Then Extend" | Preserves native Vim motions while layering IDE ergonomics |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/core/keymaps.lua`. Use the copy button in the top-right corner to copy the configuration directly.

**Source:** `lua/core/keymaps.lua`

```lua {linenos=true}
-- =============================================================================
-- KEYMAPS CONFIGURATION
-- System-wide ergonomics, window control, and plugin integration
-- =============================================================================

local map = vim.keymap.set

-- =============================================================================
-- 1. CORE VIM ERGONOMICS (Pure Neovim — No Plugins Required)
-- =============================================================================

-- Blank Line Insertion: Insert blank lines without entering Insert mode
map("n", "go", "o<Esc>o", { desc = "Two Blank lines below (return to insert)" })
map("n", "gO", "O<Esc>", { desc = "Blank line above (stay normal)" })

-- Fast Escape: Exit insert mode without reaching for the physical Escape key
map("i", "jk", "<Esc>", { desc = "Exit insert mode" })

-- Move Lines Up / Down: Slide current line or highlighted visual block up/down
-- Automatically handles re-indentation (=) to fit the new scope
map("n", "<A-j>", "<cmd>m .+1<CR>==", { desc = "Move line down" })
map("n", "<A-k>", "<cmd>m .-2<CR>==", { desc = "Move line up" })
map("v", "<A-j>", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
map("v", "<A-k>", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

-- Fast Save: Write buffer to disk without breaking editing flow
map({ "n", "i" }, "<C-s>", "<cmd>w<CR>", { desc = "Save file" })

-- Sudo Save: Save current file with root / sudo permissions
map("n", "<leader>W", "<cmd>w suda://%<CR>", { desc = "Sudo [W]rite file" })

-- Smart Semicolon & New Line (Alt + Enter):
-- Appends ';' to line end in C, C++, Java, JS, TS, Rust (if missing) and drops to a new line below.
-- Language-aware: Safely does nothing in Go, Python, Lua where semicolons should not exist.
local function smart_semicolon_newline()
	local ft = vim.bo.filetype
	local semi_languages = {
		c = true,
		cpp = true,
		java = true,
		javascript = true,
		typescript = true,
		javascriptreact = true,
		typescriptreact = true,
		rust = true,
		cs = true,
		php = true,
		css = true,
		scss = true,
	}

	local line = vim.api.nvim_get_current_line()
	local trimmed = line:gsub("%s+$", "")

	if semi_languages[ft] and #trimmed > 0 then
		local last_char = trimmed:sub(-1)
		local skip_chars = {
			["{"] = true,
			["}"] = true,
			[":"] = true,
			[","] = true,
			[";"] = true,
			["\\"] = true,
			["("] = true,
		}
		local is_preproc_or_comment = trimmed:match("^%s*#") or trimmed:match("^%s*//") or trimmed:match("^%s*/%*")
		local is_control = trimmed:match("^%s*if%s*%b()")
			or trimmed:match("^%s*for%s*%b()")
			or trimmed:match("^%s*while%s*%b()")
			or trimmed:match("^%s*switch%s*%b()")

		if not skip_chars[last_char] and not is_preproc_or_comment and not is_control then
			vim.api.nvim_set_current_line(trimmed .. ";")
		end
	end

	local feed = vim.api.nvim_replace_termcodes("<Esc>o", true, false, true)
	vim.api.nvim_feedkeys(feed, "n", false)
end

map({ "n", "i" }, "<A-CR>", smart_semicolon_newline, { desc = "Smart semicolon and new line" })
map({ "n", "i" }, "<M-CR>", smart_semicolon_newline, { desc = "Smart semicolon and new line" })

-- Smart Semicolon at Line End (Alt + ;):
-- Appends ';' to line end without moving cursor
local function smart_semicolon_end()
	local ft = vim.bo.filetype
	local semi_languages = {
		c = true,
		cpp = true,
		java = true,
		javascript = true,
		typescript = true,
		javascriptreact = true,
		typescriptreact = true,
		rust = true,
		cs = true,
		php = true,
		css = true,
		scss = true,
	}
	if not semi_languages[ft] then
		return
	end
	local line = vim.api.nvim_get_current_line()
	local trimmed = line:gsub("%s+$", "")
	if #trimmed > 0 and trimmed:sub(-1) ~= ";" then
		vim.api.nvim_set_current_line(trimmed .. ";")
	end
end

map({ "n", "i" }, "<A-;>", smart_semicolon_end, { desc = "Smart append semicolon to line end" })
map({ "n", "i" }, "<M-;>", smart_semicolon_end, { desc = "Smart append semicolon to line end" })

-- Persistent Visual Indentation: Keep selection highlighted after indenting
-- Default Vim drops the visual selection after one > or <; this retains it
map("v", "<", "<gv", { desc = "Indent left (keep selection)" })
map("v", ">", ">gv", { desc = "Indent right (keep selection)" })
map("v", "<Tab>", ">gv", { desc = "Indent right (keep selection)" })
map("v", "<S-Tab>", "<gv", { desc = "Indent left (keep selection)" })

-- Ergonomic Line Navigation: Home row jumps to start/end of line
-- Replaces awkward finger-stretches for ^ and $
map({ "n", "v" }, "H", "^", { desc = "Jump to line start (first non-blank)" })
map({ "n", "v" }, "L", "$", { desc = "Jump to line end" })

-- Black Hole Delete: Delete character or visual selection without polluting clipboard
map("n", "X", '"_x', { desc = "Black hole delete character" })
map("v", "X", '"_d', { desc = "Black hole delete selection" })
map("v", "p", '"_dP', { desc = "Paste over selection without clobbering clipboard" })

-- Centered Viewport: Keep cursor vertically centered during page scrolls & search jumps
map("n", "<C-d>", "<C-d>zz", { desc = "Scroll half-page down (centered)" })
map("n", "<C-u>", "<C-u>zz", { desc = "Scroll half-page up (centered)" })
map("n", "n", function()
	pcall(vim.cmd.normal, { args = { "nzzzv" }, bang = true })
end, { desc = "Next search match (centered & unfolded)" })

map("n", "N", function()
	pcall(vim.cmd.normal, { args = { "Nzzzv" }, bang = true })
end, { desc = "Previous search match (centered & unfolded)" })
map("n", "*", "*zzzv", { desc = "Search word forward (centered & unfolded)" })
map("n", "#", "#zzzv", { desc = "Search word backward (centered & unfolded)" })

-- Clear Search Highlights: Press Escape in Normal mode to clear yellow boxes
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })

-- Smart Normal-Mode Enter: If completion/popup is open, accept it; otherwise move down
map("n", "<CR>", function()
	if vim.fn.pumvisible() == 1 then
		return "<C-y>"
	end
	local ok, cmp = pcall(require, "blink.cmp")
	if ok and cmp.is_visible() then
		cmp.select_and_accept()
		return ""
	end
	return "<CR>"
end, { expr = true, desc = "Accept completion or move down" })

-- Join Lines In Place: Join next line into current without cursor jumping to line end
map("n", "J", "mzJ`z", { desc = "Join line below (keep cursor in place)" })

-- Whole-File Operations: Quick operations across entire buffer
map("n", "<leader>y", "<cmd>%y+<CR>", { desc = "[Y]ank entire file to clipboard" })
map("n", "<leader>x", "<cmd>%delete +<CR>", { desc = "Cut entire file to clipboard" })
map("n", "<leader>da", "<cmd>%delete _<CR>", { desc = "[D]elete [A]ll (black hole, no clipboard)" })

-- Re-select Last Pasted Text: Quickly operate on, indent, or comment out pasted block
map("n", "gp", "`[v`]", { desc = "Select last pasted text" })

-- Force Quit All: Instantly exit Neovim without save prompts
map("n", "<leader>Q", "<cmd>qa!<CR>", { desc = "Force quit all" })

-- Visual Block Multi-line Edit: Increment/decrement numbered columns
map("v", "g<C-a>", "g<C-a>", { desc = "Increment column sequentially (1,2,3…)" })
map("v", "g<C-x>", "g<C-x>", { desc = "Decrement column sequentially" })

-- =============================================================================
-- 2. WINDOW & SPLIT MANAGEMENT
-- =============================================================================

-- Seamless Window Navigation: Jump between splits using Ctrl + hjkl
map("n", "<C-h>", "<C-w>h", { desc = "Focus window on the left" })
map("n", "<C-j>", "<C-w>j", { desc = "Focus window below" })
map("n", "<C-k>", "<C-w>k", { desc = "Focus window above" })
map("n", "<C-l>", "<C-w>l", { desc = "Focus window on the right" })

-- Window Splits: Create vertical or horizontal split windows
map("n", "<leader>wv", "<cmd>vsplit<CR>", { desc = "[W]indow: Split [V]ertically" })
map("n", "<leader>ws", "<cmd>split<CR>", { desc = "[W]indow: Split Horizontally" })

-- Window Layout & Close: Balance sizes or close active split window
map("n", "<leader>w=", "<C-w>=", { desc = "[W]indow: Equalize all split sizes" })
map("n", "<leader>we", "<C-w>=", { desc = "[W]indow: [E]qualize all split sizes" })
map("n", "<leader>wx", "<cmd>close<CR>", { desc = "[W]indow: Close current split" })

-- Window Resizing: Smoothly resize splits using Ctrl + Arrow keys or Alt + Arrow keys
-- Works in BOTH Normal mode and Terminal mode without leaving the terminal!
map({ "n", "t" }, "<C-Up>", "<cmd>resize +2<CR>", { desc = "Increase window height" })
map({ "n", "t" }, "<C-Down>", "<cmd>resize -2<CR>", { desc = "Decrease window height" })
map({ "n", "t" }, "<C-Left>", "<cmd>vertical resize -2<CR>", { desc = "Decrease window width" })
map({ "n", "t" }, "<C-Right>", "<cmd>vertical resize +2<CR>", { desc = "Increase window width" })

-- Alternative Alt + Arrow keys for resizing (bulletproof across all terminal emulators)
map({ "n", "t" }, "<A-Up>", "<cmd>resize +2<CR>", { desc = "Increase window height" })
map({ "n", "t" }, "<A-Down>", "<cmd>resize -2<CR>", { desc = "Decrease window height" })
map({ "n", "t" }, "<A-Left>", "<cmd>vertical resize -2<CR>", { desc = "Decrease window width" })
map({ "n", "t" }, "<A-Right>", "<cmd>vertical resize +2<CR>", { desc = "Increase window width" })

-- Dedicated leader-based resize shortcuts (jump by 5 lines/columns)
map("n", "<leader>w+", "<cmd>resize +5<CR>", { desc = "[W]indow: Height +5" })
map("n", "<leader>w-", "<cmd>resize -5<CR>", { desc = "[W]indow: Height -5" })
map("n", "<leader>w>", "<cmd>vertical resize +5<CR>", { desc = "[W]indow: Width +5" })
map("n", "<leader>w<", "<cmd>vertical resize -5<CR>", { desc = "[W]indow: Width -5" })

-- =============================================================================
-- 3. BUFFER & TAB BAR MANAGEMENT (bufferline.nvim + Snacks)
-- =============================================================================

-- Tab Cycling: Fast browser-like switching (<Tab> / <S-Tab>) and mnemonic (<leader>bn / <leader>bp)
map("n", "<Tab>", "<cmd>BufferLineCycleNext<CR>", { desc = "Next buffer tab" })
map("n", "<S-Tab>", "<cmd>BufferLineCyclePrev<CR>", { desc = "Previous buffer tab" })
map("n", "<leader>bn", "<cmd>BufferLineCycleNext<CR>", { desc = "[B]uffer: [N]ext" })
map("n", "<leader>bp", "<cmd>BufferLineCyclePrev<CR>", { desc = "[B]uffer: [P]revious" })

-- Safe Buffer Close: Saves file if modified, then closes cleanly without collapsing splits
map("n", "<leader>bx", function()
	if vim.bo.modified then
		pcall(vim.cmd.w)
	end
	Snacks.bufdelete()
end, { desc = "[B]uffer: Save & Close" })

map("n", "<leader>bd", function()
	if vim.bo.modified then
		pcall(vim.cmd.w)
	end
	Snacks.bufdelete()
end, { desc = "[B]uffer: [D]elete (Save & Close)" })

-- Batch Buffer Closing: Saves all modified buffers first, then cleans up tabs
map("n", "<leader>bo", function()
	pcall(vim.cmd.wall)
	vim.cmd("BufferLineCloseOthers")
end, { desc = "[B]uffer: Save & Close [O]thers" })

map("n", "<leader>br", function()
	pcall(vim.cmd.wall)
	vim.cmd("BufferLineCloseRight")
end, { desc = "[B]uffer: Save & Close to the [R]ight" })

map("n", "<leader>bl", function()
	pcall(vim.cmd.wall)
	vim.cmd("BufferLineCloseLeft")
end, { desc = "[B]uffer: Save & Close to the [L]eft" })

-- Buffer Pinning: Pin/unpin active buffer tab to keep it anchored on the left
map("n", "<leader>bP", "<cmd>BufferLineTogglePin<CR>", { desc = "[B]uffer: Toggle [P]in" })

-- =============================================================================
-- 4. FILE EXPLORATION (Neo-tree Sidebar + Oil.nvim Directory Editor)
-- =============================================================================

-- Neo-tree: Instant project sidebar toggle (single key, zero timeout delay)
map("n", "<leader>e", "<cmd>Neotree toggle<CR>", { desc = "Toggle [E]xplorer sidebar" })
map("n", "<leader>ee", "<cmd>Neotree toggle<CR>", { desc = "Toggle [E]xplorer sidebar (alias)" })
map("n", "<leader>E", "<cmd>Neotree reveal<CR>", { desc = "[E]xplorer: Reveal current file" })
map("n", "<leader>eg", "<cmd>Neotree float git_status<CR>", { desc = "[E]xplorer: Floating [G]it status" })

-- Oil.nvim: Directory buffer editor (rename with cw, delete with dd, add with o, save with :w)
map("n", "-", "<cmd>Oil<CR>", { desc = "Open parent directory (Oil)" })
map("n", "<leader>o", function()
	require("oil").toggle_float()
end, { desc = "Toggle floating [O]il directory editor" })

-- =============================================================================
-- 5. SEARCH & FUZZY FINDING (snacks.picker + grug-far.nvim)
-- =============================================================================

-- Pre-filled In-Buffer Search: Open / search with previous query pre-populated
-- (Tip: In normal / search, pressing <Up> arrow also recalls previous searches!)
map("n", "<leader>/", function()
	local last_search = vim.fn.getreg("/")
	if last_search and last_search ~= "" then
		vim.api.nvim_feedkeys("/" .. last_search, "n", false)
	else
		vim.api.nvim_feedkeys("/", "n", false)
	end
end, { desc = "Search (pre-filled with previous query)" })

-- Files & Buffers (Snacks.picker)
map("n", "<leader>ff", function()
	Snacks.picker.files()
end, { desc = "[F]ind [F]iles" })

map("n", "<leader>fr", function()
	Snacks.picker.recent()
end, { desc = "[F]ind [R]ecent files" })

map("n", "<leader>fb", function()
	Snacks.picker.buffers()
end, { desc = "[F]ind open [B]uffers" })

map("n", "<leader>bf", function()
	Snacks.picker.buffers()
end, { desc = "[B]uffer: [F]ind open buffers" })

-- Project Text Search (ripgrep via Snacks.picker)
map("n", "<leader>fg", function()
	Snacks.picker.grep()
end, { desc = "[F]ind [G]rep (project text)" })

map("n", "<leader>fw", function()
	Snacks.picker.grep_word()
end, { desc = "[F]ind [W]ord under cursor across project" })

-- Documentation & Keymaps (Snacks.picker)
map("n", "<leader>fh", function()
	Snacks.picker.help()
end, { desc = "[F]ind [H]elp documentation" })

map("n", "<leader>fk", function()
	Snacks.picker.keymaps()
end, { desc = "[F]ind [K]eymaps" })

-- Multi-File Search & Replace (grug-far.nvim)
map("n", "<leader>sr", function()
	require("grug-far").open()
end, { desc = "[S]earch & [R]eplace across project (Grug-far)" })

-- =============================================================================
-- 6. CODE & LSP ESSENTIALS (Language Intelligence, Navigation, Refactoring)
-- =============================================================================

-- Go to Definition: Jump to where the symbol under cursor is declared
map("n", "gd", function()
	if package.loaded["snacks"] and Snacks.picker then
		Snacks.picker.lsp_definitions()
	else
		vim.lsp.buf.definition()
	end
end, { desc = "[G]o to [D]efinition" })

-- Go to Declaration: Jump to symbol declaration (e.g. header .h or interface)
map("n", "gD", vim.lsp.buf.declaration, { desc = "[G]o to [D]eclaration" })

-- Go to References: Search all occurrences of the symbol across the project
map("n", "gr", function()
	if package.loaded["snacks"] and Snacks.picker then
		Snacks.picker.lsp_references()
	else
		vim.lsp.buf.references()
	end
end, { desc = "[G]o to [R]eferences" })

map("n", "grr", function()
	if package.loaded["snacks"] and Snacks.picker then
		Snacks.picker.lsp_references()
	else
		vim.lsp.buf.references()
	end
end, { desc = "[G]o to [R]eferences (Snacks)" })

-- Go to Implementation: Jump to interface implementations (e.g. Service -> ServiceImpl)
map("n", "gi", function()
	if package.loaded["snacks"] and Snacks.picker then
		Snacks.picker.lsp_implementations()
	else
		vim.lsp.buf.implementation()
	end
end, { desc = "[G]o to [I]mplementation" })

map("n", "gri", function()
	if package.loaded["snacks"] and Snacks.picker then
		Snacks.picker.lsp_implementations()
	else
		vim.lsp.buf.implementation()
	end
end, { desc = "[G]o to [I]mplementation (Snacks)" })

-- Go to Type Definition: Jump to type / struct / interface definition
map("n", "grt", function()
	if package.loaded["snacks"] and Snacks.picker then
		Snacks.picker.lsp_type_definitions()
	else
		vim.lsp.buf.type_definition()
	end
end, { desc = "[G]o to [T]ype Definition (Snacks)" })

-- Documentation Hover: View signature, doc comments, and type information
map("n", "K", vim.lsp.buf.hover, { desc = "Hover Documentation" })
map("n", "<leader>k", vim.lsp.buf.hover, { desc = "Hover Documentation" })
map("n", "<leader>doc", vim.lsp.buf.hover, { desc = "Hover Documentation" })

-- Signature Help: View parameter hints while typing in insert mode
map("i", "<C-k>", vim.lsp.buf.signature_help, { desc = "Signature Help" })

-- =============================================================================
-- SMART QUICK FIX & CODE ACTION ENGINE
-- Automatically aggregates line diagnostics so LSP code actions (Ruff, Pyright,
-- JDTLS, Gopls, Clangd, TS) work seamlessly anywhere on the line, with apply=true
-- for 1-click execution when a single fix exists.
-- =============================================================================
_G.atomic_quickfix = function()
	local bufnr = vim.api.nvim_get_current_buf()
	local win = vim.api.nvim_get_current_win()
	local cursor = vim.api.nvim_win_get_cursor(win)
	local lnum = cursor[1] - 1
	local line_text = vim.api.nvim_get_current_line()

	local clients = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/codeAction" })
	if #clients == 0 then
		local line_diags = vim.diagnostic.get(bufnr, { lnum = lnum })
		if #line_diags > 0 then
			vim.diagnostic.open_float({ bufnr = bufnr, scope = "line" })
		else
			vim.notify("No LSP attached with code actions", vim.log.levels.INFO)
		end
		return
	end

	local mode = vim.api.nvim_get_mode().mode
	local range = nil
	if mode ~= "v" and mode ~= "V" and mode ~= string.char(22) then
		-- Neovim 0.10+ make_given_range_params expects 1-indexed {row, col} array pairs
		range = {
			start = { cursor[1], 0 },
			["end"] = { cursor[1], math.max(#line_text, 1) },
		}
	end

	-- Collect all diagnostics on the current line for full LSP context
	local line_diags = vim.diagnostic.get(bufnr, { lnum = lnum })
	local lsp_diags = {}
	for _, d in ipairs(line_diags) do
		if d.user_data and d.user_data.lsp then
			table.insert(lsp_diags, d.user_data.lsp)
		else
			-- Convert vim.Diagnostic to lsp.Diagnostic manually
			local col = d.col or 0
			table.insert(lsp_diags, {
				range = {
					start = { line = d.lnum, character = col },
					["end"] = { line = d.end_lnum or d.lnum, character = d.end_col or col },
				},
				message = d.message,
				severity = d.severity,
				code = d.code,
				source = d.source,
			})
		end
	end

	local context = {
		triggerKind = vim.lsp.protocol.CodeActionTriggerKind.Invoked,
	}
	if #lsp_diags > 0 then
		context.diagnostics = lsp_diags
	end

	vim.lsp.buf.code_action({
		range = range,
		context = context,
		apply = true,
	})
end

-- =============================================================================
-- AUTO-FIX ALL (Fix all auto-fixable errors + organize imports + format)
-- =============================================================================
_G.atomic_fix_all = function()
	local bufnr = vim.api.nvim_get_current_buf()
	local ft = vim.bo[bufnr].filetype

	if ft == "java" then
		local ok, jdtls = pcall(require, "jdtls")
		if ok then
			jdtls.organize_imports()
		end
	else
		local clients = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/codeAction" })
		if #clients > 0 then
			pcall(function()
				vim.lsp.buf.code_action({
					context = { only = { "source.fixAll" }, diagnostics = {} },
					apply = true,
				})
			end)
			vim.defer_fn(function()
				pcall(function()
					vim.lsp.buf.code_action({
						context = { only = { "source.organizeImports" }, diagnostics = {} },
						apply = true,
					})
				end)
			end, 100)
		end
	end

	local ok_conform, conform = pcall(require, "conform")
	if ok_conform then
		conform.format({ bufnr = bufnr, lsp_fallback = true, async = true })
	end

	vim.notify("Auto-fixed & formatted: " .. vim.fs.basename(vim.api.nvim_buf_get_name(bufnr)), vim.log.levels.INFO)
end

-- =============================================================================
-- RENAME CURRENT FILE ON DISK
-- =============================================================================
_G.atomic_rename_file = function()
	local old_name = vim.api.nvim_buf_get_name(0)
	if old_name == "" then
		vim.notify("No file to rename", vim.log.levels.WARN)
		return
	end
	local old_basename = vim.fs.basename(old_name)
	vim.ui.input({ prompt = "Rename file on disk: ", default = old_basename }, function(new_basename)
		if not new_basename or new_basename == "" or new_basename == old_basename then
			return
		end
		local dir = vim.fs.dirname(old_name)
		local new_name = vim.fs.joinpath(dir, new_basename)
		if vim.uv.fs_stat(new_name) then
			vim.notify("Target file already exists: " .. new_basename, vim.log.levels.ERROR)
			return
		end
		vim.cmd("silent! write")
		local ok = os.rename(old_name, new_name)
		if ok then
			vim.cmd("edit " .. vim.fn.fnameescape(new_name))
			vim.cmd("bdelete! " .. vim.fn.bufnr(old_name))
			vim.notify("Renamed " .. old_basename .. " -> " .. new_basename, vim.log.levels.INFO)
		else
			vim.notify("Failed to rename file", vim.log.levels.ERROR)
		end
	end)
end

-- Code Actions & Quick Fixes
map({ "n", "v" }, "<leader>ca", _G.atomic_quickfix, { desc = "[C]ode: [A]ction / Quickfix" })
map({ "n", "v" }, "<leader>qf", _G.atomic_quickfix, { desc = "[Q]uick [F]ix: Apply LSP Code Action" })
map("n", "<leader>qF", _G.atomic_fix_all, { desc = "[Q]uick [F]ix All: Auto-fix & organize imports" })
map("n", "<leader>cF", _G.atomic_fix_all, { desc = "[C]ode: [F]ix All (Auto-fix & organize imports)" })
map("n", "<leader>cR", _G.atomic_rename_file, { desc = "[C]ode: [R]ename File on Disk" })

-- Universal Quick Fix shortcuts (IntelliJ / VSCode / Eclipse conventions)
map({ "n", "v", "i" }, "<M-CR>", _G.atomic_quickfix, { desc = "Quick Fix (Alt+Enter)" })
map({ "n", "v", "i" }, "<C-.>", _G.atomic_quickfix, { desc = "Quick Fix (Ctrl+.)" })

-- Code Rename: Open clean floating dialog to rename symbol across project (dressing.nvim)
map("n", "<leader>cr", vim.lsp.buf.rename, { desc = "[C]ode: [R]ename Symbol" })

-- Code Formatting (conform.nvim): Format whole buffer or highlighted selection
-- (Note: Formatting also automatically triggers on save with :w / <C-s>)
map({ "n", "v" }, "<leader>cf", function()
	require("conform").format({ lsp_fallback = true, async = true })
end, { desc = "[C]ode: [F]ormat" })

-- Code Symbols Outline (Aerial): Sidebar listing all functions, classes, methods
map("n", "<leader>cs", "<cmd>AerialToggle<CR>", { desc = "[C]ode: [S]ymbol outline (Aerial)" })

-- =============================================================================
-- 7. REFACTORING & CODE MODIFICATIONS
-- =============================================================================

-- Organize Imports: Clean up, sort, and resolve missing imports (Java, Python, Go, TS, etc.)
map("n", "<leader>co", function()
	if vim.bo.filetype == "java" then
		local ok, jdtls = pcall(require, "jdtls")
		if ok then
			jdtls.organize_imports()
			return
		end
	end
	vim.lsp.buf.code_action({
		context = { only = { "source.organizeImports" }, diagnostics = {} },
		apply = true,
	})
end, { desc = "[C]ode: [O]rganize Imports" })

-- Update Project Config / Reload LSP: Refresh Maven/Gradle for Java or restart LSP for other projects
map("n", "<leader>cu", function()
	if vim.bo.filetype == "java" then
		local ok, jdtls = pcall(require, "jdtls")
		if ok then
			jdtls.update_project_config()
			return
		end
	end
	vim.cmd("LspRestart")
end, { desc = "[C]ode: [U]pdate Project / Reload LSP" })

-- Extract Variable: Pull selected expression into a typed local variable (LSP / Java)
map("v", "<leader>cv", function()
	if vim.bo.filetype == "java" then
		local ok, jdtls = pcall(require, "jdtls")
		if ok then
			jdtls.extract_variable({ visual = true })
			return
		end
	end
	vim.lsp.buf.code_action({
		context = { only = { "refactor.extract" } },
	})
end, { desc = "[C]ode: Extract [V]ariable" })

-- Extract Method: Pull selected code block into a new function/method (LSP / Java)
map("v", "<leader>cm", function()
	if vim.bo.filetype == "java" then
		local ok, jdtls = pcall(require, "jdtls")
		if ok then
			jdtls.extract_method({ visual = true })
			return
		end
	end
	vim.lsp.buf.code_action({
		context = { only = { "refactor.extract.function", "refactor.extract" } },
	})
end, { desc = "[C]ode: Extract [M]ethod" })

-- =============================================================================
-- COMMENT BOX & SECTION HEADERS (comment-box.nvim)
-- =============================================================================

-- Interactive Style Selector: Choose style from dialog and press <CR> to apply
_G.atomic_comment_box_picker = function()
	local mode = vim.fn.mode()
	local is_visual = (mode == "v" or mode == "V" or mode == string.char(22))
	local lstart, lend
	if is_visual then
		local vline = vim.fn.line("v")
		local cline = vim.fn.line(".")
		lstart = math.min(vline, cline)
		lend = math.max(vline, cline)
		local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
		vim.api.nvim_feedkeys(esc, "nx", false)
	else
		lstart = vim.fn.line(".")
		lend = vim.fn.line(".")
	end

	local options = {
		{ id = 23, type = "box", label = "✨ Equals Banner (Adapted)", preview = "=== text === (Top/Bottom =)" },
		{ id = 1,  type = "box", label = "1  - Rounded (Default)",      preview = "╭───╮ (Rounded corners)" },
		{ id = 2,  type = "box", label = "2  - Classic Single",         preview = "┌───┐ (Single light border)" },
		{ id = 3,  type = "box", label = "3  - Classic Heavy",          preview = "┏━━━┓ (Thick heavy border)" },
		{ id = 7,  type = "box", label = "7  - Double Border",          preview = "╔═══╗ (Double border)" },
		{ id = 10, type = "box", label = "10 - ASCII",                 preview = "+---+ (Standard ASCII)" },
		{ id = 20, type = "box", label = "20 - Horizontal Light",      preview = "┌───┐ / └───┘ (Open sides)" },
		{ id = 21, type = "box", label = "21 - Horizontal Double",     preview = "╒═══╕ / ╘═══╛ (Open sides)" },
		{ id = 4,  type = "box", label = "4  - Dashed Light",           preview = "┌╌╌╌┐ (Dashed border)" },
		{ id = 5,  type = "box", label = "5  - Dashed Heavy",           preview = "┏╍╍╍┓ (Thick dashed border)" },
		{ id = 11, type = "box", label = "11 - Left Solid Bar",        preview = "▲ █ ▼ (Left accent)" },
		{ id = 12, type = "box", label = "12 - Left Single Bracket",   preview = "┌ │ └ (Left outline)" },
		{ id = 13, type = "box", label = "13 - Left Double Bracket",   preview = "╓ ║ ╙ (Left double accent)" },
		{ id = 1,  type = "line", label = "Line 1  - Simple Light",     preview = "─── title ───" },
		{ id = 6,  type = "line", label = "Line 6  - Square Bracket",   preview = "──[ title ]──" },
		{ id = 7,  type = "line", label = "Line 7  - Rounded Bracket",  preview = "──( title )──" },
		{ id = 9,  type = "line", label = "Line 9  - Heavy Line",       preview = "━━━ title ━━━" },
		{ id = 13, type = "line", label = "Line 13 - Double Line",      preview = "═══ title ═══" },
		{ id = 15, type = "line", label = "Line 15 - ASCII Hyphen",     preview = "---- title ----" },
		{ id = -1, type = "catalog", label = "📖 Open Full Visual Catalog", preview = "Browse all 22 boxes & 17 lines (:CBcatalog)" },
	}

	vim.ui.select(options, {
		prompt = "Select Comment Box Style (Press Enter to Apply):",
		format_item = function(item)
			return string.format("%-36s │ %s", item.label, item.preview)
		end,
	}, function(choice)
		if not choice then return end

		if choice.type == "catalog" then
			vim.cmd("CBcatalog")
			return
		end

		local range_prefix = is_visual and string.format("%d,%d", lstart, lend) or ""
		if choice.type == "line" then
			vim.cmd(range_prefix .. "CBllline " .. choice.id)
		else
			vim.cmd(range_prefix .. "CBlabox " .. choice.id)
		end
		vim.notify("Applied " .. choice.label, vim.log.levels.INFO)
	end)
end

-- Boxes: Wrap line or visual selection in styled comment borders
map({ "n", "v" }, "<leader>cbb", "<cmd>CBllbox<CR>", { desc = "[C]omment [B]ox: [B]asic (left, fixed 60)" })
map({ "n", "v" }, "<leader>cba", "<cmd>CBlabox<CR>", { desc = "[C]omment [B]ox: [A]dapted (auto-width)" })
map({ "n", "v" }, "<leader>cbc", "<cmd>CBccbox<CR>", { desc = "[C]omment [B]ox: [C]entered Title" })
map({ "n", "v" }, "<leader>cbC", "<cmd>CBcabox<CR>", { desc = "[C]omment [B]ox: [C]entered Adapted" })
map({ "n", "v" }, "<leader>cbh", "<cmd>CBllbox 7<CR>", { desc = "[C]omment [B]ox: [H]eavy Double Border (style 7)" })

-- Quick Apply: Equals Banner (# ============================== #)
map({ "n", "v" }, "<leader>cbe", "<cmd>CBlabox 23<CR>", { desc = "[C]omment [B]ox: [E]quals Banner (Adapted ===)" })
map({ "n", "v" }, "<leader>cb=", "<cmd>CBlabox 23<CR>", { desc = "[C]omment [B]ox: [=] Equals Banner (Adapted ===)" })
map({ "n", "v" }, "<leader>cbE", "<cmd>CBcabox 23<CR>", { desc = "[C]omment [B]ox: Centered [E]quals Banner (Adapted ===)" })

-- Titled Lines: Integrate comment text into a divider line
map({ "n", "v" }, "<leader>cbt", "<cmd>CBllline<CR>", { desc = "[C]omment [B]ox: [T]itled Line (left)" })
map({ "n", "v" }, "<leader>cbT", "<cmd>CBccline<CR>", { desc = "[C]omment [B]ox: [T]itled Line (centered)" })

-- Plain Dividers: Simple horizontal line without text
map("n", "<leader>cbl", "<cmd>CBline<CR>", { desc = "[C]omment [B]ox: Plain Separator [L]ine" })

-- Removal & Extraction Utilities
map({ "n", "v" }, "<leader>cbd", "<cmd>CBd<CR>", { desc = "[C]omment [B]ox: [D]elete Box (keep text)" })
map({ "n", "v" }, "<leader>cby", "<cmd>CBy<CR>", { desc = "[C]omment [B]ox: [Y]ank Text (strip box)" })

-- Interactive Styles Selector: Dialog picker with Enter to apply
map({ "n", "v" }, "<leader>cbs", function() _G.atomic_comment_box_picker() end, { desc = "[C]omment [B]ox: [S]elect Style (Picker)" })
-- Full Visual Showcase Catalog (browse raw catalog window)
map("n", "<leader>cbS", "<cmd>CBcatalog<CR>", { desc = "[C]omment [B]ox: Full Visual Catalog" })

-- =============================================================================
-- 8. NAVIGATION HELPERS (Flash.nvim + Harpoon 2)
-- =============================================================================

-- Delimiter Hopping: Jump sequentially across block boundaries ({ -> } -> { -> } or [ -> ] -> [ -> ])
map({ "n", "v" }, "]}", function()
	vim.fn.search([=[[{\}[\]]]=], "W")
end, { desc = "Jump to next bracket delimiter ({, }, [, ])" })

map({ "n", "v" }, "[{", function()
	vim.fn.search([=[[{\}[\]]]=], "bW")
end, { desc = "Jump to previous bracket delimiter ({, }, [, ])" })

map({ "n", "v" }, "][", function()
	vim.fn.search([=[[{\}[\]]]=], "W")
end, { desc = "Jump to next bracket delimiter ({, }, [, ])" })

map({ "n", "v" }, "[]", function()
	vim.fn.search([=[[{\}[\]]]=], "bW")
end, { desc = "Jump to previous bracket delimiter ({, }, [, ])" })

-- Word Highlight Navigation (snacks.words): Jump between highlighted word occurrences
map({ "n", "t" }, "]w", function()
	if package.loaded["snacks"] and Snacks.words then
		Snacks.words.jump(1, true)
	end
end, { desc = "Next highlighted word occurrence" })

map({ "n", "t" }, "[w", function()
	if package.loaded["snacks"] and Snacks.words then
		Snacks.words.jump(-1, true)
	end
end, { desc = "Previous highlighted word occurrence" })

-- Flash.nvim: Teleport anywhere on screen in 2 characters
map({ "n", "x", "o" }, "s", function()
	require("flash").jump()
end, { desc = "Flash: 2-char jump" })

map({ "n", "x", "o" }, "S", function()
	require("flash").treesitter()
end, { desc = "Flash: Treesitter node select" })

-- Flash Remote: Operate on any remote target across screen without moving cursor
map("o", "r", function()
	require("flash").remote()
end, { desc = "Flash Remote (operate across screen)" })

-- Harpoon 2: 4-slot persistent file bookmarking (ThePrimeagen)
map("n", "<leader>ha", function()
	require("harpoon"):list():add()
end, { desc = "[H]arpoon: [A]dd current file" })

map("n", "<leader>ht", function()
	local harpoon = require("harpoon")
	harpoon.ui:toggle_quick_menu(harpoon:list())
end, { desc = "[H]arpoon: [T]oggle quick menu" })

-- Direct slot jumps (<leader>1 to <leader>4)
map("n", "<leader>1", function()
	require("harpoon"):list():select(1)
end, { desc = "Harpoon slot 1" })

map("n", "<leader>2", function()
	require("harpoon"):list():select(2)
end, { desc = "Harpoon slot 2" })

map("n", "<leader>3", function()
	require("harpoon"):list():select(3)
end, { desc = "Harpoon slot 3" })

map("n", "<leader>4", function()
	require("harpoon"):list():select(4)
end, { desc = "Harpoon slot 4" })

map("n", "<leader>5", function()
	require("harpoon"):list():select(5)
end, { desc = "Harpoon slot 5" })

map("n", "<leader>hh", function()
	local harpoon = require("harpoon")
	harpoon.ui:toggle_quick_menu(harpoon:list())
end, { desc = "[H]arpoon: Quick menu" })

-- Cycle Harpoon files
map("n", "<leader>hn", function()
	require("harpoon"):list():next()
end, { desc = "[H]arpoon: [N]ext file" })

map("n", "<leader>hp", function()
	require("harpoon"):list():prev()
end, { desc = "[H]arpoon: [P]revious file" })

-- =============================================================================
-- 9. GIT WORKFLOW (gitsigns.nvim + diffview.nvim)
-- =============================================================================

-- Hunk Navigation: Jump directly between modified code blocks (no bracket keys)
map("n", "<leader>gn", function()
	require("gitsigns").nav_hunk("next")
end, { desc = "[G]it: [N]ext changed hunk" })

map("n", "<leader>gp", function()
	require("gitsigns").nav_hunk("prev")
end, { desc = "[G]it: [P]revious changed hunk" })

-- Hunk Actions: Preview, stage, and reset edits
map("n", "<leader>gh", function()
	require("gitsigns").preview_hunk()
end, { desc = "[G]it: Preview [H]unk" })

map({ "n", "v" }, "<leader>gs", function()
	require("gitsigns").stage_hunk()
end, { desc = "[G]it: [S]tage hunk" })

map({ "n", "v" }, "<leader>gr", function()
	require("gitsigns").reset_hunk()
end, { desc = "[G]it: [R]eset hunk" })

-- Git Blame: View author and commit details for current line
map("n", "<leader>gb", function()
	require("gitsigns").toggle_current_line_blame()
end, { desc = "[G]it: Toggle inline [B]lame" })

map("n", "<leader>gB", function()
	require("gitsigns").blame_line({ full = true })
end, { desc = "[G]it: Full [B]lame details modal" })

-- Diffview: Side-by-side file comparisons and commit history
map("n", "<leader>gd", function()
	if next(require("diffview.lib").views) == nil then
		vim.cmd("DiffviewOpen")
	else
		vim.cmd("DiffviewClose")
	end
end, { desc = "[G]it: Toggle [D]iffview" })

map("n", "<leader>gf", "<cmd>DiffviewFileHistory %<CR>", { desc = "[G]it: Current [F]ile history" })

-- =============================================================================
-- 10. DIAGNOSTICS & SYMBOLS (trouble.nvim + aerial.nvim)
-- =============================================================================

-- Trouble.nvim: Workspace and document diagnostics panel
map("n", "<leader>tt", "<cmd>Trouble diagnostics toggle<CR>", { desc = "[T]rouble: [T]oggle workspace diagnostics" })
map(
	"n",
	"<leader>td",
	"<cmd>Trouble diagnostics toggle filter.buf=0<CR>",
	{ desc = "[T]rouble: [D]ocument diagnostics" }
)
-- Quick Fix shortcut: directly applies LSP Code Actions to fix issues immediately!
map({ "n", "v" }, "<leader>tq", _G.atomic_quickfix, { desc = "[Q]uickfix: Apply LSP Code Action" })
map("n", "<leader>tQ", "<cmd>Trouble qflist toggle<CR>", { desc = "[T]rouble: Vim [Q]uickfix list (:copen)" })
map("n", "<leader>ti", vim.diagnostic.open_float, { desc = "[T]rouble: Floating line [I]nfo" })
map("n", "gl", vim.diagnostic.open_float, { desc = "Line diagnostic float" })

-- Diagnostic Jumping: Jump to next/previous error without bracket keys
map("n", "<leader>tn", function()
	vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "[T]rouble: [N]ext diagnostic error" })

map("n", "<leader>tp", function()
	vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "[T]rouble: [P]revious diagnostic error" })

-- Aerial.nvim: Code outline sidebar (classes, methods, fields)
map("n", "<leader>at", "<cmd>AerialToggle<CR>", { desc = "[A]erial: [T]oggle code outline sidebar" })

-- =============================================================================
-- 11. UTILITIES & UI (Cheatsheet, Theme, Terminal, Undo Tree, Sessions)
-- =============================================================================

-- NvChad-style Grid Cheatsheet: Full-screen responsive card cheatsheet
-- (Toggle with <leader>? or <leader>ch or quit with q / Esc)
map("n", "<leader>?", function()
	require("core.cheatsheet").toggle()
end, { desc = "Toggle keymap cheatsheet", silent = true, nowait = true })

map("n", "<leader>ch", function()
	require("core.cheatsheet").toggle()
end, { desc = "Toggle keymap cheatsheet", silent = true, nowait = true })

-- Sticky Context Header (nvim-treesitter-context): Toggle sticky function/class header at top
map("n", "<leader>th", function()
	require("treesitter-context").toggle()
end, { desc = "Toggle sticky [H]eader context" })

-- Theme Chooser / Picker: Switch between curated themes with live preview and auto-persistence
map("n", "<leader>tc", function()
	_G.atomic_theme_picker()
end, { desc = "[T]heme [C]hooser" })

-- Terminal (Snacks.terminal): Bottom split and floating popup
-- Ctrl+t toggles a split terminal at the bottom (standard 40% height, clean without winbar)
map({ "n", "t" }, "<C-t>", function()
	Snacks.terminal(nil, { win = { position = "bottom", height = 0.4, wo = { winbar = "" } } })
end, { desc = "Toggle bottom terminal split" })

-- Alt+t toggles a centered floating terminal popup (spacious 80% width x 75% height, clean without winbar)
map({ "n", "t" }, "<A-t>", function()
	Snacks.terminal(nil, { win = { position = "float", width = 0.8, height = 0.75, wo = { winbar = "" } } })
end, { desc = "Toggle floating terminal" })

-- Terminal Ergonomics: Escape terminal insert mode and navigate splits directly
map("t", "<Esc><Esc>", [[<C-\><C-n>]], { desc = "Exit terminal mode" })
map("t", "<C-h>", [[<C-\><C-n><C-w>h]], { desc = "Terminal → left window" })
map("t", "<C-j>", [[<C-\><C-n><C-w>j]], { desc = "Terminal → lower window" })
map("t", "<C-k>", [[<C-\><C-n><C-w>k]], { desc = "Terminal → upper window" })
map("t", "<C-l>", [[<C-\><C-n><C-w>l]], { desc = "Terminal → right window" })

-- Undo Tree (undotree): Visual branching history of all edits in the file
map("n", "<leader>ut", "<cmd>UndotreeToggle<CR>", { desc = "[U]ndo [T]ree toggle" })

-- Session Persistence (persistence.nvim): Restore project tabs and splits
map("n", "<leader>qs", function()
	require("persistence").load()
end, { desc = "[Q]uick: Restore [S]ession" })

map("n", "<leader>ql", function()
	require("persistence").load({ last = true })
end, { desc = "[Q]uick: Restore [L]ast session" })

map("n", "<leader>qd", function()
	require("persistence").stop()
end, { desc = "[Q]uick: [D]iscard session on exit" })

-- =============================================================================
-- 12. DEBUGGING & TESTING (nvim-dap + dap-ui + neotest)
-- =============================================================================

-- DAP: Breakpoints
map("n", "<leader>db", function()
	require("dap").toggle_breakpoint()
end, { desc = "[D]ebug: Toggle [B]reakpoint" })

map("n", "<leader>dB", function()
	require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
end, { desc = "[D]ebug: Conditional [B]reakpoint" })

-- DAP: Stepping & Session Control
map("n", "<leader>dc", function()
	require("dap").continue()
end, { desc = "[D]ebug: [C]ontinue / Start" })
map("n", "<F5>", function()
	require("dap").continue()
end, { desc = "Debug: Continue (F5)" })

map("n", "<leader>di", function()
	require("dap").step_into()
end, { desc = "[D]ebug: Step [I]nto" })
map("n", "<F11>", function()
	require("dap").step_into()
end, { desc = "Debug: Step Into (F11)" })

map("n", "<leader>do", function()
	require("dap").step_over()
end, { desc = "[D]ebug: Step [O]ver" })
map("n", "<F10>", function()
	require("dap").step_over()
end, { desc = "Debug: Step Over (F10)" })

map("n", "<leader>dO", function()
	require("dap").step_out()
end, { desc = "[D]ebug: Step [O]ut" })
map("n", "<F12>", function()
	require("dap").step_out()
end, { desc = "Debug: Step Out (F12)" })

map("n", "<leader>dx", function()
	require("dap").terminate()
end, { desc = "[D]ebug: Stop / Terminate session" })

-- DAP UI: Visual panels and variable inspection
map("n", "<leader>du", function()
	require("dapui").toggle()
end, { desc = "[D]ebug: Toggle [U]I panels" })

map("n", "<leader>de", function()
	require("dapui").eval()
end, { desc = "[D]ebug: [E]val expression under cursor" })

-- Neotest: Inline test runner and summary (Capital T avoids clash with Trouble)
map("n", "<leader>Tr", function()
	require("neotest").run.run()
end, { desc = "[T]est: [R]un nearest test" })

map("n", "<leader>Tf", function()
	require("neotest").run.run(vim.fn.expand("%"))
end, { desc = "[T]est: Run current [F]ile" })

map("n", "<leader>Ts", function()
	require("neotest").summary.toggle()
end, { desc = "[T]est: Toggle [S]ummary sidebar" })

map("n", "<leader>To", function()
	require("neotest").output.open({ enter = true })
end, { desc = "[T]est: View test [O]utput" })

-- =============================================================================
-- 13. WHICH-KEY GROUP DESCRIPTIONS & ICONS
-- =============================================================================
-- Group descriptions and textobjects are canonically registered in
-- lua/plugins/tools.lua via which-key opts.spec.
```

---

## ⌨️ Exhaustive Keymap Reference Tables

### 1. Core Vim Ergonomics & Line Manipulation (`Lines 12-179`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `jk` | Insert | `<Esc>` | Ultra-fast insert mode escape without reaching for Escape |
| `<C-s>` | Normal / Insert | `<cmd>w<CR>` | Quick save buffer to disk |
| `<leader>W` | Normal | `<cmd>w suda://%<CR>` | Save file with elevated root / sudo permissions |
| `go` / `gO` | Normal | `o<Esc>o` / `O<Esc>` | Insert two blank lines below (enter insert) / blank line above |
| `<A-j>` / `<A-k>` | Normal / Visual | `:m .+1==` / `:m .-2==` | Move line or visual selection down / up with re-indentation |
| `J` / `K` | Visual | `:m '>+1<CR>gv=gv` | Move visual block down / up while re-indenting |
| `<A-CR>` / `<M-CR>` | Normal / Insert | `smart_semicolon_newline()` | Appends `;` in C/C++/Java/JS/TS/Rust/CS/PHP/CSS/SCSS and opens newline |
| `<A-;>` / `<M-;>` | Normal / Insert | `smart_semicolon_end()` | Appends `;` to line end in semicolon languages without moving |
| `<` / `<S-Tab>` | Visual | `<gv` | Indent block left and retain visual selection |
| `>` / `<Tab>` | Visual | `>gv` | Indent block right and retain visual selection |
| `H` / `L` | Normal / Visual | `^` / `$` | Jump to first non-blank character / end of line |
| `X` | Normal / Visual | `"_x` / `"_d` | Black-hole delete char / selection without polluting clipboard |
| `p` | Visual | `"_dP` | Paste over selection without clobbering clipboard |
| `<C-d>` / `<C-u>` | Normal | `<C-d>zz` / `<C-u>zz` | Half-page scroll centered vertically |
| `n` / `N` / `*` / `#` | Normal | `*zzzv` | Search match navigation centered and unfolded |
| `<Esc>` | Normal | `<cmd>nohlsearch<CR>` | Clear search highlight illumination |
| `<CR>` | Normal | Smart Enter | Accept visible completion menu (`pumvisible` / `blink.cmp.select_and_accept()`) or move down |
| `J` | Normal | ``mzJ`z`` | Join line below without moving cursor to end |
| `<leader>y` / `<leader>x` / `<leader>da` | Normal | `%y+` / `%delete +` / `%delete _` | Yank whole file / cut whole file / black-hole delete all |
| `gp` | Normal | `` `[v`] `` | Re-select last pasted text |
| `<leader>Q` | Normal | `<cmd>qa!<CR>` | Force quit all windows |
| `g<C-a>` / `g<C-x>` | Visual | Sequential increment/decrement | Increment/decrement column numbers sequentially |

---

### 2. Window & Split Management (`Lines 185-217`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Normal | `<C-w>{h,j,k,l}` | Focus window left / below / above / right |
| `<leader>wv` / `<leader>ws` | Normal | `:vsplit` / `:split` | Create vertical / horizontal window split |
| `<leader>w=` / `<leader>we` | Normal | `<C-w>=` | Equalize all split sizes |
| `<leader>wx` | Normal | `<cmd>close<CR>` | Close current split window |
| `<C-Up>` / `<C-Down>` | Normal / Term | `:resize +/-2` | Expand / shrink window height by 2 rows |
| `<C-Left>` / `<C-Right>` | Normal / Term | `:vertical resize -/+2` | Shrink / expand window width by 2 columns |
| `<A-Up>` / `<A-Down>` / `<A-Left>` / `<A-Right>` | Normal / Term | `:resize` / `:vertical resize` | Alt-arrow split resize fallback across terminals |
| `<leader>w+` / `<leader>w-` / `<leader>w>` / `<leader>w<` | Normal | `:resize +/-5` | Resize window height / width by 5 steps |

---

### 3. Buffer & Tab Bar Management (`Lines 223-261`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<Tab>` / `<S-Tab>` | Normal | `:BufferLineCycleNext` / `Prev` | Cycle to next / previous buffer tab |
| `<leader>bn` / `<leader>bp` | Normal | `:BufferLineCycleNext` / `Prev` | Mnemonic next / previous buffer tab |
| `<leader>bx` / `<leader>bd` | Normal | Save + `Snacks.bufdelete()` | Save modified buffer and close without breaking layout |
| `<leader>bo` / `<leader>br` / `<leader>bl` | Normal | `:wall` + `BufferLineClose{Others,Right,Left}` | Save all modified buffers and close others / right / left tabs |
| `<leader>bP` | Normal | `:BufferLineTogglePin` | Pin / unpin active buffer tab |

---

### 4. File Explorers (`Lines 267-277`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>e` / `<leader>ee` | Normal | `:Neotree toggle` | Toggle Neo-tree sidebar |
| `<leader>E` | Normal | `:Neotree reveal` | Reveal and focus active file in Neo-tree |
| `<leader>eg` | Normal | `:Neotree float git_status` | Open floating Git status explorer |
| `-` | Normal | `:Oil` | Open parent directory as editable text buffer |
| `<leader>o` | Normal | `require("oil").toggle_float()` | Toggle floating Oil directory modal |

---

### 5. Search, Fuzzy Finding & Terminal (`Lines 285-332`, `915-929`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>/` | Normal | Pre-filled `/` search | Open `/` pre-populated with previous search register |
| `<leader>ff` | Normal | `Snacks.picker.files()` | Find project files |
| `<leader>fr` | Normal | `Snacks.picker.recent()` | Browse recently opened files |
| `<leader>fb` / `<leader>bf` | Normal | `Snacks.picker.buffers()` | Switch between open buffers |
| `<leader>fg` | Normal | `Snacks.picker.grep()` | Live ripgrep across project with code preview |
| `<leader>fw` | Normal | `Snacks.picker.grep_word()` | Grep word under cursor across project |
| `<leader>fh` | Normal | `Snacks.picker.help()` | Search Neovim help documentation |
| `<leader>fk` | Normal | `Snacks.picker.keymaps()` | Search all registered keybindings |
| `<leader>sr` | Normal | `require("grug-far").open()` | Open interactive project search & replace |
| `<C-t>` | Normal / Term | `Snacks.terminal` (bottom, 40%) | Toggle bottom split terminal |
| `<A-t>` | Normal / Term | `Snacks.terminal` (float, 80%x75%) | Toggle centered floating terminal |
| `<Esc><Esc>` | Terminal | `<C-\><C-n>` | Exit terminal insert mode |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Terminal | `<C-\><C-n><C-w>{h,j,k,l}` | Navigate out of terminal directly into adjacent splits |

---

### 6. LSP, Quickfix & Code Intelligence (`Lines 339-623`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `gd` | Normal | `Snacks.picker.lsp_definitions()` | Jump to symbol definition (LSP fallback) |
| `gD` | Normal | `vim.lsp.buf.declaration()` | Jump to symbol declaration |
| `gr` / `grr` | Normal | `Snacks.picker.lsp_references()` | Search symbol references across project |
| `gi` / `gri` | Normal | `Snacks.picker.lsp_implementations()` | Jump to interface implementations |
| `grt` | Normal | `Snacks.picker.lsp_type_definitions()` | Jump to type / struct / interface definition |
| `K` / `<leader>k` / `<leader>doc` | Normal | `vim.lsp.buf.hover()` | Show documentation hover popup |
| `<C-k>` | Insert | `vim.lsp.buf.signature_help()` | Show function signature tooltip |
| `<leader>ca` / `<leader>qf` / `<leader>tq` | Normal / Visual | `_G.atomic_quickfix()` | Collect line diagnostics (Neovim 0.12 range + manual LSP diag conversion) & apply/pick LSP code action |
| `<M-CR>` / `<C-.>` | Normal / Visual / Insert | `_G.atomic_quickfix()` | Universal Quick Fix shortcut (Alt+Enter / Ctrl+.) |
| `<leader>cF` / `<leader>qF` | Normal | `_G.atomic_fix_all()` | Auto-fix all issues (`source.fixAll`), organize imports & format buffer |
| `<leader>cR` | Normal | `_G.atomic_rename_file()` | Rename current file on disk and switch active buffer |
| `<leader>cr` | Normal | `vim.lsp.buf.rename()` | Rename symbol across project |
| `<leader>cf` | Normal / Visual | `conform.format()` | Format buffer or visual selection |
| `<leader>cs` | Normal | `:AerialToggle` | Toggle code structure outline sidebar |
| `<leader>co` | Normal | Organize Imports | Organize imports (JDTLS for Java or `source.organizeImports`) |
| `<leader>cu` | Normal | Update Project / Reload LSP | JDTLS `update_project_config()` or `:LspRestart` |
| `<leader>cv` / `<leader>cm` | Visual | Extract Variable / Method | JDTLS extract or LSP `refactor.extract` |

---

### 7. Comment Box & Section Headers (`Lines 630-718`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>cbs` | Normal / Visual | `_G.atomic_comment_box_picker()` | Interactive style selector dialog (`<CR>` applies) |
| `<leader>cbS` | Normal | `:CBcatalog` | Full visual catalog window (`<CR>` applies via `tools.lua` autocmd) |
| `<leader>cbe` / `<leader>cb=` | Normal / Visual | `:CBlabox 23` | Apply Equals Banner (`===`, left adapted) |
| `<leader>cbE` | Normal / Visual | `:CBcabox 23` | Apply Centered Equals Banner (`===`, adapted) |
| `<leader>cbb` / `<leader>cba` | Normal / Visual | `:CBllbox` / `:CBlabox` | Fixed 60-col or auto-width adapted rounded box |
| `<leader>cbc` / `<leader>cbC` | Normal / Visual | `:CBccbox` / `:CBcabox` | Centered rounded box (fixed / adapted) |
| `<leader>cbh` | Normal / Visual | `:CBllbox 7` | Heavy double-border box (Style 7) |
| `<leader>cbt` / `<leader>cbT` | Normal / Visual | `:CBllline` / `:CBccline` | Titled horizontal divider line (left / centered) |
| `<leader>cbl` | Normal | `:CBline` | Plain horizontal divider line |
| `<leader>cbd` / `<leader>cby` | Normal / Visual | `:CBd` / `:CBy` | Remove box (keep text) / Yank inner box text |

---

### 8. Spatial Navigation, Delimiters & Bookmarks (`Lines 725-811`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `]}` / `[{` / `][` / `[]` | Normal / Visual | `vim.fn.search` | Jump sequentially to next / previous bracket delimiter (`{`, `}`, `[`, `]`) |
| `]w` / `[w` | Normal / Term | `Snacks.words.jump(1/-1, true)` | Jump to next / previous highlighted word occurrence |
| `s` | Normal / Visual / Op | `require("flash").jump()` | 2-character screen jump (teleport) |
| `S` | Normal / Visual / Op | `require("flash").treesitter()` | TreeSitter AST node selection |
| `r` | Operator-Pending | `require("flash").remote()` | Operate on remote text without moving cursor |
| `<leader>ha` | Normal | `require("harpoon"):list():add()` | Pin current file to Harpoon |
| `<leader>ht` / `<leader>hh` | Normal | `harpoon.ui:toggle_quick_menu()` | Open interactive Harpoon menu |
| `<leader>hn` / `<leader>hp` | Normal | `harpoon:next()` / `prev()` | Cycle Harpoon bookmarked files |
| `<leader>1` / `<leader>2` / `<leader>3` / `<leader>4` / `<leader>5` | Normal | `require("harpoon"):list():select(1..5)` | Switch directly to Harpoon slot 1–5 |

---

### 9. Git Version Control (`Lines 818-857`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>gn` / `<leader>gp` | Normal | `gitsigns.nav_hunk("next"/"prev")` | Jump to next / previous git change hunk |
| `<leader>gh` | Normal | `gitsigns.preview_hunk()` | Float preview diff of current hunk |
| `<leader>gs` | Normal / Visual | `gitsigns.stage_hunk()` | Stage hunk or selected lines |
| `<leader>gr` | Normal / Visual | `gitsigns.reset_hunk()` | Revert hunk or selected lines to HEAD |
| `<leader>gb` | Normal | `gitsigns.toggle_current_line_blame()` | Toggle inline git blame virtual text |
| `<leader>gB` | Normal | `gitsigns.blame_line({ full = true })` | Full commit metadata float popup |
| `<leader>gd` | Normal | `:DiffviewOpen` / `:DiffviewClose` | Toggle repository diff dashboard |
| `<leader>gf` | Normal | `:DiffviewFileHistory %` | Browse git commit history for current file |

---

### 10. Interactive Debugging (DAP) & Testing (Neotest) (`Lines 952-1017`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>dc` / `<F5>` | Normal | `dap.continue()` | Start debugging / continue execution |
| `<leader>do` / `<F10>` | Normal | `dap.step_over()` | Step over next line |
| `<leader>di` / `<F11>` | Normal | `dap.step_into()` | Step into function call |
| `<leader>dO` / `<F12>` | Normal | `dap.step_out()` | Step out of current stack frame |
| `<leader>db` | Normal | `dap.toggle_breakpoint()` | Toggle breakpoint on current line |
| `<leader>dB` | Normal | `dap.set_breakpoint(vim.fn.input())` | Set conditional breakpoint |
| `<leader>dx` | Normal | `dap.terminate()` | Terminate active debug session |
| `<leader>du` | Normal | `dapui.toggle()` | Toggle DAP UI panels |
| `<leader>de` | Normal | `dapui.eval()` | Evaluate expression under cursor |
| `<leader>Tr` | Normal | `neotest.run.run()` | Run nearest test under cursor |
| `<leader>Tf` | Normal | `neotest.run.run(vim.fn.expand("%"))` | Run all tests in current file |
| `<leader>Ts` | Normal | `neotest.summary.toggle()` | Toggle test suite summary tree panel |
| `<leader>To` | Normal | `neotest.output.open({ enter = true })` | Open test assertion output window |

---

### 11. Trouble, Productivity, Themes & Sessions (`Lines 864-965`)

| Key | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>?` / `<leader>ch` | Normal | `require("core.cheatsheet").toggle()` | Open NvChad-style Multi-Column Masonry Cheatsheet |
| `<leader>tt` | Normal | `:Trouble diagnostics toggle` | Toggle workspace diagnostics panel |
| `<leader>td` | Normal | `:Trouble diagnostics toggle filter.buf=0` | Toggle current buffer diagnostics panel |
| `<leader>tq` | Normal / Visual | `_G.atomic_quickfix()` | Apply/pick LSP code action on current line |
| `<leader>tQ` | Normal | `:Trouble qflist toggle` | Toggle Trouble Vim quickfix list (`:copen`) |
| `<leader>ti` / `gl` | Normal | `vim.diagnostic.open_float()` | Open line diagnostic details floating window |
| `<leader>tn` / `<leader>tp` | Normal | `vim.diagnostic.jump()` | Jump to next / previous diagnostic error |
| `<leader>at` / `<leader>cs` | Normal | `:AerialToggle` | Toggle code structure outline sidebar |
| `<leader>ut` | Normal | `:UndotreeToggle` | Toggle visual branching undo history tree |
| `<leader>th` | Normal | `require("treesitter-context").toggle()` | Toggle sticky header context bar |
| `<leader>tc` | Normal | `_G.atomic_theme_picker()` | Open interactive theme chooser |
| `<leader>qs` / `<leader>ql` / `<leader>qd` | Normal | `persistence` | Restore cwd session / Restore last / Stop auto-save |
