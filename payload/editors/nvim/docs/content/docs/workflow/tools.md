---
weight: 540
title: "Productivity & Utilities"
description: "Which-Key Helix popup, Trouble in-panel quickfix keys, Aerial outline, Undotree, Dressing, Vim-Suda, and Comment-Box Style 23."
icon: "handyman"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

Atomic Neovim v2 bundles a curated productivity suite inside **`lua/plugins/tools.lua` (390 lines)**: interactive keybinding discovery via **Which-Key**, workspace diagnostics with in-panel quickfixes via **Trouble**, symbol outlines via **Aerial**, branching undo trees via **Undotree**, session saving via **Persistence**, live renaming via **Inc-Rename**, automatic indent detection via **Guess-Indent**, highlighted comment tags via **Todo-Comments**, clean input UI via **Dressing**, root saving via **Vim-Suda**, and section banners via **Comment-Box**.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/tools.lua` | Unified productivity tools, discovery popups, and diagnostic panels |
| **Line Count** | 390 lines | Declarative configuration covering 11 integrated utility plugins |
| **Key Discovery** | `folke/which-key.nvim` | `preset = "helix"`, `border = "single"`, full `<leader>` + `mini.ai` specs |
| **Diagnostics Hub** | `folke/trouble.nvim` | Categorized error & quickfix panel with `qf`/`a`/`<M-CR>`/`<leader>ca` |
| **Section Banners** | `LudoPinelli/comment-box.nvim` | Custom Style 23 (`===` banner) + `<CR>` interactive `:CBcatalog` apply |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/tools.lua`. Use the copy button in the top-right corner to copy the configuration directly.

**Source:** `lua/plugins/tools.lua`

```lua {linenos=true}
-- lua/plugins/tools.lua
-- Utility Toolkit: which-key, trouble, aerial, undotree, persistence,
-- inc-rename, guess-indent, todo-comments, dressing, vim-suda, comment-box

-- Shared Trouble in-panel quickfix helper: jumps to the selected item
-- and invokes the global cursor-tolerant quickfix engine.
local function trouble_quickfix(view, ctx)
  if ctx.item then
    view:jump(ctx.item)
    vim.schedule(function()
      if _G.atomic_quickfix then
        _G.atomic_quickfix()
      else
        vim.lsp.buf.code_action({ apply = true })
      end
    end)
  end
end

return {
-- ─────────────────────────────────────────────
-- ◈ WHICH-KEY
--   Keybinding Discovery Popup
--   Press <leader> and wait → shows all
--   available keybindings.
-- ─────────────────────────────────────────────
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "helix",
      win = { border = "single" },
      icons = {
        breadcrumb = "»",
        separator = "➜",
        group = " ",
      },
      spec = {
        { "<leader>a", group = "Aerial / Outline", icon = "󱏒 " },
        { "<leader>b", group = "Buffer / Tabs", icon = "󰓩 " },
        { "<leader>c", group = "Code / LSP", icon = "󰅩 " },
        { "<leader>cb", group = "Comment Box", icon = "󰅺 ", mode = { "n", "v" } },
        { "<leader>d", group = "Debug (DAP)", icon = " " },
        { "<leader>f", group = "Find / Search", icon = " " },
        { "<leader>g", group = "Git", icon = "󰊢 " },
        { "<leader>h", group = "Harpoon", icon = "󰛢 " },
        { "<leader>q", group = "Quickfix / Session", icon = "󰁨 " },
        { "<leader>qf", desc = "Quick Fix (Code Action)", icon = "󰁨 " },
        { "<leader>qF", desc = "Quick Fix All (Auto-fix)", icon = "󰁨 " },
        { "<leader>cF", desc = "Fix All (Auto-fix)", icon = "󰅩 " },
        { "<leader>cR", desc = "Rename file on disk", icon = "󰅩 " },
        { "<leader>s", group = "Search & Replace", icon = "󰛔 " },
        { "<leader>t", group = "Trouble / Diagnostics", icon = "󱍼 " },
        { "<leader>T", group = "Test (Neotest)", icon = "󰙨 " },
        { "<leader>u", group = "Undo History", icon = "󰁯 " },
        { "<leader>w", group = "Window / Splits", icon = " " },
        { "<leader>?", desc = "Keymap Cheatsheet", icon = "󰋖 " },
        { "<leader>ch", desc = "Keymap Cheatsheet", icon = "󰋖 " },

        -- Mini.ai textobject descriptions for Operator-Pending and Visual modes
        { "a", mode = { "o", "x" }, group = "Around Textobject" },
        { "i", mode = { "o", "x" }, group = "Inside Textobject" },
        { "af", desc = "Function (outer)", mode = { "o", "x" } },
        { "if", desc = "Function (inner)", mode = { "o", "x" } },
        { "ac", desc = "Class / Struct (outer)", mode = { "o", "x" } },
        { "ic", desc = "Class / Struct (inner)", mode = { "o", "x" } },
        { "aa", desc = "Argument / Param (outer)", mode = { "o", "x" } },
        { "ia", desc = "Argument / Param (inner)", mode = { "o", "x" } },
        { "ao", desc = "Block / Loop / Cond (outer)", mode = { "o", "x" } },
        { "io", desc = "Block / Loop / Cond (inner)", mode = { "o", "x" } },
        { "ab", desc = "Bracket [ ] { } (outer)", mode = { "o", "x" } },
        { "ib", desc = "Bracket [ ] { } (inner)", mode = { "o", "x" } },
        { "aq", desc = "Quote string (outer)", mode = { "o", "x" } },
        { "iq", desc = "Quote string (inner)", mode = { "o", "x" } },
        { "at", desc = "Tag HTML/XML (outer)", mode = { "o", "x" } },
        { "it", desc = "Tag HTML/XML (inner)", mode = { "o", "x" } },
      },
    },
  },

-- ─────────────────────────────────────────────
-- ◈ TROUBLE.NVIM
--   Organized Diagnostics & Quickfix Lists
--   Like VSCode's "Problems" panel. Shows
--   errors, warnings, TODOs.
-- ─────────────────────────────────────────────
  {
    "folke/trouble.nvim",
    cmd = { "Trouble" },
    opts = {
      focus = true,
      win = { border = "single" },
      keys = {
        -- 1-click / 1-key quick fix directly from inside Trouble!
        qf = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action for item",
        },
        a = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action for item",
        },
        ["<M-CR>"] = {
          action = trouble_quickfix,
          desc = "Quick Fix (Alt+Enter)",
        },
        ["<leader>ca"] = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action",
        },
      },
    },
    -- Keymaps (<leader>tt diagnostics, <leader>td document diagnostics,
    -- <leader>tq quickfix, <leader>tQ qflist) are registered centrally in lua/core/keymaps.lua.
  },

-- ─────────────────────────────────────────────
-- ◈ AERIAL.NVIM
--   Code Outline / Symbol Sidebar
--   Shows functions, classes, variables in a
--   navigable sidebar.
--   Like VSCode's Outline panel or JetBrains
--   Structure panel.
-- ─────────────────────────────────────────────
  {
    "stevearc/aerial.nvim",
    cmd = { "AerialToggle", "AerialOpen" },
    opts = {
      backends = { "treesitter", "lsp", "markdown", "man" },
      layout = {
        min_width = 28,
        default_direction = "prefer_right",
      },
      show_guides = true,
      guides = {
        mid_item = "├─",
        last_item = "└─",
        nested_top = "│ ",
        whitespace = "  ",
      },
      filter_kind = false, -- Show all symbol kinds
    },
    -- Keymap (<leader>at / <leader>cs toggle outline) registered in keymaps phase.
  },

-- ─────────────────────────────────────────────
-- ◈ UNDOTREE
--   Visual Undo History Browser
--   Browse and restore any previous state of a
--   file across sessions.
-- ─────────────────────────────────────────────
  {
    "mbbill/undotree",
    cmd = "UndotreeToggle",
    -- Keymap (<leader>ut toggle) registered in keymaps phase.
  },

-- ─────────────────────────────────────────────
-- ◈ PERSISTENCE.NVIM
--   Auto-Session Management
--   Saves window layout + open buffers.
--   Restores on next open.
-- ─────────────────────────────────────────────
  {
    "folke/persistence.nvim",
    event = "BufReadPre",
    opts = {},
    -- Keymaps (<leader>qs restore, <leader>ql restore last, <leader>qd stop session)
    -- registered in keymaps phase.
    -- Available actions:
    --   require("persistence").load()                -- restore session for cwd
    --   require("persistence").select()              -- pick a session
    --   require("persistence").load({ last = true }) -- restore last session
    --   require("persistence").stop()                -- stop auto-saving
  },

-- ─────────────────────────────────────────────
-- ◈ INC-RENAME.NVIM
--   Live-Preview Rename
--   Type new name and see it update everywhere
--   in real-time before apply.
--   Better than NvChad's built-in renamer and
--   stock vim.lsp.buf.rename.
-- ─────────────────────────────────────────────
  {
    "smjonas/inc-rename.nvim",
    cmd = "IncRename",
    opts = {},
    -- Usage: :IncRename <new_name>
  },

-- ─────────────────────────────────────────────
-- ◈ GUESS-INDENT.NVIM
--   Auto-Detect Indentation Style
--   Opens a file with tabs? Uses tabs. Spaces?
--   Uses spaces. Automatic.
-- ─────────────────────────────────────────────
  {
    "NMAC427/guess-indent.nvim",
    event = { "BufReadPost", "BufNewFile" },
    opts = {},
  },

-- ─────────────────────────────────────────────
-- ◈ TODO-COMMENTS.NVIM
--   Highlight TODO/FIXME/HACK/NOTE/BUG
--   Colorful inline highlights + searchable via
--   Trouble/Snacks picker.
-- ─────────────────────────────────────────────
  {
    "folke/todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = {
      signs = true,
      sign_priority = 8,
      highlight = {
        multiline = false,
        before = "",
        keyword = "wide_bg",
        after = "fg",
      },
    },
  },

-- ─────────────────────────────────────────────
-- ◈ DRESSING.NVIM
--   Prettier UI for vim.ui.input() and
--   vim.ui.select()
--   Replaces ugly built-in input/select dialogs
--   with themed floating UIs.
-- ─────────────────────────────────────────────
  {
    "stevearc/dressing.nvim",
    event = "VeryLazy",
    opts = {
      input = {
        border = "single",
        relative = "cursor",
      },
      select = {
        -- Snacks picker handles vim.ui.select()
        enabled = false,
      },
    },
    config = function(_, opts)
      require("dressing").setup(opts)
      if _G.Snacks and Snacks.picker then
        vim.ui.select = Snacks.picker.select
      end
    end,
  },

-- ─────────────────────────────────────────────
-- ◈ VIM-SUDA
--   Edit & Write Files with Sudo / Root Privileges
--   Automatically detects read-only system files
--   (suda_smart_edit = 1) or manually write with
--   :w suda://% (<leader>W)
-- ─────────────────────────────────────────────
  {
    "lambdalisue/vim-suda",
    cmd = { "SudaRead", "SudaWrite" },
    event = { "BufReadPre" },
    init = function()
      vim.g.suda_smart_edit = 1
    end,
  },

-- ─────────────────────────────────────────────
-- ◈ COMMENT-BOX.NVIM
--   Draw styled boxes and titled lines around comments
-- ─────────────────────────────────────────────
  {
    "LudoPinelli/comment-box.nvim",
    event = { "BufReadPost", "BufNewFile" },
    cmd = {
      "CBllbox",
      "CBccbox",
      "CBlabox",
      "CBcabox",
      "CBllline",
      "CBccline",
      "CBline",
      "CBd",
      "CBy",
      "CBcatalog",
    },
    opts = {
      doc_width = 80,
      box_width = 60,
      borders = {
        top          = "─",
        bottom       = "─",
        left         = "│",
        right        = "│",
        top_left     = "╭",
        top_right    = "╮",
        bottom_left  = "╰",
        bottom_right = "╯",
      },
      line_width = 70,
      lines = {
        line         = "─",
        line_start   = "─",
        line_end     = "─",
        title_left   = "─",
        title_right  = "─",
      },
      outer_blank_lines_above = false,
      outer_blank_lines_below = false,
      inner_blank_lines = false,
      line_blank_line_above = false,
      line_blank_line_below = false,
      comment_style = "line",
    },
    config = function(_, opts)
      local cb = require("comment-box")
      cb.setup(opts)

      -- Register Custom Style 23: Equals Banner (Adapted === with no side vertical borders)
      -- Formats as:
      --   # =====================================================================
      --   # COMMENT CONTENT
      --   # =====================================================================
      local cat = require("comment-box.catalog")
      cat.boxes[23] = {
        top          = "=",
        bottom       = "=",
        left         = " ",
        right        = " ",
        top_left     = "=",
        top_right    = "=",
        bottom_left  = "=",
        bottom_right = "=",
      }

      -- Enable <CR> inside the visual catalog (:CBcatalog) to select and apply style directly
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "comment-box",
        callback = function(args)
          -- Set interactive <CR> keymap inside the catalog window
          vim.keymap.set("n", "<CR>", function()
            local cursor = vim.api.nvim_win_get_cursor(0)
            local lnum = cursor[1]
            local style_num = nil
            local is_line_cat = false

            -- Check if cursor is in LINES section (BOXES appears before LINES;
            -- check BOXES first so the top "BOXES & LINES" header resolves cleanly)
            local buf_lines = vim.api.nvim_buf_get_lines(args.buf, 0, lnum, false)
            for _, l in ipairs(buf_lines) do
              if l:find("BOXES") then
                is_line_cat = false
              elseif l:find("LINES") then
                is_line_cat = true
              end
            end

            -- Find closest style number above cursor
            for i = lnum, 1, -1 do
              local text = vim.api.nvim_buf_get_lines(args.buf, i - 1, i, false)[1] or ""
              local num = text:match("^%s*(%d+)%s*%-")
              if num then
                style_num = tonumber(num)
                break
              end
            end

            if style_num then
              -- Close catalog window
              pcall(function()
                require("comment-box.catalog_view").close()
              end)
              -- Apply style to active buffer
              if is_line_cat then
                vim.cmd("CBllline " .. style_num)
              else
                vim.cmd("CBlabox " .. style_num)
              end
              vim.notify("Applied Comment Box style " .. style_num, vim.log.levels.INFO)
            else
              vim.notify("Move cursor to a style in the catalog and press <CR>", vim.log.levels.WARN)
            end
          end, { buffer = args.buf, silent = true, desc = "Apply selected style to buffer" })
        end,
      })
    end,
  },
}
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. Hierarchical Keybinding Guidance with `which-key.nvim` (`Lines 27-79`)

**Source:** `lua/plugins/tools.lua (Lines 30-59)`

```lua {linenos=true, linenostart=30}
    opts = {
      preset = "helix",
      win = { border = "single" },
      icons = {
        breadcrumb = "»",
        separator = "➜",
        group = " ",
      },
      spec = {
        { "<leader>a", group = "Aerial / Outline", icon = "󱏒 " },
        { "<leader>b", group = "Buffer / Tabs", icon = "󰓩 " },
        { "<leader>c", group = "Code / LSP", icon = "󰅩 " },
        { "<leader>cb", group = "Comment Box", icon = "󰅺 ", mode = { "n", "v" } },
        { "<leader>d", group = "Debug (DAP)", icon = " " },
        { "<leader>f", group = "Find / Search", icon = " " },
        { "<leader>g", group = "Git", icon = "󰊢 " },
        { "<leader>h", group = "Harpoon", icon = "󰛢 " },
        { "<leader>q", group = "Quickfix / Session", icon = "󰁨 " },
        { "<leader>qf", desc = "Quick Fix (Code Action)", icon = "󰁨 " },
        { "<leader>qF", desc = "Quick Fix All (Auto-fix)", icon = "󰁨 " },
        { "<leader>cF", desc = "Fix All (Auto-fix)", icon = "󰅩 " },
        { "<leader>cR", desc = "Rename file on disk", icon = "󰅩 " },
        { "<leader>s", group = "Search & Replace", icon = "󰛔 " },
        { "<leader>t", group = "Trouble / Diagnostics", icon = "󱍼 " },
        { "<leader>T", group = "Test (Neotest)", icon = "󰙨 " },
        { "<leader>u", group = "Undo History", icon = "󰁯 " },
        { "<leader>w", group = "Window / Splits", icon = " " },
        { "<leader>?", desc = "Keymap Cheatsheet", icon = "󰋖 " },
        { "<leader>ch", desc = "Keymap Cheatsheet", icon = "󰋖 " },

```

- Uses `preset = "helix"` with `win = { border = "single" }` so the popup matches Neovim's sharp single-border chrome.
- Registers every `<leader>` group (`a`, `b`, `c`, `cb`, `d`, `f`, `g`, `h`, `q`, `s`, `t`, `T`, `u`, `w`), individual quickfix/file-rename descriptions (`<leader>qf`, `<leader>qF`, `<leader>cF`, `<leader>cR`), cheatsheet entries (`<leader>?`, `<leader>ch`), and `mini.ai` textobject hints (`a`/`i` + `af`..`it`).

---

### 2. In-Panel Quickfix Actions in `trouble.nvim` (`Lines 7-18`, `87-115`)

**Source:** `lua/plugins/tools.lua (Lines 7-18, 90-112)`

```lua {linenos=true, linenostart=7}
local function trouble_quickfix(view, ctx)
  if ctx.item then
    view:jump(ctx.item)
    vim.schedule(function()
      if _G.atomic_quickfix then
        _G.atomic_quickfix()
      else
        vim.lsp.buf.code_action({ apply = true })
      end
    end)
  end
end

-- ...
    opts = {
      focus = true,
      win = { border = "single" },
      keys = {
        -- 1-click / 1-key quick fix directly from inside Trouble!
        qf = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action for item",
        },
        a = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action for item",
        },
        ["<M-CR>"] = {
          action = trouble_quickfix,
          desc = "Quick Fix (Alt+Enter)",
        },
        ["<leader>ca"] = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action",
        },
      },
    },
```

Inside the Trouble diagnostic panel (`<leader>tt` / `<leader>td` / `<leader>tQ`), pressing **`qf`**, **`a`**, **`<M-CR>`**, or **`<leader>ca`** on any item invokes the shared `trouble_quickfix(view, ctx)` helper: it jumps directly to the item's location (`view:jump(ctx.item)`) and triggers `_G.atomic_quickfix()` on the next tick so you can resolve errors directly from the Problems panel.

---

### 3. Aerial, Undotree, Persistence, Inc-Rename & Dressing (`Lines 125-252`)

- **Aerial (`Lines 125-144`)**: Right-hand symbol outline (`min_width = 28`, `default_direction = "prefer_right"`, backends `treesitter`, `lsp`, `markdown`, `man`), toggled via `<leader>at` or `<leader>cs`.
- **Undotree (`Lines 152-156`)**: Branching undo history browser (`<leader>ut`).
- **Persistence (`Lines 164-175`)**: Auto-saves sessions on `BufReadPre`; restore cwd (`<leader>qs`), last (`<leader>ql`), or stop (`<leader>qd`).
- **Inc-Rename (`Lines 185-190`)**: Live incremental rename command `:IncRename <new_name>` (alongside `<leader>cr` mapped to `vim.lsp.buf.rename` with `dressing.nvim`'s single-border floating input).
- **Guess-Indent & Todo-Comments (`Lines 198-224`)**: Auto-detects buffer tabs vs spaces and highlights `TODO` / `FIXME` / `HACK` / `NOTE` / `BUG` tags.
- **Dressing (`Lines 233-252`)**: Styles `vim.ui.input` with `border = "single"` at cursor position, disables its own select UI (`select.enabled = false`), and delegates `vim.ui.select = Snacks.picker.select`.

---

### 4. Zero-Friction Root Editing with `vim-suda` (`Lines 261-268`)

`vim.g.suda_smart_edit = 1` automatically handles read-only root-owned system files seamlessly, and `<leader>W` writes any buffer via `:w suda://%`.

---

### 5. Section Headers & Banners with `comment-box.nvim` (`Lines 274-389`)

**Source:** `lua/plugins/tools.lua (Lines 317-388)`

```lua {linenos=true, linenostart=317}
    config = function(_, opts)
      local cb = require("comment-box")
      cb.setup(opts)

      -- Register Custom Style 23: Equals Banner (Adapted === with no side vertical borders)
      -- Formats as:
      --   # =====================================================================
      --   # COMMENT CONTENT
      --   # =====================================================================
      local cat = require("comment-box.catalog")
      cat.boxes[23] = {
        top          = "=",
        bottom       = "=",
        left         = " ",
        right        = " ",
        top_left     = "=",
        top_right    = "=",
        bottom_left  = "=",
        bottom_right = "=",
      }

      -- Enable <CR> inside the visual catalog (:CBcatalog) to select and apply style directly
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "comment-box",
        callback = function(args)
          -- Set interactive <CR> keymap inside the catalog window
          vim.keymap.set("n", "<CR>", function()
            local cursor = vim.api.nvim_win_get_cursor(0)
            local lnum = cursor[1]
            local style_num = nil
            local is_line_cat = false

            -- Check if cursor is in LINES section (BOXES appears before LINES;
            -- check BOXES first so the top "BOXES & LINES" header resolves cleanly)
            local buf_lines = vim.api.nvim_buf_get_lines(args.buf, 0, lnum, false)
            for _, l in ipairs(buf_lines) do
              if l:find("BOXES") then
                is_line_cat = false
              elseif l:find("LINES") then
                is_line_cat = true
              end
            end

            -- Find closest style number above cursor
            for i = lnum, 1, -1 do
              local text = vim.api.nvim_buf_get_lines(args.buf, i - 1, i, false)[1] or ""
              local num = text:match("^%s*(%d+)%s*%-")
              if num then
                style_num = tonumber(num)
                break
              end
            end

            if style_num then
              -- Close catalog window
              pcall(function()
                require("comment-box.catalog_view").close()
              end)
              -- Apply style to active buffer
              if is_line_cat then
                vim.cmd("CBllline " .. style_num)
              else
                vim.cmd("CBlabox " .. style_num)
              end
              vim.notify("Applied Comment Box style " .. style_num, vim.log.levels.INFO)
            else
              vim.notify("Move cursor to a style in the catalog and press <CR>", vim.log.levels.WARN)
            end
          end, { buffer = args.buf, silent = true, desc = "Apply selected style to buffer" })
        end,
      })
    end,
```

Atomic Neovim v2 enhances **`LudoPinelli/comment-box.nvim`** with three custom capabilities across `tools.lua` and `lua/core/keymaps.lua`:
1. **Custom Style 23 — Equals Banner (`===`, `Lines 326-336`)**: Registered directly in `require("comment-box.catalog").boxes[23]` with `=` top/bottom borders and open sides:
   ```python
   # =====================================================================
   #   COMMENT CONTENT
   # =====================================================================
   ```
   Apply instantly in Normal or Visual mode with `<leader>cbe` / `<leader>cb=` (`:CBlabox 23`) or centered with `<leader>cbE` (`:CBcabox 23`).
2. **Interactive Style Picker (`<leader>cbs`, `_G.atomic_comment_box_picker` in `keymaps.lua` Lines 630–690)**: Captures Normal or live Visual range (`vim.fn.line("v")` / `vim.fn.line(".")`), opens a `vim.ui.select` (`Snacks.picker.select`) dialog previewing popular box and line styles (with Style 23 at the top), and applies your choice immediately on `<CR>`.
3. **Interactive `:CBcatalog` Selection (`<leader>cbS`, `Lines 339-387`)**: A `FileType comment-box` autocmd binds `<CR>` inside `:CBcatalog` so it detects whether the cursor is under `BOXES` or `LINES`, extracts the closest style number above the cursor (`^%s*(%d+)%s*-`), closes the catalog via `comment-box.catalog_view.close()`, and executes `CBllline <n>` or `CBlabox <n>` on the active buffer.

---

## ⌨️ Complete Keymap Reference (`lua/core/keymaps.lua` + `tools.lua`)

| Keybinding | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>tt` | Normal | `:Trouble diagnostics toggle` | Toggle workspace diagnostics panel |
| `<leader>td` | Normal | `:Trouble diagnostics toggle filter.buf=0` | Toggle current buffer diagnostics |
| `<leader>tq` | Normal / Visual | `_G.atomic_quickfix()` | Apply/pick LSP code action on current line |
| `<leader>tQ` | Normal | `:Trouble qflist toggle` | Toggle Trouble Vim quickfix list (`:copen`) |
| `qf` / `a` / `<M-CR>` / `<leader>ca` | Inside Trouble | `trouble_quickfix()` | Jump to Trouble item & invoke `_G.atomic_quickfix()` |
| `<leader>ti` / `gl` | Normal | `vim.diagnostic.open_float()` | Show floating line diagnostic details |
| `<leader>tn` / `<leader>tp` | Normal | `vim.diagnostic.jump()` | Jump to next / previous diagnostic error |
| `<leader>at` / `<leader>cs` | Normal | `:AerialToggle` | Toggle code structure outline sidebar |
| `<leader>ut` | Normal | `:UndotreeToggle` | Toggle visual branching undo history tree |
| `<leader>cr` | Normal | `vim.lsp.buf.rename()` | Rename symbol across project (`dressing.nvim`) |
| `<leader>qs` / `<leader>ql` / `<leader>qd` | Normal | `persistence` | Restore cwd / Restore last / Stop auto-save session |
| `<leader>W` | Normal | `:w suda://%` | Save file with root sudo permissions |
| `<leader>cbs` | Normal / Visual | `_G.atomic_comment_box_picker()` | Interactive Comment Box style dialog (`<CR>` applies) |
| `<leader>cbS` | Normal | `:CBcatalog` | Full visual catalog showcase (`<CR>` applies style) |
| `<leader>cbe` / `<leader>cb=` | Normal / Visual | `:CBlabox 23` | Apply Equals Banner (`===`, left adapted) |
| `<leader>cbE` | Normal / Visual | `:CBcabox 23` | Apply Centered Equals Banner (`===`, adapted) |
| `<leader>cba` / `<leader>cbb` | Normal / Visual | `:CBlabox` / `:CBllbox` | Adapted box / Fixed 60-col rounded box |
| `<leader>cbc` / `<leader>cbC` | Normal / Visual | `:CBccbox` / `:CBcabox` | Centered fixed box / Centered adapted box |
| `<leader>cbh` | Normal / Visual | `:CBllbox 7` | Heavy double-border box (Style 7) |
| `<leader>cbt` / `<leader>cbT` | Normal / Visual | `:CBllline` / `:CBccline` | Titled divider line (left / centered) |
| `<leader>cbl` | Normal | `:CBline` | Plain horizontal separator line |
| `<leader>cbd` / `<leader>cby` | Normal / Visual | `:CBd` / `:CBy` | Delete box (keep text) / Yank text inside box |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["User Keypress (<leader>)"] --> B["which-key.nvim (helix + single border)"]
    
    C["Code Diagnostics"] --> D["trouble.nvim (Problems Panel + qf/a/<M-CR> Quickfix)"]
    C --> E["todo-comments.nvim (Inline Badges)"]
    
    F["Buffer Structure"] --> G["aerial.nvim (Right Symbol Tree)"]
    H["Edit History"] --> I["undotree (Visual Branching Tree)"]
    
    J["LSP Refactor (<leader>cr / <leader>tq)"] --> K["dressing.nvim + _G.atomic_quickfix"]
    L["System File Editing"] --> M["vim-suda (Root Elevation)"]
    N["Section Headers (<leader>cb*)"] --> O["comment-box.nvim (Picker + Style 23 + Catalog <CR>)"]
```
