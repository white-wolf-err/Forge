---
weight: 140
title: "Autocommands & Window Logic"
description: "7 isolated augroups handling yank flash, safe cursor restoration, comment continuation, split rebalancing, and terminal cleanup."
icon: "bolt"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

`lua/core/autocmds.lua` registers centralized, event-driven behaviors that respond to editor lifecycle events (yanking text, opening buffers, entering buffers, closing utility windows, resizing terminals, C/C++ indentation, and cleaning terminal splits).

Every autocommand in this module is isolated within its own dedicated **Augroup** with `{ clear = true }`, guaranteeing that reloading configuration files never duplicates listeners.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/core/autocmds.lua` | Centralized autocommand registry |
| **Line Count** | 95 lines | Concise, high-performance event triggers |
| **Execution Order** | **3rd** (Immediately after `options.lua`) | Sets up buffer handlers before any files are opened |
| **Augroups Defined** | 7 augroups | All explicitly isolated with `{ clear = true }` |
| **Performance Overhead** | Virtually zero | Microsecond-level callback execution |

---

## 💻 Complete Source Code

**Source:** `lua/core/autocmds.lua`

```lua {linenos=true}
local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup

-- 1. Highlight on yank (vibrant, punchy high-contrast flash)
vim.api.nvim_set_hl(0, "YankHighlight", { bg = "#fab387", fg = "#1a1b26", bold = true, default = true })
autocmd("TextYankPost", {
  group = augroup("HighlightYank", { clear = true }),
  desc = "Briefly highlight yanked text",
  callback = function()
    (vim.hl or vim.highlight).on_yank({ higroup = "YankHighlight", timeout = 250 })
  end,
})

-- 2. Restore cursor position on file open
autocmd("BufReadPost", {
  group = augroup("RestoreCursor", { clear = true }),
  desc = "Return to last edit position when reopening files",
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 0 and mark[1] <= line_count then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- 3. Don't auto-continue comments on newlines
autocmd("BufEnter", {
  group = augroup("NoCommentContinuation", { clear = true }),
  desc = "Disable automatic comment continuation on o/O/Enter",
  callback = function()
    vim.opt_local.formatoptions:remove({ "c", "r", "o" })
  end,
})

-- 4. Close utility windows with 'q'
autocmd("FileType", {
  group = augroup("CloseWithQ", { clear = true }),
  desc = "Make q close utility windows",
  pattern = {
    "help",
    "man",
    "qf",
    "lspinfo",
    "checkhealth",
    "notify",
    "startuptime",
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<CR>", {
      buffer = event.buf,
      silent = true,
      desc = "Quit buffer",
    })
  end,
})

-- 5. Auto-resize splits when terminal is resized
autocmd("VimResized", {
  group = augroup("ResizeSplits", { clear = true }),
  desc = "Keep splits balanced on terminal resize",
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd("tabdo wincmd =")
    vim.cmd("tabnext " .. current_tab)
  end,
})

-- 6. Standard 4-space indentation for C / C++
autocmd("FileType", {
  group = augroup("CIndentation", { clear = true }),
  desc = "Standard 4-space indentation for C and C++",
  pattern = { "c", "cpp", "h", "hpp" },
  callback = function()
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
    vim.opt_local.softtabstop = 4
    vim.opt_local.expandtab = true
  end,
})

-- 7. Clean terminal windows (disable winbar heading, line numbers, and signcolumn)
autocmd({ "TermOpen", "BufEnter" }, {
  group = augroup("TerminalClean", { clear = true }),
  desc = "Disable winbar heading and line numbers in terminal windows",
  callback = function(args)
    if vim.bo[args.buf].buftype == "terminal" or vim.bo[args.buf].filetype == "snacks_terminal" then
      vim.opt_local.winbar = ""
      vim.opt_local.number = false
      vim.opt_local.relativenumber = false
      vim.opt_local.signcolumn = "no"
    end
  end,
})
```

---

## 🔍 Detailed Analysis of the 7 Augroups

### 1. High-Contrast Yank Flash (`HighlightYank`)

**Source:** `lua/core/autocmds.lua (Lines 4-12)`

```lua {linenos=true, linenostart=4}
-- 1. Highlight on yank (vibrant, punchy high-contrast flash)
vim.api.nvim_set_hl(0, "YankHighlight", { bg = "#fab387", fg = "#1a1b26", bold = true, default = true })
autocmd("TextYankPost", {
  group = augroup("HighlightYank", { clear = true }),
  desc = "Briefly highlight yanked text",
  callback = function()
    (vim.hl or vim.highlight).on_yank({ higroup = "YankHighlight", timeout = 250 })
  end,
})
```

#### Why it was implemented:
- Defines `YankHighlight` using a high-contrast peach/amber background (`#fab387`) against dark ink text (`#1a1b26`) with `default = true` so colorscheme overrides can customize it cleanly.
- Uses `(vim.hl or vim.highlight).on_yank(...)` for seamless compatibility across both Neovim 0.11+ (`vim.hl`) and older versions (`vim.highlight`) with zero deprecation warnings.
- Flashes the exact yanked region for **250 milliseconds**.

---

### 2. Cursor Position Restoration (`RestoreCursor`)

**Source:** `lua/core/autocmds.lua (Lines 14-25)`

```lua {linenos=true, linenostart=14}
-- 2. Restore cursor position on file open
autocmd("BufReadPost", {
  group = augroup("RestoreCursor", { clear = true }),
  desc = "Return to last edit position when reopening files",
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 0 and mark[1] <= line_count then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})
```

#### Why defensive bounds-checking is essential:
Neovim automatically saves the last cursor position for every file in its `shada` database (`"` mark). If a file was modified or truncated externally (e.g. checking out an older Git branch), jumping blindly to the saved mark throws `E9: Cursor position outside buffer`. Checking `mark[1] > 0 and mark[1] <= line_count` and wrapping `nvim_win_set_cursor` in `pcall` makes cursor restoration crash-proof.

---

### 3. Comment Continuation Prevention (`NoCommentContinuation`)

**Source:** `lua/core/autocmds.lua (Lines 27-34)`

```lua {linenos=true, linenostart=27}
-- 3. Don't auto-continue comments on newlines
autocmd("BufEnter", {
  group = augroup("NoCommentContinuation", { clear = true }),
  desc = "Disable automatic comment continuation on o/O/Enter",
  callback = function()
    vim.opt_local.formatoptions:remove({ "c", "r", "o" })
  end,
})
```

#### Why it uses `BufEnter` instead of `options.lua`:
Vim's built-in ftplugins (`ftplugin/lua.vim`, `ftplugin/c.vim`, etc.) reset `formatoptions` whenever a filetype loads. Removing `"c"`, `"r"`, and `"o"` on `BufEnter` ensures pressing `o`, `O`, or `<Enter>` on a comment line never unwantedly inserts another comment leader.

---

### 4. Fast Dismissal of Utility Windows (`CloseWithQ`)

**Source:** `lua/core/autocmds.lua (Lines 36-57)`

```lua {linenos=true, linenostart=36}
-- 4. Close utility windows with 'q'
autocmd("FileType", {
  group = augroup("CloseWithQ", { clear = true }),
  desc = "Make q close utility windows",
  pattern = {
    "help",
    "man",
    "qf",
    "lspinfo",
    "checkhealth",
    "notify",
    "startuptime",
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<CR>", {
      buffer = event.buf,
      silent = true,
      desc = "Quit buffer",
    })
  end,
})
```

Unlists transient informational buffers (`help`, `man`, `qf`, `lspinfo`, `checkhealth`, `notify`, `startuptime`) from the buffer list (`buflisted = false`) and binds `q` buffer-locally to `<cmd>close<CR>`.

---

### 5. Automatic Split Rebalancing (`ResizeSplits`)

**Source:** `lua/core/autocmds.lua (Lines 59-68)`

```lua {linenos=true, linenostart=59}
-- 5. Auto-resize splits when terminal is resized
autocmd("VimResized", {
  group = augroup("ResizeSplits", { clear = true }),
  desc = "Keep splits balanced on terminal resize",
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd("tabdo wincmd =")
    vim.cmd("tabnext " .. current_tab)
  end,
})
```

On `VimResized` (e.g. tiling a Hyprland or tmux window), records the active tab, executes `tabdo wincmd =` across all tabs, and returns to `current_tab`.

---

### 6. Standard 4-Space Indentation for C / C++ (`CIndentation`)

**Source:** `lua/core/autocmds.lua (Lines 70-81)`

```lua {linenos=true, linenostart=70}
-- 6. Standard 4-space indentation for C / C++
autocmd("FileType", {
  group = augroup("CIndentation", { clear = true }),
  desc = "Standard 4-space indentation for C and C++",
  pattern = { "c", "cpp", "h", "hpp" },
  callback = function()
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
    vim.opt_local.softtabstop = 4
    vim.opt_local.expandtab = true
  end,
})
```

Overrides Vim's default 8-space C ftplugin indentation with our standardized 4-space setting (`tabstop = 4`, `shiftwidth = 4`, `softtabstop = 4`, `expandtab = true`) for `c`, `cpp`, `h`, and `hpp`.

---

### 7. Terminal Buffer Chrome Stripping (`TerminalClean`)

**Source:** `lua/core/autocmds.lua (Lines 83-95)`

```lua {linenos=true, linenostart=83}
-- 7. Clean terminal windows (disable winbar heading, line numbers, and signcolumn)
autocmd({ "TermOpen", "BufEnter" }, {
  group = augroup("TerminalClean", { clear = true }),
  desc = "Disable winbar heading and line numbers in terminal windows",
  callback = function(args)
    if vim.bo[args.buf].buftype == "terminal" or vim.bo[args.buf].filetype == "snacks_terminal" then
      vim.opt_local.winbar = ""
      vim.opt_local.number = false
      vim.opt_local.relativenumber = false
      vim.opt_local.signcolumn = "no"
    end
  end,
})
```

Whenever `TermOpen` or `BufEnter` fires on a terminal buffer (`buftype == "terminal"` or `filetype == "snacks_terminal"`), clears `winbar`, disables `number` and `relativenumber`, and sets `signcolumn = "no"` so embedded terminals stay crisp and clutter-free.

---

## 🔄 Event Lifecycle Flow

```mermaid
sequenceDiagram
    autonumber
    actor User
    participant Neovim as Neovim Core
    participant Autocmds as autocmds.lua
    participant Buffer as Buffer / Window

    User->>Neovim: Launches `nvim main.c`
    Neovim->>Autocmds: Fires `BufReadPost`
    Autocmds->>Buffer: Restores cursor to last position (mark '"')
    Neovim->>Autocmds: Fires `FileType c`
    Autocmds->>Buffer: Enforces 4-space indent
    Neovim->>Autocmds: Fires `BufEnter`
    Autocmds->>Buffer: Strips formatoptions 'c', 'r', 'o'

    User->>Buffer: Yanks function with `y`
    Buffer->>Autocmds: Fires `TextYankPost`
    Autocmds->>Buffer: Triggers 250ms high-contrast peach flash

    User->>Neovim: Resizes terminal window
    Neovim->>Autocmds: Fires `VimResized`
    Autocmds->>Buffer: Executes `tabdo wincmd =` to balance splits
```
