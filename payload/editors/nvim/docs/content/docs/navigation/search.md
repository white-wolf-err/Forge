---
weight: 310
title: "Fuzzy Finder & Project Search"
description: "Snacks.picker asymmetric layouts, wrapped single-border notifications, floating terminal, bigfile defense, and grug-far refactor."
icon: "search"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

Search and navigation in Atomic Neovim v2 is anchored by **`folke/snacks.nvim`** (picker, notifier, terminal, dashboard, words, bufdelete, bigfile) and **`MagicDuck/grug-far.nvim`**. By replacing legacy pickers like Telescope with Snacks, the configuration achieves sub-millisecond invocation times, uniform `"single"` border physics, and project-wide search-and-replace workflows.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/search.lua` | Unified search, picker, notifications, terminal, words, bigfile, and grug-far |
| **Line Count** | 180 lines | Compact, declarative configuration covering 2 core plugins |
| **Primary Plugins** | `folke/snacks.nvim`, `MagicDuck/grug-far.nvim` | Next-gen fuzzy picker suite and interactive multi-buffer search-and-replace |
| **Architecture Role** | Tier 3: Exploration & Search | Bridges file discovery, LSP jump lists, and batch refactoring |
| **External Dependencies** | `ripgrep` (`rg`), `fd` | Ultra-fast Rust command-line file indexing and text regex grep |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/search.lua`. Use the copy button in the top-right corner to copy the configuration directly.

**Source:** `lua/plugins/search.lua`

```lua {linenos=true}
-- lua/plugins/search.lua
-- Project Search: snacks.nvim (picker, notifier, terminal, dashboard, words, bufdelete, bigfile)
-- + grug-far.nvim (project-wide search & replace)

return {
-- ─────────────────────────────────────────────
-- ◈ SNACKS.NVIM
--   Multi-Module Utility Plugin (folke)
--   Modules: picker, notifier, terminal,
--   dashboard, words, bufdelete, bigfile
-- ─────────────────────────────────────────────
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    config = function(_, opts)
      require("snacks").setup(opts)
      if Snacks and Snacks.picker then
        Snacks.picker.setup()
      end
    end,
    opts = {
      -- ── Picker: Fuzzy finder for files, grep, buffers, LSP ────
      picker = {
        enabled = true,
        ui_select = true, -- Use snacks picker for vim.ui.select()
        win = {
          input = {
            border = "single",
            keys = {
              ["<c-w>l"] = { "focus_preview", mode = { "i", "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "i", "n" } },
            },
          },
          list = {
            border = "single",
            keys = {
              ["<c-w>l"] = { "focus_preview", mode = { "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "n" } },
            },
          },
          preview = {
            border = "single",
            keys = {
              ["<c-w>h"] = { "focus_input", mode = { "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "n" } },
            },
          },
        },
        sources = {
          files = {
            layout = { preview = false },
          },
          buffers = {
            layout = { preview = false },
          },
          recent = {
            layout = { preview = false },
          },
          keymaps = {
            layout = { preview = false },
          },
          help = {
            layout = { preview = false },
          },
          commands = {
            layout = { preview = false },
          },
          colorschemes = {
            layout = { preview = false },
          },
          grep = {
            layout = { preview = true },
          },
          grep_word = {
            layout = { preview = true },
          },
        },
        -- Keymaps (e.g. <leader>ff files, <leader>fg grep, <leader>fb buffers)
        -- are registered centrally in lua/core/keymaps.lua.
        -- Available pickers:
        --   Snacks.picker.files()
        --   Snacks.picker.grep()
        --   Snacks.picker.buffers()
        --   Snacks.picker.recent()
        --   Snacks.picker.help()
        --   Snacks.picker.keymaps()
        --   Snacks.picker.colorschemes()
        --   Snacks.picker.lsp_definitions()
        --   Snacks.picker.lsp_references()
        --   Snacks.picker.lsp_implementations()
        --   Snacks.picker.lsp_type_definitions()
        --   Snacks.picker.lsp_symbols()
        --   Snacks.picker.diagnostics()
        --   Snacks.picker.diagnostics_buffer()
      },

      -- ── Notification Styles: Single border & line wrap for long errors ────
      styles = {
        notification = {
          border = "single",
          wo = {
            wrap = true, -- Wrap long lines instead of cutting them off with ellipsis (...)
          },
        },
      },

      -- ── Notifier: Toast notifications (top-right corner) ────
      notifier = {
        enabled = true,
        timeout = 4000,
        style = "compact", -- Clean, minimal notification style
        width = { min = 40, max = 0.8 }, -- Allow up to 80% screen width so long paths/errors don't truncate
        margin = { top = 1, right = 2, bottom = 0 }, -- Clean margin from top and right screen edges
      },

      -- ── Terminal: Floating terminal toggle ────
      terminal = {
        enabled = true,
        win = {
          border = "single",
          position = "float",
          width = 0.8,
          height = 0.75,
          wo = {
            winbar = "",
          },
        },
        -- Keymaps (<C-t>, <A-t>) registered in lua/core/keymaps.lua.
      },

      -- ── Dashboard: Startup screen (configured in ui.lua) ────
      dashboard = {
        enabled = true,
      },

      -- ── Words: Auto-highlight word under cursor + jump ────
      words = {
        enabled = true,
        debounce = 200,
        -- Jump keymaps (]w next, [w prev) registered in lua/core/keymaps.lua.
      },

      -- ── Bufdelete: Safe buffer deletion ──────
      -- Usage: Snacks.bufdelete() — closes buffer without breaking layout.
      -- Keymaps (<leader>bd, <leader>bx) registered in lua/core/keymaps.lua.

      -- ── Bigfile: Large File Protection ───────
      bigfile = {
        enabled = true,
        notify = true,
        size = 1.5 * 1024 * 1024, -- 1.5MB
      },

      -- ── Disabled modules ─────────────────────
      indent = { enabled = false },  -- We use hlchunk.nvim instead
      input = { enabled = false },   -- We use dressing.nvim / vim.ui.input
      scope = { enabled = false },   -- We use hlchunk.nvim instead
      scroll = { enabled = false },  -- Native scrolling is fine
      statuscolumn = { enabled = false },
    },
  },

-- ─────────────────────────────────────────────
-- ◈ GRUG-FAR.NVIM
--   Project-Wide Search & Replace
--   Opens a live preview buffer showing all
--   matches across the project.
--   Apply replacements selectively or all at
--   once.
-- ─────────────────────────────────────────────
  {
    "MagicDuck/grug-far.nvim",
    cmd = "GrugFar",
    opts = {
      headerMaxWidth = 80,
      -- Keymap (<leader>sr) registered in lua/core/keymaps.lua.
    },
  },
}
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. The Architectural Shift to `snacks.nvim` (`Lines 12-22`)

**Source:** `lua/plugins/search.lua (Lines 12-22)`

```lua {linenos=true, linenostart=12}
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    config = function(_, opts)
      require("snacks").setup(opts)
      if Snacks and Snacks.picker then
        Snacks.picker.setup()
      end
    end,
    opts = {
```

#### Why Snacks Replaced Telescope & fzf-lua:
- **`snacks.picker`** runs natively in Lua with asynchronous event loops and zero C-extension compilation steps.
- **`priority = 1000` & `lazy = false`**: Loads eagerly so the global `Snacks` namespace (used by `keymaps.lua`, `ui.lua`, `colorscheme.lua`, and `tools.lua`) is always ready.

---

### 2. Picker Window Physics & Bidirectional Navigation (`Lines 24-49`)

**Source:** `lua/plugins/search.lua (Lines 24-49)`

```lua {linenos=true, linenostart=24}
      picker = {
        enabled = true,
        ui_select = true, -- Use snacks picker for vim.ui.select()
        win = {
          input = {
            border = "single",
            keys = {
              ["<c-w>l"] = { "focus_preview", mode = { "i", "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "i", "n" } },
            },
          },
          list = {
            border = "single",
            keys = {
              ["<c-w>l"] = { "focus_preview", mode = { "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "n" } },
            },
          },
          preview = {
            border = "single",
            keys = {
              ["<c-w>h"] = { "focus_input", mode = { "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "n" } },
            },
          },
        },
```

#### What it does:
- **`ui_select = true`**: Routes Neovim's `vim.ui.select()` dispatcher to Snacks picker (`dressing.nvim` in `tools.lua` also sets `select.enabled = false` and binds `vim.ui.select = Snacks.picker.select`).
- **Uniform Single Borders**: Input, list, and preview panes all enforce `border = "single"`.
- **Ergonomic Window Traversal**:
  - `<C-w>l` from Input or List focuses the Preview window.
  - `<C-w>h` from Preview returns focus to the search Input.
  - `<C-w>w` cycles across all active picker panes.

---

### 3. Asymmetric Layout Strategy: Preview vs. Fast Select (`Lines 50-78`)

- **Fast-select lists (`preview = false`)**: `files`, `buffers`, `recent`, `keymaps`, `help`, `commands`, and `colorschemes` omit the preview pane for instant centered navigation.
- **Text grep (`preview = true`)**: `grep` and `grep_word` keep the live code preview enabled so you can inspect surrounding context before jumping.

---

### 4. Resilient Toast Notifications & Error Wrapping (`Lines 99-115`)

**Source:** `lua/plugins/search.lua (Lines 99-115)`

```lua {linenos=true, linenostart=99}
      styles = {
        notification = {
          border = "single",
          wo = {
            wrap = true, -- Wrap long lines instead of cutting them off with ellipsis (...)
          },
        },
      },

      -- ── Notifier: Toast notifications (top-right corner) ────
      notifier = {
        enabled = true,
        timeout = 4000,
        style = "compact", -- Clean, minimal notification style
        width = { min = 40, max = 0.8 }, -- Allow up to 80% screen width so long paths/errors don't truncate
        margin = { top = 1, right = 2, bottom = 0 }, -- Clean margin from top and right screen edges
      },
```

- **`border = "single"` + `wrap = true`**: Prevents long LSP paths or stack traces from clipping with `...` while keeping sharp single-line borders.
- **`width = { min = 40, max = 0.8 }`**: Expands dynamically up to 80% of terminal width when needed.
- **`timeout = 4000`, `style = "compact"`**: Clean, minimal top-right notifications that clear automatically after 4 seconds.

---

### 5. Floating Terminal, Words & Bigfile Protection (`Lines 118-153`)

- **Floating Terminal (`Lines 118-130`)**: Configured at 80% width x 75% height with `border = "single"` and empty `winbar = ""` (plus bottom 40% split on `<C-t>` and float on `<A-t>` in `keymaps.lua`).
- **`words` (`Lines 138-142`)**: Highlights matching occurrences under cursor after `200ms` debounce and supports `]w` / `[w` jumps.
- **`bigfile` (`Lines 149-153`)**: Automatically disables heavy syntax/LSP hooks for files over **1.5MB** (`1.5 * 1024 * 1024`), notifying the user cleanly.
- **Disabled Overlap Modules (`Lines 156-160`)**: Disables `indent`, `input`, `scope`, `scroll`, and `statuscolumn` so `hlchunk.nvim`, `dressing.nvim`, and native Neovim options stay conflict-free.

---

### 6. Project-Wide Refactoring with `grug-far.nvim` (`Lines 172-179`)

Lazy-loads on `:GrugFar` or `<leader>sr` (`headerMaxWidth = 80`) to provide live multi-file ripgrep search-and-replace inside an editable buffer.

---

## ⌨️ Complete Keymap Reference (`lua/core/keymaps.lua`)

| Keybinding | Mode | Function | Description |
| :--- | :--- | :--- | :--- |
| `<leader>/` | Normal | Pre-filled `/` search | Search in buffer pre-populated with previous query |
| `<leader>ff` | Normal | `Snacks.picker.files()` | Find project files (previewless mode) |
| `<leader>fr` | Normal | `Snacks.picker.recent()` | Browse recently opened files |
| `<leader>fb` / `<leader>bf` | Normal | `Snacks.picker.buffers()` | Switch between active open buffers |
| `<leader>fg` | Normal | `Snacks.picker.grep()` | Live ripgrep across project with code preview |
| `<leader>fw` | Normal | `Snacks.picker.grep_word()` | Grep word under cursor across project |
| `<leader>fh` | Normal | `Snacks.picker.help()` | Search Neovim help tags |
| `<leader>fk` | Normal | `Snacks.picker.keymaps()` | Search all registered keybindings |
| `<leader>tc` | Normal | `_G.atomic_theme_picker()` | Live preview & select colorscheme (`colorscheme.lua`) |
| `<leader>sr` | Normal | `require("grug-far").open()` | Open interactive project search & replace |
| `<C-t>` | Normal / Term | `Snacks.terminal` (bottom, 40%) | Toggle bottom split terminal |
| `<A-t>` | Normal / Term | `Snacks.terminal` (float, 80%x75%) | Toggle centered floating terminal |
| `]w` / `[w` | Normal / Term | `Snacks.words.jump(1/-1, true)` | Jump to next / previous highlighted word occurrence |
| `<leader>bd` / `<leader>bx` | Normal | Save + `Snacks.bufdelete()` | Save modified buffer and close without breaking layout |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["User Keybinding (<leader>ff, <leader>fg)"] --> B["Snacks.picker Engine"]
    B --> C1["File Search: fd"]
    B --> C2["Text Search: ripgrep"]
    B --> C3["LSP Definitions / References / Types"]
    
    B --> D["Single-Border Window Manager"]
    D --> D1["Input Pane (<C-w>l to preview)"]
    D --> D2["List Pane (Single Border)"]
    D --> D3["Preview Pane (<C-w>h to input)"]
    
    E["Batch Refactor (<leader>sr)"] --> F["Grug-Far Editor Buffer"]
    F --> G["Multi-File Atomic Disk Write"]
```
