---
weight: 130
title: "Core Options & Remote Clipboard"
description: "Single-border UI geometry, 4-space backend indentation, search ergonomics, and hybrid Wayland/OSC 52 clipboard sync."
icon: "tune"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

The editor's personality, typography, window behavior, and system clipboard mechanics are orchestrated by two complementary files:
- **`lua/core/options.lua`**: Configures all native Vim/Neovim options, indentation rules, search mechanics, and UI chrome.
- **`lua/core/remote_clipboard.lua`**: Provides an intelligent, hybrid clipboard engine that supports local Wayland desktop sessions, SSH terminal connections, Tmux multiplexers, Herdr panes, and remote OSC 52 yanking.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/core/options.lua` & `lua/core/remote_clipboard.lua` | Core settings and clipboard handler |
| **Combined Lines** | 258 lines | 158 lines (options) + 100 lines (clipboard) |
| **Execution Order** | **2nd** (Immediately after `treesitter_compat`) | Sets up the environment before UI/plugins load |
| **Clipboard Engine** | Hybrid `wl-clipboard` + OSC 52 | Auto-detects Wayland display vs SSH / Tmux / Herdr |
| **Indentation** | 4 Spaces (`expandtab = true`) | Consistent across C, C++, Java, Python, Go, Rust |

---

## 💻 Full Source Code: `options.lua`

**Source:** `lua/core/options.lua`

```lua {linenos=true}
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

-- Break indent: Preserves the current line's indentation level on subsequent wrapped visual lines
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

-- System clipboard: Synchronizes Neovim's unnamed register ("") with the system clipboard ("+")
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
```

---

## 💻 Full Source Code: `remote_clipboard.lua`

**Source:** `lua/core/remote_clipboard.lua`

```lua {linenos=true}
-- lua/core/remote_clipboard.lua
-- Clipboard integration for sessions whose yanks may need to reach another machine:
-- every copy is emitted as OSC 52 (inside tmux this becomes a tmux buffer,
-- rebroadcast to every attached client, local or SSH). Paste prefers the
-- local Wayland clipboard when one is available, so content copied in other
-- apps remains pasteable; without a display, paste is an OSC 52 query that
-- tmux (or the terminal) answers.
local M = {}

local function proc_lines(pid, file)
    local ok, lines = pcall(vim.fn.readfile, "/proc/" .. pid .. "/" .. file)
    return ok and lines or {}
end

local function proc_ppid(pid)
    for _, line in ipairs(proc_lines(pid, "status")) do
        local ppid = line:match("^PPid:%s+(%d+)")
        if ppid then
            return tonumber(ppid)
        end
    end
end

local function ancestor_process_named(name)
    local pid = vim.fn.getpid()

    for _ = 1, 16 do
        local ppid = proc_ppid(pid)
        if not ppid or ppid <= 1 then
            return false
        end

        local comm = proc_lines(ppid, "comm")[1] or ""
        if comm:find(name, 1, true) then
            return true
        end

        pid = ppid
    end

    return false
end

function M.setup()
    local in_tmux = vim.env.TMUX ~= nil
    local in_ssh = vim.env.SSH_TTY ~= nil or vim.env.SSH_CONNECTION ~= nil
    local in_herdr = vim.env.HERDR_PANE_ID ~= nil or ancestor_process_named("herdr")

    if not (in_tmux or in_ssh or in_herdr) then
        return
    end

    local osc52 = require("vim.ui.clipboard.osc52")
    local has_wayland = vim.env.WAYLAND_DISPLAY ~= nil
        and vim.fn.executable("wl-copy") == 1
        and vim.fn.executable("wl-paste") == 1

    local function copy(register)
        local emit = osc52.copy(register)

        return function(lines)
            if has_wayland then
                local cmd = { "wl-copy", "--sensitive", "--type", "text/plain" }
                if register == "*" then
                    cmd[#cmd + 1] = "--primary"
                end
                vim.fn.system(cmd, lines)
            end

            if vim.g.remote_clipboard_osc52 ~= false then
                emit(lines)
            end
        end
    end

    local function paste(register)
        if not has_wayland then
            return osc52.paste(register)
        end

        return function()
            local cmd = { "wl-paste", "--no-newline" }
            if register == "*" then
                cmd[#cmd + 1] = "--primary"
            end

            local lines = vim.fn.systemlist(cmd, "", 1)
            return vim.v.shell_error == 0 and lines or {}
        end
    end

    vim.g.clipboard = {
        name = "RemoteClipboard",
        copy = { ["+"] = copy("+"), ["*"] = copy("*") },
        paste = { ["+"] = paste("+"), ["*"] = paste("*") },
        cache_enabled = 0,
    }
end

return M
```

---

## 🔍 Detailed Technical Breakdown

### 1. Visuals, Geometry & The NvChad Aesthetic

**Source:** `lua/core/options.lua (Lines 25-61)`

```lua {linenos=true, linenostart=25}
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
```

#### Why these choices were made:
1. **`opt.number = true` (Absolute numbers)**: Clean and stable. Relative numbers (`relativenumber`) are kept commented out on line 29 so line numbers remain deterministic without constant redraws on vertical motion.
2. **`opt.signcolumn = "yes"`**: Reserving the sign column permanently prevents horizontal layout jitter when LSP diagnostics, Git diff markers, or DAP breakpoint icons appear and disappear.
3. **`opt.winborder = "single"`**: Neovim 0.11+ global `winborder` guarantees that LSP hover dialogs (`K`), diagnostic popups, Mason menus, and floating windows all share an identical, razor-sharp 1-pixel border.
4. **`opt.fillchars` with `vert = "▏"`**: Traditional Vim vertical splits use heavy bars (`|`). Setting `vert = "▏"`, `vertleft = "▏"`, `vertright = "▏"`, and `eob = " "` (clearing `~` characters on blank trailing lines) makes editor splits look like clean borderless panels.
5. **`opt.mouse = ""`**: Turning off Neovim's internal mouse capture allows your terminal emulator (Ghostty, Kitty, Alacritty) to manage mouse selections natively without holding `Shift`.

---

### 2. Standardized 4-Space Indentation

**Source:** `lua/core/options.lua (Lines 83-93)`

```lua {linenos=true, linenostart=83}
-- Tab stop: Number of visual columns that a literal <Tab> character occupies in the buffer
opt.tabstop = 4

-- Shift width: Number of spaces to insert or delete when indenting/outdenting with >> or <<
opt.shiftwidth = 4

-- Expand tab: Converts presses of the <Tab> key into 4 literal space characters
opt.expandtab = true

-- Smart indent: Automatically calculates indentation depth when starting a new line after brackets/keywords
opt.smartindent = true
```

#### The Rationale Behind 4 Spaces:
While frontend web ecosystems often prefer 2 spaces, **backend and systems languages** (Java, C, C++, Python, Rust, Go, Bash) are designed around 4-space indent levels for code readability:
- **`opt.expandtab = true`**: Guarantees that pressing the `<Tab>` key inserts 4 spaces instead of literal `\t` characters.
- **`opt.shiftwidth = 4`**: Determines how many spaces are added or removed when indenting blocks with `>` or `<`.
- **`opt.smartindent = true`**: Automatically calculates cursor indentation after braces `{`, control statements, and function signatures.

*(Note: Per-file indentation overrides for projects using 2 spaces, such as JSON or YAML, are handled automatically by `guess-indent.nvim` in `lua/plugins/tools.lua`.)*

---

### 3. High-Speed Search Mechanics

**Source:** `lua/core/options.lua (Lines 99-112)`

```lua {linenos=true, linenostart=99}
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
```

1. **`ignorecase` + `smartcase`**:
   - Searching for `/atomic` matches `atomic`, `Atomic`, and `ATOMIC`.
   - Searching for `/Atomic` immediately switches to case-sensitive matching because an uppercase letter was typed.
2. **`inccommand = "split"`**: When running search-and-replace (e.g. `:%s/old/new/g`), Neovim opens a temporary bottom preview split highlighting replacements in real time before you press `<CR>`.
3. **`hlsearch = true`**: Matches remain highlighted until cleared with `<Esc>` (configured in `lua/core/keymaps.lua`).

---

### 4. System Stability & Persistent Undo

**Source:** `lua/core/options.lua (Lines 118-134)`

```lua {linenos=true, linenostart=118}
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
```

- **`opt.undofile = true`**: Saves the full multi-level undo tree to `~/.local/state/nvim/undo/` so edits survive restarts.
- **`opt.updatetime = 250`**: Controls how quickly Neovim triggers `CursorHold` events (diagnostics, git sign updates).
- **`opt.timeoutlen = 400`**: Gives 400ms to complete multi-key `<leader>` chords cleanly.
- **`opt.confirm = true`**: Prompts before closing unsaved files or quitting (`:q`), preventing accidental data loss.

---

### 5. Deep Dive: Hybrid Remote Clipboard (`remote_clipboard.lua`)

Synchronizing clipboards between local desktop environments and remote sessions (SSH, Tmux, Herdr) is handled by `lua/core/remote_clipboard.lua`, invoked safely via `pcall` on lines 144–146 of `options.lua`:

```mermaid
flowchart TD
    YANK["User yanks text ('y')"] --> DETECT{"Tmux / SSH / Herdr?"}
    DETECT -->|No| LOCAL["Native Neovim Clipboard Provider"]
    DETECT -->|Yes + WAYLAND_DISPLAY| WL["Execute 'wl-copy --sensitive' + OSC 52"]
    DETECT -->|Yes + Headless| OSC["Emit ANSI OSC 52 Escape Sequence"]
    WL --> CLIP["Desktop + Terminal Multiplexer Synced"]
    OSC --> TERM["Local Terminal Receives OSC 52"]
    TERM --> CLIP
```

#### How `/proc` Process Hierarchy Inspection Works (`Lines 24-42`):

**Source:** `lua/core/remote_clipboard.lua (Lines 24-42)`

```lua {linenos=true, linenostart=24}
local function ancestor_process_named(name)
    local pid = vim.fn.getpid()

    for _ = 1, 16 do
        local ppid = proc_ppid(pid)
        if not ppid or ppid <= 1 then
            return false
        end

        local comm = proc_lines(ppid, "comm")[1] or ""
        if comm:find(name, 1, true) then
            return true
        end

        pid = ppid
    end

    return false
end
```

Rather than relying solely on environment variables (which can be stripped across nested shells or privilege wrappers), `ancestor_process_named()` inspects Linux's `/proc/<pid>/status` and `/proc/<pid>/comm` virtual filesystem:
1. Starts from Neovim's PID via `vim.fn.getpid()`.
2. Walks up to 16 parent levels via `PPid`.
3. Checks if any ancestor process name matches `"herdr"`, alongside `TMUX`, `SSH_TTY`, `SSH_CONNECTION`, and `HERDR_PANE_ID`.

#### The Dual Copy & Paste Mechanism (`Lines 58-97`):

**Source:** `lua/core/remote_clipboard.lua (Lines 58-97)`

```lua {linenos=true, linenostart=58}
    local function copy(register)
        local emit = osc52.copy(register)

        return function(lines)
            if has_wayland then
                local cmd = { "wl-copy", "--sensitive", "--type", "text/plain" }
                if register == "*" then
                    cmd[#cmd + 1] = "--primary"
                end
                vim.fn.system(cmd, lines)
            end

            if vim.g.remote_clipboard_osc52 ~= false then
                emit(lines)
            end
        end
    end

    local function paste(register)
        if not has_wayland then
            return osc52.paste(register)
        end

        return function()
            local cmd = { "wl-paste", "--no-newline" }
            if register == "*" then
                cmd[#cmd + 1] = "--primary"
            end

            local lines = vim.fn.systemlist(cmd, "", 1)
            return vim.v.shell_error == 0 and lines or {}
        end
    end

    vim.g.clipboard = {
        name = "RemoteClipboard",
        copy = { ["+"] = copy("+"), ["*"] = copy("*") },
        paste = { ["+"] = paste("+"), ["*"] = paste("*") },
        cache_enabled = 0,
    }
```

When copying:
1. **If on Wayland** (`WAYLAND_DISPLAY` + `wl-copy` + `wl-paste` available): Runs `wl-copy --sensitive --type text/plain` (plus `--primary` for `*`).
2. **OSC 52 Broadcast**: Emits ANSI OSC 52 via `vim.ui.clipboard.osc52` (unless `vim.g.remote_clipboard_osc52 == false`), ensuring tmux buffers and SSH host terminals stay synchronized.

When pasting:
- Prefers `wl-paste --no-newline` locally on Wayland so text copied from other GUI apps pastes natively, falling back to `osc52.paste(register)` in headless SSH sessions.

---

### 6. Provider Optimizations

**Source:** `lua/core/options.lua (Lines 152-155)`

```lua {linenos=true, linenostart=152}
-- Disable legacy RPC host providers to achieve instantaneous startup and zero checkhealth warnings
vim.g.loaded_python3_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
```

Since all plugins in Atomic Neovim v2 are written in native Lua (or compiled native Rust/C modules), disabling legacy Python 3, Perl, and Ruby RPC host probes eliminates startup PATH scans and removes `:checkhealth` provider warnings.

---

## 📊 Complete Options Reference Table

| Option | Value | Category | Explanation |
| :--- | :--- | :--- | :--- |
| `number` | `true` | Visuals | Displays absolute line numbers |
| `cursorline` | `true` | Visuals | Highlights the active cursor row |
| `signcolumn` | `"yes"` | Visuals | Permanent 1-column margin for gutter icons |
| `termguicolors` | `true` | Visuals | 24-bit TrueColor RGB terminal support |
| `winborder` | `"single"` | Chrome | Uniform 1px single border for all floating windows |
| `fillchars` | Custom | Chrome | `vert = "▏"` and `eob = " "` for clean splits |
| `guifont` | `"FiraCode Nerd Font:h12"` | Font | GUI typeface for Neovide/VimR |
| `mouse` | `""` | Input | Lets terminal handle native mouse clicks & selection |
| `wrap` | `true` | Viewport | Soft-wraps long lines across the screen |
| `linebreak` | `true` | Viewport | Wraps lines at word boundaries |
| `breakindent` | `true` | Viewport | Preserves indentation on soft-wrapped lines |
| `scrolloff` | `10` | Viewport | Keeps 10 lines of vertical context around cursor |
| `tabstop` | `4` | Indent | Literal Tab character width |
| `shiftwidth` | `4` | Indent | Indent step size for `>>` and `<<` |
| `expandtab` | `true` | Indent | Expands Tab presses to 4 spaces |
| `smartindent` | `true` | Indent | Context-aware auto-indenting after braces |
| `ignorecase` | `true` | Search | Case-insensitive searching by default |
| `smartcase` | `true` | Search | Case-sensitive search if capital letter is typed |
| `inccommand` | `"split"` | Search | Live interactive preview of `:%s` in bottom split |
| `incsearch` | `true` | Search | Highlights search matches incrementally as you type |
| `hlsearch` | `true` | Search | Retains highlighted matches across the buffer |
| `splitright` | `true` | Layout | Vertical splits open to the right |
| `splitbelow` | `true` | Layout | Horizontal splits open below |
| `updatetime` | `250` | Performance | 250ms debounce before `CursorHold` events |
| `timeoutlen` | `400` | Ergonomics | 400ms timeout for multi-key sequences |
| `undofile` | `true` | Stability | Saves persistent undo tree to disk |
| `confirm` | `true` | Stability | Prompts before quitting with unsaved buffers |
| `clipboard` | `"unnamedplus"` | Clipboard | Syncs `""` register with system `+` clipboard |
