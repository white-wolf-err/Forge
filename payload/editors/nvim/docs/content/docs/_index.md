---
weight: 10
title: "Overview"
description: "6-tier architectural overview, core engineering principles, and module directory for Atomic Neovim v2."
icon: "dashboard"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

Welcome to the technical architecture guide for **Atomic Neovim v2**. This documentation explains the structural decisions, runtime order, language servers, UI highlight engine, and ergonomic keybindings that shape the editor under `/home/atomic/.config/nvim`.

Every module is documented with its complete live source file, a breakdown of its internal mechanics, and the rationale behind its configuration.

---

## The 6-Tier Architecture

Atomic Neovim v2 is organized into six tiers. Foundational tiers provide editor stability, Neovim 0.12+ AST shims, and remote clipboard hooks, while higher tiers layer on UI refinement, language intelligence, and developer workflows.

```mermaid
flowchart TD
    subgraph Tier1["Tier 1: Architecture & Foundation"]
        direction LR
        I["init.lua"] --> O["options.lua & remote_clipboard"]
        O --> A["autocmds.lua"]
        A --> TS["treesitter_compat.lua"]
    end

    subgraph Tier2["Tier 2: Visual System"]
        direction LR
        C["colorscheme.lua"] --> UI["ui.lua + lualine-transparent.lua"]
    end

    subgraph Tier3["Tier 3: Navigation & Search"]
        direction LR
        S["search.lua (Snacks Picker, Grug-far)"] --> E["explorer.lua (Neo-tree, Oil)"]
        E --> N["navigation.lua (Flash, Harpoon, Multicursor)"]
    end

    subgraph Tier4["Tier 4: Code Intelligence"]
        direction LR
        TC["treesitter.lua"] --> CMP["completion.lua (Blink.cmp Rust)"]
        CMP --> L["languages.lua (Mason, Native LSP, JDTLS, Ruff 180, Lint)"]
    end

    subgraph Tier5["Tier 5: Developer Workflows"]
        direction LR
        G["git.lua (Gitsigns, Diffview)"] --> D["dap.lua (DAP & UI)"]
        D --> TST["test.lua (Neotest)"]
        TST --> TLS["tools.lua (Which-Key, Trouble, Aerial, Comment-Box)"]
    end

    subgraph Tier6["Tier 6: Discovery & Reference"]
        direction LR
        KM["keymaps.lua (Central Registry)"] <--> CS["cheatsheet.lua (Masonry Modal)"]
    end

    Tier1 --> Tier2
    Tier2 --> Tier3
    Tier3 --> Tier4
    Tier4 --> Tier5
    Tier5 --> Tier6
```

---

## Core Engineering Decisions

### 1. Zero Bloat and Fast Cold Starts
- **Bytecode Caching**: Enabled on line 2 of `init.lua` via `vim.loader.enable()`, caching compiled LuaJIT bytecode under `stdpath("cache") .. "/luac"`.
- **Aggressive Plugin Pruning**: **25** legacy built-in Vim plugins (including `netrw`, `tohtml`, `tarPlugin`, `zipPlugin`, `matchit`, and `tutor`) are disabled in `rtp` (`init.lua` lines 41–67).
- **Lazy Execution**: Every plugin specification defaults to `lazy = true`, binding plugins to filetypes, commands, or keybind triggers (`BufReadPre`, `BufNewFile`, `VeryLazy`, `InsertEnter`).

### 2. Upstream Neovim Native APIs
- **Native LSP Engine**: Uses Neovim 0.11+ native `vim.lsp.config()` and `vim.lsp.enable()` APIs alongside a hardened `nvim-jdtls` launcher and **180-column Ruff** Python formatting (`append_args = { "--line-length", "180" }`).
- **Tree-Sitter Modern Guards**: Checks `nvim-treesitter.info` and runtime `.so` paths with `ts_parsers.configs[lang]` guards so `snacks_notif`, `atomic_cheatsheet`, and plain text buffers never trigger unsupported-language warnings, backed by `core.treesitter_compat`.
- **Rust Completion & Smart `<CR>`**: Powered by `blink.cmp` (`prefer_rust`) with `preselect = true`, `auto_insert = false`, `["<CR>"] = { "select_and_accept", "fallback" }`, and Normal-mode `<CR>` completion acceptance in `keymaps.lua`.

### 3. Tactile Visual Clarity
- **Uniform Single Borders & Recessed Sidebars**: Enforces `winborder = "single"` globally while `ui.lua` and `explorer.lua` derive luminance-aware recessed sidebar/float shades (`0.82` dark / `0.93` light) and Atom-colored `BlinkCmpKind*` pills.
- **Dynamic 5-Style Statusline & Transparency**: Switch statusline aesthetics on the fly (`:LLStyle 1` through `:LLStyle 5`, persisted to `lualine_style.txt`) while `lualine-transparent.lua` keeps sections `b` and `c` transparent across all modes.
- **Comment Box & In-Panel Quickfix**: Includes Custom Style 23 Equals Banner (`<leader>cbe` / `<leader>cb=`), interactive style picker (`<leader>cbs`), `<CR>` selection inside `:CBcatalog` (`<leader>cbS`), and Trouble in-panel quickfix keys (`qf`, `a`, `<M-CR>`, `<leader>ca`) wired to `_G.atomic_quickfix()`.

---

## Documentation Sections

- [**Startup & Bootstrap (`init.lua`)**](/docs/architecture/init/) — Initialization sequence, leader keys, loader caching, and `lazy.nvim` bootstrap.
- [**Core Options & Remote Clipboard**](/docs/architecture/options/) — Typography, window geometry, 4-space indent standard, and SSH/tmux/Wayland OSC 52 clipboard sync.
- [**Autocommands & Window Logic**](/docs/architecture/autocmds/) — High-contrast yank flash, cursor restoration, comment continuation stripping, and terminal cleanup.
- [**TreeSitter Neovim 0.12+ Shim**](/docs/architecture/treesitter_compat/) — Query directive/predicate shims and `"except*"` query sanitization.
- [**Colorschemes & Theme Picker**](/docs/ui/colorscheme/) — Persistent theme state, curated themes, and interactive `Snacks.picker` chooser.
- [**5-Style Lualine & Transparency**](/docs/ui/statusline/) — Switchable statusline styles (`:LLStyle 1..5`) and `lualine-transparent.lua`.
- [**LSP, Conform & JDTLS Engine**](/docs/code/languages/) — Native Neovim 0.11+ LSPs, Ruff 180-column formatting, JDTLS guards, and customization templates.
- [**Productivity Tools & Comment-Box**](/docs/workflow/tools/) — Which-Key specs, Trouble in-panel quickfixes, Comment Box Style 23, `<leader>cbs` picker, and `:CBcatalog` `<CR>`.
- [**Master Keymap Reference**](/docs/reference/keymaps/) — Complete bindings in `lua/core/keymaps.lua` including `_G.atomic_quickfix`, `_G.atomic_fix_all`, and all workflows.

---

## Local Preview

To preview this documentation locally with instant hot-reloading:

```bash
cd ~/.config/nvim/docs
hugo server -D
```

Open `http://127.0.0.1:1313` in your web browser. Any edits made to the Markdown files will hot-reload in real time.

For a strict production build:

```bash
cd ~/.config/nvim/docs
hugo --gc --minify
xdg-open public/index.html
```
