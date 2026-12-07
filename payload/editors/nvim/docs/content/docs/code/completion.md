---
weight: 420
title: "Blink.cmp & LuaSnip Completion"
description: "Rust fuzzy matcher, preselect + select_and_accept, Normal-mode <CR> acceptance, Atom pill styling, and 3,000+ snippets."
icon: "auto_awesome"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

Code completion in Atomic Neovim v2 is engineered around **`saghen/blink.cmp`** inside **`lua/plugins/completion.lua` (180 lines)**, featuring a native Rust fuzzy-matching core, LuaSnip snippet expansion, and NvChad's signature "Atom Colored" pill menu layout.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/completion.lua` | Rust fuzzy matcher, LSP sources, and snippet expansion |
| **Line Count** | 180 lines | High-performance completion configuration with NvChad aesthetics |
| **Primary Plugins** | `saghen/blink.cmp`, `L3MON4D3/LuaSnip`, `rafamadriz/friendly-snippets` | Rust binary matcher + Lua snippet engine + VSCode snippets |
| **Fuzzy Matching Core** | Native Rust (`prefer_rust`) | Sub-1ms fuzzy filtering without Lua garbage collector pauses |
| **Visual Architecture** | NvChad "Atom Colored" | `[ ICON_PILL ] [ label ] [ Kind_Text ]` 3-column pill layout with `"single"` borders |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/completion.lua`. Use the copy button in the top-right corner to copy the configuration directly.

**Source:** `lua/plugins/completion.lua`

```lua {linenos=true}
-- lua/plugins/completion.lua
-- Rust-powered autocompletion (blink.cmp) + Snippet engine (LuaSnip)
-- Styled with NvChad's "Atom Colored" completion menu aesthetic:
--   [ COLORED_ICON ] [ label ] [ Kind ]
-- with colored kind-icon background pills and clean single-border docs.

-- ── NvChad-style LSP Kind Icons ────────────────
-- Exact icon set from NvChad's lspkind module for visual consistency
local kind_icons = {
  Namespace = "󰌗",
  Text = "󰉿",
  Method = "󰆧",
  Function = "󰆧",
  Constructor = "",
  Field = "󰜢",
  Variable = "󰀫",
  Class = "󰠱",
  Interface = "",
  Module = "",
  Property = "󰜢",
  Unit = "󰑭",
  Value = "󰎠",
  Enum = "",
  Keyword = "󰌋",
  Snippet = "",
  Color = "󱓻",
  File = "󰈚",
  Reference = "󰈇",
  Folder = "󰉋",
  EnumMember = "",
  Constant = "󰏿",
  Struct = "󰙅",
  Event = "",
  Operator = "󰆕",
  TypeParameter = "󰊄",
}

return {
-- ─────────────────────────────────────────────
-- ◈ LUASNIP
--   Snippet Expansion Engine
--   Provides 3000+ VS Code-compatible snippets
--   for all languages
-- ─────────────────────────────────────────────
  {
    "L3MON4D3/LuaSnip",
    version = "v2.*",
    build = "make install_jsregexp",
    dependencies = {
      "rafamadriz/friendly-snippets",
    },
    config = function()
      require("luasnip.loaders.from_vscode").lazy_load()
    end,
  },

-- ─────────────────────────────────────────────
-- ◈ BLINK.CMP
--   Rust-Powered Completion Engine
--   Fastest completion in the Neovim ecosystem
--   (sub-1ms fuzzy matching)
--   Styled with NvChad's "Atom Colored" menu
--   layout
-- ─────────────────────────────────────────────
  {
    "saghen/blink.cmp",
    version = "1.*",
    build = "cargo build --release",
    dependencies = { "L3MON4D3/LuaSnip" },
    event = "InsertEnter",
    opts = {
      -- ── Snippet Engine ───────────────────────
      snippets = { preset = "luasnip" },

      -- ── Fuzzy Matching ───────────────────────
      fuzzy = { implementation = "prefer_rust" },

      -- ── Appearance ───────────────────────────
      appearance = { nerd_font_variant = "mono" },

      -- ── Sources ──────────────────────────────
      sources = {
        default = { "lazydev", "lsp", "path", "snippets", "buffer" },
        providers = {
          lazydev = {
            name = "LazyDev",
            module = "lazydev.integrations.blink",
            score_offset = 100, -- Prioritize Neovim API completions in Lua files
          },
        },
      },

      -- ── Keymaps ──────────────────────────────
      -- Completion keybinds will be configured during the central keymaps phase.
      -- Planned bindings: <CR> accept, <Tab>/<S-Tab> navigate, <C-space> trigger,
      -- <C-e> cancel, <C-b>/<C-f> scroll docs.
      keymap = {
        preset = "enter",
        ["<CR>"] = { "select_and_accept", "fallback" },
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      },

      -- ── Completion Menu ──────────────────────
      completion = {
        list = {
          selection = {
            preselect = true,
            auto_insert = false,
          },
        },
        -- No ghost text (clean editor, no visual noise)
        ghost_text = { enabled = false },

        -- Auto-brackets: completing `print` auto-adds `()`
        accept = { auto_brackets = { enabled = true } },

        -- ── Documentation Window ───────────────
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 150,
          window = {
            border = "single",
            scrollbar = false,
          },
        },

        -- ── Menu Styling (NvChad "Atom Colored" Aesthetic) ────
        -- Layout: [ ICON_PILL ] [ label ] [ Kind_Text ]
        -- The kind_icon gets padded with spaces to create the "pill" look,
        -- and uses the kind's highlight group for a colored background effect.
        menu = {
          scrollbar = false,
          border = "single",
          draw = {
            padding = { 0, 1 },
            columns = {
              { "kind_icon" },
              { "label" },
              { "kind" },
            },
            components = {
              kind_icon = {
                text = function(ctx)
                  local icon = kind_icons[ctx.kind] or "󰈚"
                  return " " .. icon .. " " -- Padded pill style
                end,
                highlight = function(ctx)
                  return "BlinkCmpKind" .. ctx.kind
                end,
              },
              kind = {
                text = function(ctx)
                  return ctx.kind
                end,
                highlight = function(_)
                  return "Comment" -- Subtle, dimmed kind text (NvChad atom style)
                end,
              },
            },
          },
        },
      },

      -- ── Signature Help ───────────────────────
      -- Shows function parameter hints as you type (active param highlighted)
      signature = {
        enabled = true,
        window = {
          show_documentation = true,
          border = "single",
        },
      },

      -- ── Cmdline Completion ───────────────────
      -- Completion also works in the command line (`:`)
      cmdline = { enabled = true },
    },
  },
}
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. The Rust Fuzzy Matching Paradigm & Snippet Engine (`Lines 45-80`)

**Source:** `lua/plugins/completion.lua (Lines 65-80)`

```lua {linenos=true, linenostart=65}
  {
    "saghen/blink.cmp",
    version = "1.*",
    build = "cargo build --release",
    dependencies = { "L3MON4D3/LuaSnip" },
    event = "InsertEnter",
    opts = {
      -- ── Snippet Engine ───────────────────────
      snippets = { preset = "luasnip" },

      -- ── Fuzzy Matching ───────────────────────
      fuzzy = { implementation = "prefer_rust" },

      -- ── Appearance ───────────────────────────
      appearance = { nerd_font_variant = "mono" },

```

- **`LuaSnip` + `friendly-snippets` (`Lines 45-55`)**: Loads 3,000+ VS Code-compatible snippets lazily via `require("luasnip.loaders.from_vscode").lazy_load()` with `jsregexp` support.
- **`prefer_rust` (`Line 76`)**: Compiles a native Rust fuzzy matcher (`cargo build --release`), executing scoring and filtering in machine code in sub-millisecond latency.

---

### 2. Multi-Source Pipeline & Priority Offsets (`Lines 81-91`)

**Source:** `lua/plugins/completion.lua (Lines 81-91)`

```lua {linenos=true, linenostart=81}
      -- ── Sources ──────────────────────────────
      sources = {
        default = { "lazydev", "lsp", "path", "snippets", "buffer" },
        providers = {
          lazydev = {
            name = "LazyDev",
            module = "lazydev.integrations.blink",
            score_offset = 100, -- Prioritize Neovim API completions in Lua files
          },
        },
      },
```

Blink queries five sources in parallel:
- **`lazydev` (`score_offset = 100`)**: Boosts Neovim Lua API completions (`vim.api.*`, `vim.uv.*`) when editing Neovim configs.
- **`lsp`**: Queries attached LSP daemons (`gopls`, `basedpyright`, `ruff`, `jdtls`, `lua_ls`, `clangd`, etc.).
- **`path`**, **`snippets`**, and **`buffer`**: Filesystem paths, LuaSnip expansions, and visible buffer words.

---

### 3. Ergonomic `<CR>` Acceptance & Preselection (`Lines 97-111` + `keymaps.lua`)

**Source:** `lua/plugins/completion.lua (Lines 97-111)`

```lua {linenos=true, linenostart=97}
      keymap = {
        preset = "enter",
        ["<CR>"] = { "select_and_accept", "fallback" },
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      },

      -- ── Completion Menu ──────────────────────
      completion = {
        list = {
          selection = {
            preselect = true,
            auto_insert = false,
          },
        },
```

- **`preselect = true` & `auto_insert = false` (`Lines 107-110`)**: Always pre-highlights the top-ranked candidate without mutating buffer text prematurely as you scroll.
- **`["<CR>"] = { "select_and_accept", "fallback" }` (`Line 99`)**: Pressing `<CR>` in Insert mode accepts the preselected or highlighted completion item cleanly—or inserts a normal newline if the popup isn't shown.
- **Normal-Mode `<CR>` Smart Accept (`lua/core/keymaps.lua` Lines 151–161)**: Even after exiting back to Normal mode while a completion popup remains visible, pressing `<CR>` checks `vim.fn.pumvisible() == 1` (`<C-y>`) and `blink.cmp.is_visible()` (`cmp.select_and_accept()`), falling back to standard `<CR>` downward line motion when closed.

---

### 4. NvChad "Atom Colored" Menu Architecture & Signature Help (`Lines 113-177`)

**Source:** `lua/plugins/completion.lua (Lines 132-162)`

```lua {linenos=true, linenostart=132}
        menu = {
          scrollbar = false,
          border = "single",
          draw = {
            padding = { 0, 1 },
            columns = {
              { "kind_icon" },
              { "label" },
              { "kind" },
            },
            components = {
              kind_icon = {
                text = function(ctx)
                  local icon = kind_icons[ctx.kind] or "󰈚"
                  return " " .. icon .. " " -- Padded pill style
                end,
                highlight = function(ctx)
                  return "BlinkCmpKind" .. ctx.kind
                end,
              },
              kind = {
                text = function(ctx)
                  return ctx.kind
                end,
                highlight = function(_)
                  return "Comment" -- Subtle, dimmed kind text (NvChad atom style)
                end,
              },
            },
          },
        },
```

- **Kind Icon Pill**: Pads each LSP kind icon (`" " .. icon .. " "`) and binds it to `BlinkCmpKind<Kind>` (derived dynamically with 18% alpha mix in `lua/plugins/ui.lua`).
- **Uniform Single Borders**: `menu.border`, `documentation.window.border`, and `signature.window.border` all enforce `"single"`.
- **`auto_brackets = true` + `ghost_text = false` (`Lines 113-116`)**: Automatically appends `()` on function completions while keeping inline text clean.
- **`cmdline = { enabled = true }` (`Line 177`)**: Brings fast completion into `:` command-line mode as well.

---

## ⌨️ Complete Keymap Reference

| Keybinding | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<CR>` | Insert | `select_and_accept` / `fallback` | Accept preselected/highlighted item, or insert newline |
| `<CR>` | Normal | `keymaps.lua` smart `<CR>` | Accept visible `blink.cmp` / `pumvisible` menu, or move down line |
| `<Tab>` | Insert | `select_next` / `snippet_forward` / `fallback` | Move to next completion or jump to next snippet tabstop |
| `<S-Tab>` | Insert | `select_prev` / `snippet_backward` / `fallback` | Move to previous completion or previous snippet tabstop |
| `<C-Space>` | Insert | `enter` preset trigger | Manually trigger / reopen completion menu |
| `<C-e>` | Insert | `enter` preset hide | Dismiss completion menu without accepting |
| `<C-b>` / `<C-f>` | Insert | `enter` preset scroll docs | Scroll completion documentation popup up / down |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["Insert Mode Keystroke"] --> B["Blink.cmp Engine"]
    B --> C["Rust Binary Fuzzy Matcher"]
    
    C --> S1["LSP Server (languages.lua)"]
    C --> S2["LazyDev (Neovim APIs +100)"]
    C --> S3["LuaSnip (friendly-snippets)"]
    C --> S4["Filesystem Path / Buffer"]
    
    B --> D["NvChad Atom Menu Renderer (border: single)"]
    D --> D1["[ ICON_PILL ] (BlinkCmpKind*)"]
    D --> D2["[ Symbol Label ] (Code Font)"]
    D --> D3["[ Kind Text ] (Comment)"]
    
    B --> E["Signature Help & Docs (border: single)"]
```
