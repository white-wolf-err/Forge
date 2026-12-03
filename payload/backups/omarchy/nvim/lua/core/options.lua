-- =============================================================================
-- OPTIONS CONFIGURATION
-- Core Neovim editor behavior, typography, search, and window geometry
-- =============================================================================

local opt = vim.opt

-- =============================================================================
-- 1. LEADER KEYS & NERD FONT (Global Bootstrap Flags)
-- =============================================================================

-- Global leader key: Map <leader> to <Space> across normal, visual, and operator modes
vim.g.mapleader = " "

-- Local leader key: Map <localleader> to <Space> for buffer/filetype specific shortcuts
vim.g.maplocalleader = " "

-- Nerd Font flag: Signals to UI plugins (neo-tree, lualine, bufferline) that Nerd Font icons are installed
vim.g.have_nerd_font = true

-- =============================================================================
-- 2. VISUALS & UI GEOMETRY
-- =============================================================================

-- Line numbers: Display absolute line number for the current cursor line and surrounding lines
opt.number = true

-- Relative line numbers: Kept off by default in favor of absolute numbers
-- opt.relativenumber = true

-- Cursor line: Highlight the horizontal screen line where the cursor is currently positioned
opt.cursorline = true

-- Sign column: Always keep a 1-column margin for LSP diagnostics, git hunks, and DAP breakpoints
opt.signcolumn = "yes"

-- 24-bit TrueColor: Enable full RGB color palette in modern terminals
opt.termguicolors = true

-- Window borders: Clean, uniform single-line borders across all floating popups, LSP hover, and menus
opt.winborder = "single"

-- Fill characters: Clean EOB and edge-aligned separators (eliminates centered margin gap along splits)
opt.fillchars = {
	eob = " ",
	vert = "▏",
	horiz = " ",
	horizup = " ",
	horizdown = " ",
	vertleft = "▏",
	vertright = "▏",
	verthoriz = " ",
}

-- GUI font: Default typeface and point size for graphical frontends (Neovide, VimR)
-- Set to FiraCode Nerd Font Mono (ligatures disabled via terminal / GUI font features)
opt.guifont = "FiraCode Nerd Font:h12"

-- Mouse support: "" turns off mouse capture so the terminal handles native mouse selection & clicks.
-- (Set to "a" if you want Neovim to handle mouse clicking, scrolling, and dragging split borders)
opt.mouse = ""

-- =============================================================================
-- 3. SMART TEXT WRAPPING & VIEWPORT
-- =============================================================================

-- Wrap: Soft-wraps long lines so they remain visible on screen without horizontal scrolling
opt.wrap = true

-- Line break: Wraps lines at sensible word boundaries (whitespace/punctuation) rather than mid-word
opt.linebreak = true

-- Break indent: Preserves the current line"s indentation level on subsequent wrapped visual lines
opt.breakindent = true

-- Scrolloff: Keeps at least 10 lines of vertical context above and below the cursor when moving
opt.scrolloff = 10

-- =============================================================================
-- 4. TABS & INDENTATION (Standardized 4-Space Backend Consistency)
-- =============================================================================

-- Tab stop: Number of visual columns that a literal <Tab> character occupies in the buffer
opt.tabstop = 4

-- Shift width: Number of spaces to insert or delete when indenting/outdenting with >> or <<
opt.shiftwidth = 4

-- Expand tab: Converts presses of the <Tab> key into 4 literal space characters
opt.expandtab = true

-- Smart indent: Automatically calculates indentation depth when starting a new line after brackets/keywords
opt.smartindent = true

-- =============================================================================
-- 5. SEARCH & PATTERN MATCHING
-- =============================================================================

-- Ignore case: Makes search patterns case-insensitive by default (e.g. /search matches "Search")
opt.ignorecase = true

-- Smart case: Automatically switches to case-sensitive search whenever your query contains an uppercase letter
opt.smartcase = true

-- Incremental command: Displays live preview of search-and-replace (:s) results in a bottom split window
opt.inccommand = "split"

-- Incremental search: Dynamically highlights matching candidates as you type characters into / or ?
opt.incsearch = true

-- Highlight search: Keeps matching search results highlighted across the buffer until cleared with <Esc>
opt.hlsearch = true

-- =============================================================================
-- 6. WINDOW SPLITS & SYSTEM PERFORMANCE
-- =============================================================================

-- Split right: Newly created vertical splits open to the right of the active window
opt.splitright = true

-- Split below: Newly created horizontal splits open below the active window
opt.splitbelow = true

-- Update time: Triggers CursorHold events and diagnostic refreshes after 250ms of cursor inactivity
opt.updatetime = 250

-- Timeout length: Milliseconds Neovim waits for a mapped key sequence (e.g. <leader>cr) to complete
opt.timeoutlen = 400

-- Persistent undo: Saves entire undo history to ~/.local/state/nvim/undo/ so edits survive restarts
opt.undofile = true

-- Confirm changes: Prompts before closing unsaved files or quitting, preventing accidental data loss
opt.confirm = true

-- =============================================================================
-- 7. SYSTEM CLIPBOARD & REMOTE SYNC
-- =============================================================================

-- System clipboard: Synchronizes Neovim"s unnamed register ("") with the system clipboard ("+")
opt.clipboard = "unnamedplus"

-- Remote clipboard setup: Hybrid Wayland + OSC 52 engine for local desktop and SSH/tmux sessions
pcall(function()
	require("core.remote_clipboard").setup()
end)

-- =============================================================================
-- 8. PROVIDER OPTIMIZATIONS
-- =============================================================================

-- Disable legacy RPC host providers to achieve instantaneous startup and zero checkhealth warnings
vim.g.loaded_python3_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

-- Note: Automatic comment continuation on newlines is disabled centrally in
-- lua/core/autocmds.lua (NoCommentContinuation group) via formatoptions:remove({ "c", "r", "o" }).
