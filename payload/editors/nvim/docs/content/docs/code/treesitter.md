---
weight: 410
title: "TreeSitter Syntax & Textobjects"
description: "Modern nvim-treesitter.info and ts_parsers.configs guards, AST select/move/swap textobjects, autotag, and sticky context."
icon: "account_tree"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

Syntax highlighting and structural code comprehension in Atomic Neovim v2 are powered by **TreeSitter** incremental syntax parsers inside **`lua/plugins/treesitter.lua` (226 lines)**. Rather than legacy regex scanning, TreeSitter builds a live Concrete/Abstract Syntax Tree in memory for highlighting, indentation, AST motions, auto-closing tags, and sticky scope headers.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/treesitter.lua` | TreeSitter parser lifecycle, AST textobjects, autotagging, and context |
| **Line Count** | 226 lines | Modern Neovim 0.11+ / 0.12+ compliant parser orchestration |
| **Primary Plugins** | `nvim-treesitter`, `nvim-treesitter-textobjects`, `nvim-ts-autotag`, `nvim-treesitter-context` | Full syntax engine, AST motion bindings, JSX/HTML pairing, and sticky scope |
| **Architecture Role** | Tier 4: Code Intelligence | Serves as the structural substrate for syntax, folding, indent, and motion |
| **Compatibility Layer** | `lua/core/treesitter_compat.lua` | Self-healing query predicate & `"except*"` sanitizer for Neovim 0.12+ |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/treesitter.lua`. Use the copy button in the top-right corner to copy the configuration directly.

**Source:** `lua/plugins/treesitter.lua`

```lua {linenos=true}
-- lua/plugins/treesitter.lua
-- AST-powered Syntax Highlighting, Smart Textobjects, Auto-tagging & Minimal Sticky Context
--
-- nvim-treesitter master branch (2025+) removed the old `nvim-treesitter.configs` module.
-- Highlight & indent are now Neovim-native. Parser installation uses the new API.
-- Textobject keymaps are set up directly via nvim-treesitter-textobjects' new module API.

-- Parsers we always want installed
local ensure_parsers = {
  "bash",
  "c",
  "cpp",
  "diff",
  "go",
  "html",
  "css",
  "hyprlang",
  "java",
  "javascript",
  "json",
  "lua",
  "luadoc",
  "markdown",
  "markdown_inline",
  "python",
  "query",
  "regex",
  "rust",
  "sql",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    build = ":TSUpdate",
    event = { "BufReadPost", "BufNewFile" },
    cmd = { "TSUpdate", "TSInstall", "TSLog" },
    dependencies = {
      "nvim-treesitter/nvim-treesitter-textobjects",
    },
    config = function()
      -- Auto-install any missing parsers from our list
      local ok_info, ts_info = pcall(require, "nvim-treesitter.info")
      local installed = ok_info and ts_info.installed_parsers and ts_info.installed_parsers() or {}
      local installed_set = {}
      for _, lang in ipairs(installed) do
        installed_set[lang] = true
      end
      local to_install = {}
      for _, lang in ipairs(ensure_parsers) do
        if not installed_set[lang] then
          local runtime_parser = vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", false)
          if #runtime_parser > 0 then
            installed_set[lang] = true
          else
            table.insert(to_install, lang)
          end
        end
      end
      if #to_install > 0 then
        pcall(function()
          vim.cmd("TSInstall " .. table.concat(to_install, " "))
        end)
      end

      -- Auto-install parser when entering a buffer with no parser
      -- Only attempts install for languages nvim-treesitter actually supports
      -- (avoids warnings for plugin filetypes like snacks_notif, atomic_cheatsheet, .txt, etc.)
      local ts_parsers_ok, ts_parsers = pcall(require, "nvim-treesitter.parsers")
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("ts-auto-install", { clear = true }),
        callback = function(args)
          local ft = vim.bo[args.buf].filetype
          if ft == "" then
            return
          end
          -- Map filetype to parser name (they're usually the same)
          local lang = vim.treesitter.language.get_lang(ft)
          if not lang then
            return
          end
          -- Already installed? skip
          if installed_set[lang] then
            return
          end
          -- Check if the parser binary already exists on disk
          local runtime_parser = vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", false)
          if #runtime_parser > 0 then
            installed_set[lang] = true
            return
          end
          -- Only attempt TSInstall if nvim-treesitter knows about this language
          -- This prevents warnings like "skipping unsupported language: snacks_notif"
          if ts_parsers_ok and ts_parsers.configs and ts_parsers.configs[lang] then
            pcall(function()
              vim.cmd("TSInstall " .. lang)
              installed_set[lang] = true
            end)
          end
        end,
      })

      -- Load treesitter compat shim for Neovim 0.12+ query predicate changes
      pcall(function()
        require("core.treesitter_compat").setup()
      end)

      -- ── Textobjects Setup ────────────────────────────────────────────
      -- Configure textobjects plugin (lookahead, set_jumps)
      require("nvim-treesitter-textobjects").setup({
        select = {
          lookahead = true,
        },
        move = {
          set_jumps = true,
        },
      })

      -- ── Textobject Selection Keymaps ──────────────────────────────────
      local select_textobject = require("nvim-treesitter-textobjects.select").select_textobject
      local select_maps = {
        ["af"] = { "@function.outer", "Select around function" },
        ["if"] = { "@function.inner", "Select inside function body" },
        ["ac"] = { "@class.outer", "Select around class/struct" },
        ["ic"] = { "@class.inner", "Select inside class/struct" },
        ["ai"] = { "@conditional.outer", "Select around conditional" },
        ["ii"] = { "@conditional.inner", "Select inside conditional" },
        ["al"] = { "@loop.outer", "Select around loop" },
        ["il"] = { "@loop.inner", "Select inside loop" },
        ["ab"] = { "@block.outer", "Select around block" },
        ["ib"] = { "@block.inner", "Select inside block" },
        ["aa"] = { "@parameter.outer", "Select around parameter" },
        ["ia"] = { "@parameter.inner", "Select inside parameter" },
      }
      for key, mapping in pairs(select_maps) do
        vim.keymap.set({ "x", "o" }, key, function()
          select_textobject(mapping[1])
        end, { desc = mapping[2] })
      end

      -- ── Textobject Movement Keymaps ───────────────────────────────────
      local move = require("nvim-treesitter-textobjects.move")
      local move_maps = {
        -- goto_next_start
        { "]f", "goto_next_start", "@function.outer", "Next function start" },
        { "]b", "goto_next_start", "@block.outer", "Next block start" },
        { "]c", "goto_next_start", "@class.outer", "Next class start" },
        { "]i", "goto_next_start", "@conditional.outer", "Next if-block start" },
        { "]l", "goto_next_start", "@loop.outer", "Next loop start" },
        { "]a", "goto_next_start", "@parameter.inner", "Next argument" },
        -- goto_next_end
        { "]F", "goto_next_end", "@function.outer", "Next function end" },
        { "]B", "goto_next_end", "@block.outer", "Next block end" },
        { "]C", "goto_next_end", "@class.outer", "Next class end" },
        { "]I", "goto_next_end", "@conditional.outer", "Next if-block end" },
        { "]L", "goto_next_end", "@loop.outer", "Next loop end" },
        -- goto_previous_start
        { "[f", "goto_previous_start", "@function.outer", "Previous function start" },
        { "[b", "goto_previous_start", "@block.outer", "Previous block start" },
        { "[c", "goto_previous_start", "@class.outer", "Previous class start" },
        { "[i", "goto_previous_start", "@conditional.outer", "Previous if-block start" },
        { "[l", "goto_previous_start", "@loop.outer", "Previous loop start" },
        { "[a", "goto_previous_start", "@parameter.inner", "Previous argument" },
        -- goto_previous_end
        { "[F", "goto_previous_end", "@function.outer", "Previous function end" },
        { "[B", "goto_previous_end", "@block.outer", "Previous block end" },
        { "[C", "goto_previous_end", "@class.outer", "Previous class end" },
        { "[I", "goto_previous_end", "@conditional.outer", "Previous if-block end" },
        { "[L", "goto_previous_end", "@loop.outer", "Previous loop end" },
      }
      for _, m in ipairs(move_maps) do
        vim.keymap.set({ "n", "x", "o" }, m[1], function()
          move[m[2]](m[3])
        end, { desc = m[4] })
      end

      -- ── Textobject Swap Keymaps ───────────────────────────────────────
      local swap = require("nvim-treesitter-textobjects.swap")
      vim.keymap.set("n", "<leader>cx", function()
        swap.swap_next("@parameter.inner")
      end, { desc = "Swap parameter with next" })
      vim.keymap.set("n", "<leader>cX", function()
        swap.swap_previous("@parameter.inner")
      end, { desc = "Swap parameter with previous" })
    end,
  },

  -- HTML / JSX / TSX / XML Auto-tag closing and renaming
  {
    "windwp/nvim-ts-autotag",
    event = { "BufReadPost", "BufNewFile" },
    opts = {},
  },

  -- Minimal Sticky Context Header (Never covers screen; max 3 lines)
  {
    "nvim-treesitter/nvim-treesitter-context",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      max_lines = 3,          -- Keep strictly minimal: at most 3 lines
      min_window_height = 20, -- Automatically disables on small window splits
      line_numbers = true,
      multiline_threshold = 1,
      trim_scope = "outer",
      mode = "cursor",
      separator = "─", -- Clean single line separator
      on_attach = function(buf)
        local ft = vim.bo[buf].filetype
        if ft == "markdown" or ft == "help" or ft == "text" or ft == "gitcommit" or ft == "" then
          return false
        end
        return true
      end,
    },
    -- Toggle function: `require("treesitter-context").toggle()`
    -- Keymap (e.g. <leader>th) will be registered in keymaps phase.
  },
}
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. Modern Neovim 0.11+ / 0.12+ TreeSitter API (`Lines 1-37`)

In older Neovim setups, configurations called `require("nvim-treesitter.configs").setup({ highlight = { enable = true } })`. Modern `nvim-treesitter` removed `nvim-treesitter.configs`, and Neovim 0.11+/0.12+ handle syntax highlighting and indentation natively via `vim.treesitter.start()`.

Atomic Neovim maintains an explicit `ensure_parsers` list of **27 core languages** (`bash`, `c`, `cpp`, `diff`, `go`, `html`, `css`, `hyprlang`, `java`, `javascript`, `json`, `lua`, `luadoc`, `markdown`, `markdown_inline`, `python`, `query`, `regex`, `rust`, `sql`, `toml`, `tsx`, `typescript`, `vim`, `vimdoc`, `xml`, `yaml`) and delegates AST motions directly to `nvim-treesitter-textobjects`.

---

### 2. Silent & Safe Parser Auto-Installation (`Lines 50-114`)

**Source:** `lua/plugins/treesitter.lua (Lines 50-114)`

```lua {linenos=true, linenostart=50}
      -- Auto-install any missing parsers from our list
      local ok_info, ts_info = pcall(require, "nvim-treesitter.info")
      local installed = ok_info and ts_info.installed_parsers and ts_info.installed_parsers() or {}
      local installed_set = {}
      for _, lang in ipairs(installed) do
        installed_set[lang] = true
      end
      local to_install = {}
      for _, lang in ipairs(ensure_parsers) do
        if not installed_set[lang] then
          local runtime_parser = vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", false)
          if #runtime_parser > 0 then
            installed_set[lang] = true
          else
            table.insert(to_install, lang)
          end
        end
      end
      if #to_install > 0 then
        pcall(function()
          vim.cmd("TSInstall " .. table.concat(to_install, " "))
        end)
      end

      -- Auto-install parser when entering a buffer with no parser
      -- Only attempts install for languages nvim-treesitter actually supports
      -- (avoids warnings for plugin filetypes like snacks_notif, atomic_cheatsheet, .txt, etc.)
      local ts_parsers_ok, ts_parsers = pcall(require, "nvim-treesitter.parsers")
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("ts-auto-install", { clear = true }),
        callback = function(args)
          local ft = vim.bo[args.buf].filetype
          if ft == "" then
            return
          end
          -- Map filetype to parser name (they're usually the same)
          local lang = vim.treesitter.language.get_lang(ft)
          if not lang then
            return
          end
          -- Already installed? skip
          if installed_set[lang] then
            return
          end
          -- Check if the parser binary already exists on disk
          local runtime_parser = vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", false)
          if #runtime_parser > 0 then
            installed_set[lang] = true
            return
          end
          -- Only attempt TSInstall if nvim-treesitter knows about this language
          -- This prevents warnings like "skipping unsupported language: snacks_notif"
          if ts_parsers_ok and ts_parsers.configs and ts_parsers.configs[lang] then
            pcall(function()
              vim.cmd("TSInstall " .. lang)
              installed_set[lang] = true
            end)
          end
        end,
      })

      -- Load treesitter compat shim for Neovim 0.12+ query predicate changes
      pcall(function()
        require("core.treesitter_compat").setup()
      end)
```

#### Solving Upstream API Changes & `snacks_notif` Warnings:
- **No Removed Legacy APIs**: Never calls removed `require("nvim-treesitter").get_installed()` or `parsers_registry.has_parser()`. Instead uses `pcall(require, "nvim-treesitter.info")` -> `ts_info.installed_parsers()`.
- **Runtime `.so` Binary Verification**: Both the startup check (Lines 60–65) and the `FileType` autocmd (Lines 95–99) inspect `vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", false)` so pre-installed or system-packaged parsers are never needlessly reinstalled.
- **No Plugin Buffer Warnings**: The `FileType` autocmd (`ts-auto-install`) verifies `ts_parsers_ok and ts_parsers.configs and ts_parsers.configs[lang]` before calling `TSInstall`, completely eliminating warnings for non-grammar filetypes such as `snacks_notif`, `atomic_cheatsheet`, or plain `.txt` buffers.
- **Defense-in-Depth Compat Shim (`Lines 112-114`)**: Re-runs `require("core.treesitter_compat").setup()` inside `pcall` after `nvim-treesitter` initializes.

---

### 3. Structural AST Textobjects: Select, Move & Swap (`Lines 118-193`)

**Source:** `lua/plugins/treesitter.lua (Lines 128-147)`

```lua {linenos=true, linenostart=128}
      local select_textobject = require("nvim-treesitter-textobjects.select").select_textobject
      local select_maps = {
        ["af"] = { "@function.outer", "Select around function" },
        ["if"] = { "@function.inner", "Select inside function body" },
        ["ac"] = { "@class.outer", "Select around class/struct" },
        ["ic"] = { "@class.inner", "Select inside class/struct" },
        ["ai"] = { "@conditional.outer", "Select around conditional" },
        ["ii"] = { "@conditional.inner", "Select inside conditional" },
        ["al"] = { "@loop.outer", "Select around loop" },
        ["il"] = { "@loop.inner", "Select inside loop" },
        ["ab"] = { "@block.outer", "Select around block" },
        ["ib"] = { "@block.inner", "Select inside block" },
        ["aa"] = { "@parameter.outer", "Select around parameter" },
        ["ia"] = { "@parameter.inner", "Select inside parameter" },
      }
      for key, mapping in pairs(select_maps) do
        vim.keymap.set({ "x", "o" }, key, function()
          select_textobject(mapping[1])
        end, { desc = mapping[2] })
      end
```

- **Lookahead Selection (`select.lookahead = true`)**: Typing `vaf` or `dif` automatically looks ahead on the line to find the next function if your cursor isn't inside one yet.
- **Jump List Integration (`move.set_jumps = true`)**: AST jumps (`]f`, `[f`, `]c`, `[c`) record entries in Neovim's jump list (`<C-o>` / `<C-i>`).
- **Argument Swapping (`Lines 186-192`)**: `<leader>cx` swaps the current parameter with the next (`swap_next`), and `<leader>cX` swaps with the previous (`swap_previous`).

---

### 4. Auto-Tagging & Minimal Sticky Context Header (`Lines 197-225`)

- **`nvim-ts-autotag` (`Lines 197-201`)**: Automatically closes and renames paired HTML, JSX, TSX, and XML tags.
- **`nvim-treesitter-context` (`Lines 204-225`)**: Pins at most `max_lines = 3` of the enclosing function/class signature at the top of windows at least `20` lines tall, disabled on `markdown`, `help`, `text`, `gitcommit`, and empty filetypes, and toggled via `<leader>th` in `lua/core/keymaps.lua`.

---

## ⌨️ Complete Keymap Reference

### Textobject Selection (Visual `x` and Operator-Pending `o` Modes)

| Key | Capture Group | Description | Example Usage |
| :--- | :--- | :--- | :--- |
| `af` / `if` | `@function.outer` / `@function.inner` | Around / Inside function | `vif` (select function body), `daf` (delete entire function) |
| `ac` / `ic` | `@class.outer` / `@class.inner` | Around / Inside class | `vac` (select class), `yac` (yank entire class) |
| `ai` / `ii` | `@conditional.outer` / `@conditional.inner` | Around / Inside if-else | `dii` (delete inside conditional branch) |
| `al` / `il` | `@loop.outer` / `@loop.inner` | Around / Inside loop | `cil` (rewrite loop body) |
| `ab` / `ib` | `@block.outer` / `@block.inner` | Around / Inside code block | `dib` (delete block contents) |
| `aa` / `ia` | `@parameter.outer` / `@parameter.inner` | Around / Inside parameter | `caa` (change argument and tidy comma) |

### AST Jumping, Swapping & Context

| Key | Mode | Movement / Action | Description |
| :--- | :--- | :--- | :--- |
| `]f` / `[f` | `n`, `x`, `o` | Next / Prev Function Start | Jump to start of function declaration |
| `]F` / `[F` | `n`, `x`, `o` | Next / Prev Function End | Jump to closing brace/end of function |
| `]b` / `[b` | `n`, `x`, `o` | Next / Prev Block Start | Jump to start of code block |
| `]B` / `[B` | `n`, `x`, `o` | Next / Prev Block End | Jump to end of code block |
| `]c` / `[c` | `n`, `x`, `o` | Next / Prev Class Start | Jump to next / previous class definition |
| `]C` / `[C` | `n`, `x`, `o` | Next / Prev Class End | Jump to end of class definition |
| `]i` / `[i` | `n`, `x`, `o` | Next / Prev Conditional Start | Jump to next / previous conditional start |
| `]I` / `[I` | `n`, `x`, `o` | Next / Prev Conditional End | Jump to next / previous conditional end |
| `]l` / `[l` | `n`, `x`, `o` | Next / Prev Loop Start | Jump to next / previous loop start |
| `]L` / `[L` | `n`, `x`, `o` | Next / Prev Loop End | Jump to next / previous loop end |
| `]a` / `[a` | `n`, `x`, `o` | Next / Prev Parameter | Jump to next / previous function argument |
| `<leader>cx` / `<leader>cX` | `n` | Swap Parameter Next / Prev | Swap current argument with next / previous |
| `<leader>th` | `n` | `treesitter-context.toggle()` | Toggle sticky context header (`keymaps.lua`) |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["Buffer Loaded (BufReadPost / FileType)"] --> B["ts-auto-install Guard (ts_parsers.configs[lang])"]
    B --> C["Neovim Native vim.treesitter.start()"]
    C --> D1["Native Highlighting & Indent"]
    C --> D2["nvim-treesitter-textobjects (af, if, ]f, cx)"]
    C --> D3["nvim-ts-autotag (HTML/JSX Auto Close)"]
    C --> D4["nvim-treesitter-context (Max 3-line Sticky Header)"]
    E["core.treesitter_compat"] -->|Shims predicates & strips except*| C
```
