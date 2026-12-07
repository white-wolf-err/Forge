---
weight: 320
title: "File Explorers (Neo-tree & Oil)"
description: "Luminance-aware Neo-tree sidebar with 3 tabbed sources paired with single-border Oil.nvim directory buffer editing."
icon: "folder_open"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

File exploration in Atomic Neovim v2 is engineered around a dual-paradigm workflow inside **`lua/plugins/explorer.lua` (409 lines)**: **`neo-tree.nvim`** acts as a visual IDE sidebar for repository structure, open buffers, and git status, while **`oil.nvim`** transforms directories into editable Vim text buffers for rapid file renames, creations, and batch moves.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/explorer.lua` | Dual file explorer orchestration with dynamic luminance color math |
| **Line Count** | 409 lines | Customized sidebar styling, 3 tabbed sources, and single-border Oil modals |
| **Primary Plugins** | `nvim-neo-tree/neo-tree.nvim` (`v3.x`), `stevearc/oil.nvim` | IDE sidebar + inline directory text buffer |
| **Aesthetic Role** | NvChad "Dark Sidebar" Depth | Luminance-aware darker sidebar (`0.82` dark / `0.93` light) with invisible seam |
| **Dependencies** | `plenary.nvim`, `nvim-web-devicons`, `nui.nvim` | UI primitives, tree renderers, and file glyphs |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/explorer.lua`. Use the copy button in the top-right corner to copy the configuration directly.

**Source:** `lua/plugins/explorer.lua`

```lua {linenos=true}
-- lua/plugins/explorer.lua
-- Dual File Management: Neo-tree (IDE Sidebar) + Oil (Inline Buffer Editing)
-- Styled with NvChad-inspired aesthetics: darker sidebar, clean separators, high-contrast git badges

return {
-- ─────────────────────────────────────────────
-- ◈ NEO-TREE
--   Full IDE-grade Sidebar Explorer
--   3 tabbed sources: Files / Buffers / Git
--   Status
--   Themed to match NvChad's nvim-tree: darker
--   sidebar, hidden separator
-- ─────────────────────────────────────────────
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    cmd = "Neotree",
    -- Keymaps (<leader>e, <leader>ee, <leader>E, <leader>eg)
    -- are registered centrally in lua/core/keymaps.lua.
    config = function()
      -- ── NvChad-Inspired Highlight Groups ─────
      -- Dynamically reads Normal bg and derives a slightly darker sidebar shade.
      local function get_colors()
        local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
        local bg = normal.bg and string.format("#%06x", normal.bg) or "#1a1b26"

        local function to_rgb(hex)
          return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
        end

        local function darken(hex, factor)
          local r, g, b = to_rgb(hex)
          return string.format("#%02x%02x%02x", math.floor(r * factor), math.floor(g * factor), math.floor(b * factor))
        end

        local function lighten(hex, amount)
          local r, g, b = to_rgb(hex)
          r = math.min(255, math.floor(r + (255 - r) * amount))
          g = math.min(255, math.floor(g + (255 - g) * amount))
          b = math.min(255, math.floor(b + (255 - b) * amount))
          return string.format("#%02x%02x%02x", r, g, b)
        end

        local r0, g0, b0 = to_rgb(bg)
        local is_light = (0.299 * r0 + 0.587 * g0 + 0.114 * b0) > 128

        local sidebar_bg = is_light and darken(bg, 0.93) or darken(bg, 0.82)
        local cursor_bg = is_light and darken(sidebar_bg, 0.90) or lighten(sidebar_bg, 0.1)
        local separator = is_light and darken(sidebar_bg, 0.85) or lighten(sidebar_bg, 0.15)
        local dimmed = is_light and darken(sidebar_bg, 0.65) or lighten(sidebar_bg, 0.35)

        return {
          sidebar_bg = sidebar_bg,
          cursor_bg = cursor_bg,
          separator = separator,
          dimmed = dimmed,
        }
      end

      local function apply_highlights()
        local c = get_colors()

        -- Diagnostic highlight groups
        local diag_error = vim.api.nvim_get_hl(0, { name = "DiagnosticError", link = false })
        local diag_warn = vim.api.nvim_get_hl(0, { name = "DiagnosticWarn", link = false })
        local diag_info = vim.api.nvim_get_hl(0, { name = "DiagnosticInfo", link = false })
        local diag_hint = vim.api.nvim_get_hl(0, { name = "DiagnosticHint", link = false })

        -- Git colors from the diff highlight groups
        local git_add = vim.api.nvim_get_hl(0, { name = "DiffAdd", link = false })
        local git_change = vim.api.nvim_get_hl(0, { name = "DiffChange", link = false })
        local git_delete = vim.api.nvim_get_hl(0, { name = "DiffDelete", link = false })

        local hl_groups = {
          -- ── Core window: darker sidebar bg (NvChad signature look) ────
          NeoTreeNormal = { bg = c.sidebar_bg },
          NeoTreeNormalNC = { bg = c.sidebar_bg },
          NeoTreeEndOfBuffer = { bg = c.sidebar_bg, fg = c.sidebar_bg },
          NeoTreeSignColumn = { bg = c.sidebar_bg },

          -- ── Win separator: invisible seam (NvChad style) ────
          NeoTreeWinSeparator = { fg = c.sidebar_bg, bg = c.sidebar_bg },
          NeoTreeVertSplit = { fg = c.sidebar_bg, bg = c.sidebar_bg },

          -- ── Cursor / selection ───────────────
          NeoTreeCursorLine = { bg = c.cursor_bg },

          -- ── Structural chrome ────────────────
          NeoTreeIndentMarker = { fg = c.dimmed },
          NeoTreeExpander = { fg = c.dimmed },
          NeoTreeDimText = { fg = c.dimmed },

          -- ── Root name ────────────────────────
          NeoTreeRootName = { bold = true, italic = true },

          -- ── Modified indicator ───────────────
          NeoTreeModified = { link = "DiffChange" },

          -- ── Git status colors (inherit from theme's diff highlights) ────
          NeoTreeGitAdded = { fg = git_add.fg },
          NeoTreeGitModified = { fg = git_change.fg },
          NeoTreeGitDeleted = { fg = git_delete.fg },
          NeoTreeGitRenamed = { link = "DiffChange" },
          NeoTreeGitUntracked = { link = "DiffAdd" },
          NeoTreeGitIgnored = { fg = c.dimmed },
          NeoTreeGitUnstaged = { link = "DiffChange" },
          NeoTreeGitStaged = { link = "DiffAdd" },
          NeoTreeGitConflict = { fg = git_delete.fg, bold = true },

          -- ── Float borders (single, clean) ────
          NeoTreeFloatNormal = { bg = c.sidebar_bg },
          NeoTreeFloatBorder = { fg = c.separator, bg = c.sidebar_bg },
          NeoTreeFloatTitle = { bold = true },

          -- ── Source selector tab bar (NvChad-style active/inactive) ────
          NeoTreeTabActive = { fg = diag_info.fg, bg = c.sidebar_bg, bold = true },
          NeoTreeTabInactive = { fg = c.dimmed, bg = c.sidebar_bg },
          NeoTreeTabSeparatorActive = { fg = c.sidebar_bg, bg = c.sidebar_bg },
          NeoTreeTabSeparatorInactive = { fg = c.sidebar_bg, bg = c.sidebar_bg },

          -- ── Diagnostic file highlights ───────
          NeoTreeDiagnosticError = { fg = diag_error.fg },
          NeoTreeDiagnosticWarn = { fg = diag_warn.fg },
          NeoTreeDiagnosticInfo = { fg = diag_info.fg },
          NeoTreeDiagnosticHint = { fg = diag_hint.fg },
        }

        for group, opts in pairs(hl_groups) do
          vim.api.nvim_set_hl(0, group, opts)
        end
      end

      -- Apply highlights now and re-apply on every theme change
      apply_highlights()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("NeoTreeThemeSync", { clear = true }),
        callback = apply_highlights,
      })

      -- ── Neo-tree Setup ───────────────────────
      require("neo-tree").setup({
        close_if_last_window = true,
        popup_border_style = "single",
        enable_git_status = true,
        enable_diagnostics = true,
        sort_case_insensitive = true,

        hide_root_node = true,
        retain_hidden_root_indent = false,

        -- ── Source selector: sleek seamless tabs (Files / Bufs / Git) ────
        source_selector = {
          winbar = true,
          statusline = false,
          show_scrolled_off_parent_node = false,
          sources = {
            { source = "filesystem", display_name = " 󰉓 Files " },
            { source = "buffers", display_name = " 󰈚 Bufs " },
            { source = "git_status", display_name = " 󰊢 Git " },
          },
          content_layout = "center",
          tabs_layout = "equal",
          separator = "",
          separator_active = "",
          show_separator_on_edge = false,
          highlight_tab = "NeoTreeTabInactive",
          highlight_tab_active = "NeoTreeTabActive",
          highlight_background = "NeoTreeNormal",
          highlight_separator = "NeoTreeTabSeparatorInactive",
          highlight_separator_active = "NeoTreeTabSeparatorActive",
        },

        -- ── Sidebar window configuration ───────
        window = {
          position = "left",
          width = 30,
          mapping_options = { noremap = true, nowait = true },
          mappings = {
            -- Core navigation (vim-style: l = open/expand, h = collapse)
            ["l"] = "open",
            ["h"] = "close_node",
            ["<cr>"] = "open",
            ["<tab>"] = "toggle_node",

            -- Open in splits
            ["v"] = "open_vsplit",
            ["s"] = "open_split",
            ["t"] = "open_tabnew",

            -- Floating preview (peek without leaving tree)
            ["P"] = { "toggle_preview", config = { use_float = true, use_image_nvim = false } },

            -- File operations
            ["a"] = { "add", config = { show_path = "relative" } },
            ["A"] = "add_directory",
            ["d"] = "delete",
            ["r"] = "rename",

            -- Cut / copy / paste
            ["x"] = "cut_to_clipboard",
            ["c"] = "copy",
            ["p"] = "paste_from_clipboard",
            ["y"] = "copy_to_clipboard",

            -- UI / meta
            ["q"] = "close_window",
            ["R"] = "refresh",
            ["i"] = "show_file_details",
            ["?"] = "show_help",

            -- Prevent leader key from triggering toggle_node inside tree
            ["<space>"] = false,
            ["w"] = false,
          },
        },

        -- ── Component styling ──────────────────
        default_component_configs = {
          container = { enable_character_fade = true },
          indent = {
            indent_size = 2,
            padding = 1,
            with_markers = true,
            indent_marker = "│",
            last_indent_marker = "└",
            highlight = "NeoTreeIndentMarker",
            with_expanders = true,
            expander_collapsed = "",
            expander_expanded = "",
            expander_highlight = "NeoTreeExpander",
          },
          icon = {
            folder_closed = "󰉋",
            folder_open = "󰉓",
            folder_empty = "󰜮",
            folder_empty_open = "󰜮",
            default = "󰈚",
            highlight = "NeoTreeFileIcon",
          },
          modified = {
            symbol = "●",
            highlight = "NeoTreeModified",
          },
          name = {
            trailing_slash = false,
            use_git_status_colors = true,
            highlight = "NeoTreeFileName",
          },
          git_status = {
            symbols = {
              added = "✚",
              modified = "",
              deleted = "✖",
              renamed = "󰁕",
              untracked = "",
              ignored = "",
              unstaged = "",
              staged = "",
              conflict = "",
            },
          },
          diagnostics = {
            symbols = {
              error = " ",
              warn = " ",
              info = " ",
              hint = " ",
            },
            highlights = {
              error = "NeoTreeDiagnosticError",
              warn = "NeoTreeDiagnosticWarn",
              info = "NeoTreeDiagnosticInfo",
              hint = "NeoTreeDiagnosticHint",
            },
          },
        },

        -- ── Filesystem source ──────────────────
        filesystem = {
          window = {
            mappings = {
              ["H"] = "navigate_up",
              ["<bs>"] = "navigate_up",
              ["."] = "set_root",
              ["<C-x>"] = "clear_filter",
              ["]g"] = "next_git_modified",
              ["[g"] = "prev_git_modified",
            },
          },
          filtered_items = {
            visible = false,
            hide_dotfiles = true,
            hide_gitignored = true,
            hide_by_name = {
              ".git",
              "node_modules",
              "__pycache__",
              ".DS_Store",
              "thumbs.db",
            },
          },
          follow_current_file = {
            enabled = true,
            leave_dirs_open = false,
          },
          group_empty_dirs = false,
          hijack_netrw_behavior = "disabled",
          use_libuv_file_watcher = true,
        },

        -- ── Buffers source ─────────────────────
        buffers = {
          follow_current_file = { enabled = true },
          group_empty_dirs = true,
          show_unloaded = true,
        },

        -- ── Git status source ──────────────────
        git_status = {
          window = {
            position = "float",
          },
        },
      })

      -- Re-apply custom highlights immediately after setup so neo-tree internal defaults don't override
      apply_highlights()
    end,
  },

-- ─────────────────────────────────────────────
-- ◈ OIL.NVIM
--   Inline Buffer File Editor
--   Edit directories as text. Rename = cw,
--   Create = o, Delete = dd, :w
-- ─────────────────────────────────────────────
  {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = "Oil",
    -- Keymaps (- and <leader>o) are registered centrally in lua/core/keymaps.lua.
    opts = {
      -- Show file icons in the listing
      columns = { "icon" },

      -- Float window styling (clean single border everywhere)
      float = {
        padding = 2,
        max_width = 90,
        max_height = 30,
        border = "single",
        win_options = {
          winblend = 0,
        },
      },
      confirmation = {
        border = "single",
      },
      progress = {
        border = "single",
      },
      ssh = {
        border = "single",
      },
      keymaps_help = {
        border = "single",
      },

      -- Oil-internal keymaps (these are WITHIN the Oil buffer, not global)
      keymaps = {
        ["<CR>"] = "actions.select",
        ["-"] = "actions.parent",
        ["_"] = "actions.open_cwd",
        ["`"] = "actions.cd",
        ["~"] = "actions.tcd",
        ["gs"] = "actions.change_sort",
        ["gx"] = "actions.open_external",
        ["g."] = "actions.toggle_hidden",
        ["g\\"] = "actions.toggle_trash",
        ["q"] = "actions.close",
        ["<Esc>"] = "actions.close",

        -- Disable Oil defaults that clash with window navigation
        ["<C-l>"] = false,
        ["<C-h>"] = false,
        ["<C-j>"] = false,
        ["<C-k>"] = false,

        -- Use Meta key for splits instead
        ["<M-v>"] = { "actions.select", opts = { vertical = true }, desc = "Open in vertical split" },
        ["<M-s>"] = { "actions.select", opts = { horizontal = true }, desc = "Open in horizontal split" },
      },

      -- Show dotfiles / hidden files by default
      view_options = {
        show_hidden = true,
        -- Files that are never shown (even with hidden = true)
        is_always_hidden = function(name, _)
          return name == ".." or name == ".git"
        end,
      },
    },
  },
}
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. Luminance-Aware Dynamic Color Math (`Lines 28-63`, `138-143`)

**Source:** `lua/plugins/explorer.lua (Lines 28-63)`

```lua {linenos=true, linenostart=28}
      local function get_colors()
        local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
        local bg = normal.bg and string.format("#%06x", normal.bg) or "#1a1b26"

        local function to_rgb(hex)
          return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
        end

        local function darken(hex, factor)
          local r, g, b = to_rgb(hex)
          return string.format("#%02x%02x%02x", math.floor(r * factor), math.floor(g * factor), math.floor(b * factor))
        end

        local function lighten(hex, amount)
          local r, g, b = to_rgb(hex)
          r = math.min(255, math.floor(r + (255 - r) * amount))
          g = math.min(255, math.floor(g + (255 - g) * amount))
          b = math.min(255, math.floor(b + (255 - b) * amount))
          return string.format("#%02x%02x%02x", r, g, b)
        end

        local r0, g0, b0 = to_rgb(bg)
        local is_light = (0.299 * r0 + 0.587 * g0 + 0.114 * b0) > 128

        local sidebar_bg = is_light and darken(bg, 0.93) or darken(bg, 0.82)
        local cursor_bg = is_light and darken(sidebar_bg, 0.90) or lighten(sidebar_bg, 0.1)
        local separator = is_light and darken(sidebar_bg, 0.85) or lighten(sidebar_bg, 0.15)
        local dimmed = is_light and darken(sidebar_bg, 0.65) or lighten(sidebar_bg, 0.35)

        return {
          sidebar_bg = sidebar_bg,
          cursor_bg = cursor_bg,
          separator = separator,
          dimmed = dimmed,
        }
      end
```

#### Why Dynamic Color Math is Necessary:
- Inspects `Normal` highlight background and computes perceived luminance (`0.299*r + 0.587*g + 0.114*b > 128`).
- On dark themes, darkens the sidebar by `0.82` (`sidebar_bg`) and sets `NeoTreeWinSeparator` / `NeoTreeVertSplit` to `{ fg = c.sidebar_bg, bg = c.sidebar_bg }` for a seamless recessed edge.
- On light themes, applies subtle `0.93` darkening so sidebar surfaces and dimmed labels remain crisp.
- Re-applies on `ColorScheme` via `NeoTreeThemeSync` (`Lines 139-143`) and immediately after `neo-tree.setup` (`Line 332`).

---

### 2. Tabbed Sources & Clean Tree Layout (`Lines 146-176`)

- **`hide_root_node = true`, `retain_hidden_root_indent = false`**: Maximizes horizontal space inside the 30-column sidebar.
- **`source_selector` (`Lines 157-176`)**: Displays three centered equal-width winbar tabs: `󰉓 Files` (`filesystem`), `󰈚 Bufs` (`buffers`), and `󰊢 Git` (`git_status`).
- **`git_status` source (`Lines 324-328`)**: Opens in a floating single-border window (`<leader>eg`).

---

### 3. Vim Ergonomics & Floating Preview (`Lines 179-220`)

- **`l` / `<CR>`** opens files or expands folders; **`h`** collapses the node.
- **`P`** opens a floating file preview (`use_float = true`, `use_image_nvim = false`).
- **`["<space>"] = false` and `["w"] = false`**: Disables Neo-tree's spacebar binding so `<leader>` commands work seamlessly inside the sidebar.

---

### 4. Oil.nvim: Directory Editing as Raw Text (`Lines 342-408`)

**Source:** `lua/plugins/explorer.lua (Lines 351-373)`

```lua {linenos=true, linenostart=351}
      -- Float window styling (clean single border everywhere)
      float = {
        padding = 2,
        max_width = 90,
        max_height = 30,
        border = "single",
        win_options = {
          winblend = 0,
        },
      },
      confirmation = {
        border = "single",
      },
      progress = {
        border = "single",
      },
      ssh = {
        border = "single",
      },
      keymaps_help = {
        border = "single",
      },

```

- **Uniform Single Borders**: `float`, `confirmation`, `progress`, `ssh`, and `keymaps_help` all specify `border = "single"`.
- **Conflict-Free Navigation**: Disables `<C-h>`, `<C-j>`, `<C-k>`, and `<C-l>` inside Oil so split navigation works globally, moving Oil splits to `<M-v>` (vertical) and `<M-s>` (horizontal).
- **Hidden Files**: `show_hidden = true` shows dotfiles while hiding `..` and `.git`.

---

## ⌨️ Complete Keymap Reference

### Global Explorer Keymaps (`lua/core/keymaps.lua`)

| Keybinding | Mode | Command | Description |
| :--- | :--- | :--- | :--- |
| `<leader>e` / `<leader>ee` | Normal | `:Neotree toggle` | Toggle Neo-tree sidebar |
| `<leader>E` | Normal | `:Neotree reveal` | Reveal current file in Neo-tree |
| `<leader>eg` | Normal | `:Neotree float git_status` | Open floating Git status explorer |
| `-` | Normal | `:Oil` | Open parent directory in Oil buffer |
| `<leader>o` | Normal | `require("oil").toggle_float()` | Toggle floating Oil directory modal |

### Inside Neo-tree Sidebar

| Key | Action | Description |
| :--- | :--- | :--- |
| `l` / `<CR>` | `open` | Expand directory or open file |
| `h` | `close_node` | Collapse folder or jump to parent |
| `<Tab>` | `toggle_node` | Toggle node expand/collapse |
| `v` / `s` / `t` | Split / Tab | Open in vsplit / split / new tab |
| `P` | `toggle_preview` | Toggle floating file preview |
| `a` / `A` / `r` / `d` | File Ops | Add file / dir / rename / delete |
| `x` / `c` / `p` / `y` | Clipboard | Cut / copy / paste / copy path |
| `]g` / `[g` | Git Nav | Next / previous git modified file (filesystem source) |
| `H` / `<BS>` / `.` | Root Nav | Navigate up / set root (filesystem source) |

### Inside Oil.nvim Buffer

| Key | Action | Description |
| :--- | :--- | :--- |
| `<CR>` | `actions.select` | Open file or enter directory |
| `-` / `_` | Parent / CWD | Navigate to parent directory or open cwd |
| `:w` | Commit | Apply all renames, deletions, and additions to disk |
| `g.` / `g\` | Toggles | Toggle hidden files / toggle trash |
| `<M-v>` / `<M-s>` | Split Select | Open in vertical / horizontal split |
| `q` / `<Esc>` | `actions.close` | Close Oil editor buffer |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["File System Navigation"] --> B["Neo-Tree Sidebar"]
    A --> C["Oil Buffer Editor"]
    
    B --> B1["Filesystem Source (Tree Watcher)"]
    B --> B2["Buffers Source (Active Memory)"]
    B --> B3["Git Source (Floating Status)"]
    
    C --> C1["Inline Rename (cw + :w)"]
    C --> C2["Batch Refactor (%s + :w)"]
    C --> C3["Floating Modal (<leader>o)"]
    
    D["Luminance Theme Math"] -->|0.82 dark / 0.93 light| B
    E["Bufferline Tabs"] -->|Offset Margin (neo-tree)| B
```
