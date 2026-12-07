---
weight: 330
title: "Precision Motion & Multi-Cursors"
description: "2-character Flash screen teleportation, 5-slot Harpoon 2 bookmarks, and vim-visual-multi concurrent editing."
icon: "flash_on"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

Atomic Neovim v2 provides three complementary spatial navigation engines inside **`lua/plugins/navigation.lua` (94 lines)**: **`folke/flash.nvim`** for 2-character screen teleportation, **`ThePrimeagen/harpoon`** (Harpoon 2) for zero-latency project bookmarking, and **`mg979/vim-visual-multi`** for concurrent multi-cursor edits.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/navigation.lua` | Precision motion tools, buffer pinning, and multi-cursor engine |
| **Line Count** | 94 lines | Focused configuration balancing muscle-memory motions |
| **Primary Plugins** | `folke/flash.nvim`, `ThePrimeagen/harpoon` (`harpoon2`), `mg979/vim-visual-multi` | Visual 2-char jumping, 5-slot file cache, and multi-cursor spawns |
| **Architecture Role** | Tier 3: In-Buffer & Cross-Window Motion | Eliminates excessive `j`/`k`/`w`/`b` repetitive navigation strokes |
| **Dependencies** | `nvim-lua/plenary.nvim` | Harpoon persistence and path utilities |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/navigation.lua`. Use the copy button in the top-right corner to copy the configuration directly.

**Source:** `lua/plugins/navigation.lua`

```lua {linenos=true}
-- lua/plugins/navigation.lua
-- Fast Motion: flash.nvim (screen teleportation) + harpoon2 (file bookmarks) + vim-visual-multi

return {
-- ─────────────────────────────────────────────
-- ◈ FLASH.NVIM
--   2-Character Screen Jump (Teleportation)
--   Press trigger key + 2 chars → every match
--   gets a unique label.
--   Press label = cursor teleports there
--   instantly.
-- ─────────────────────────────────────────────
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {
      -- Visual labels on matches
      labels = "asdfghjklqwertyuiopzxcvbnm",
      label = {
        uppercase = false,
        rainbow = { enabled = true, shade = 5 }, -- Multi-colored labels for easy distinction
      },
      -- Search mode configuration
      search = {
        multi_window = true, -- Jump across all visible windows
        wrap = true,
      },
      -- Jump configuration
      jump = {
        autojump = false, -- Don't auto-jump if there's only 1 match (show label instead)
      },
      -- Flash modes
      modes = {
        search = { enabled = false }, -- Don't hijack native / search
        char = { enabled = false },   -- Don't hijack f/F/t/T (keep native behavior)
        treesitter = {
          labels = "asdfghjklqwertyuiopzxcvbnm",
          label = { before = true, after = true },
        },
      },
    },
    -- Keymaps (s, S, r) are registered centrally in lua/core/keymaps.lua.
    -- Available actions:
    --   require("flash").jump()           -- 2-char jump
    --   require("flash").treesitter()     -- Treesitter node select
    --   require("flash").remote()         -- Operator-pending remote action
    --   require("flash").toggle()         -- Toggle flash in search mode
  },

-- ─────────────────────────────────────────────
-- ◈ HARPOON 2
--   Instant File Bookmarks (ThePrimeagen)
--   Mark files → switch between them with
--   <leader>1-5.
--   Zero latency file switching for your most-
--   used project files.
-- ─────────────────────────────────────────────
  {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      require("harpoon"):setup({
        settings = {
          save_on_toggle = true,   -- Save bookmarks when closing the menu
          sync_on_ui_close = true, -- Sync when UI closes
        },
      })
    end,
    -- Keymaps (<leader>ha, <leader>hh, <leader>ht, <leader>hn, <leader>hp, <leader>1-5)
    -- are registered centrally in lua/core/keymaps.lua.
  },

-- ─────────────────────────────────────────────
-- ◈ VIM-VISUAL-MULTI
--   Real Multi-Cursor Editing (VSCode / Zed style)
--   Ctrl+N to select word under cursor / next
--   match, or highlight substring and Ctrl+N
--   to multi-edit.
-- ─────────────────────────────────────────────
  {
    "mg979/vim-visual-multi",
    branch = "master",
    event = { "BufReadPost", "BufNewFile" },
    init = function()
      vim.g.VM_leader = [[\\]]
      vim.g.VM_theme = "nord"
      vim.g.VM_maps = {
        ["Find Under"] = "<C-n>",
        ["Find Subword Under"] = "<C-n>",
      }
    end,
  },
}
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. Flash: 2-Character Visual Teleportation (`Lines 13-48`)

**Source:** `lua/plugins/navigation.lua (Lines 13-41)`

```lua {linenos=true, linenostart=13}
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {
      -- Visual labels on matches
      labels = "asdfghjklqwertyuiopzxcvbnm",
      label = {
        uppercase = false,
        rainbow = { enabled = true, shade = 5 }, -- Multi-colored labels for easy distinction
      },
      -- Search mode configuration
      search = {
        multi_window = true, -- Jump across all visible windows
        wrap = true,
      },
      -- Jump configuration
      jump = {
        autojump = false, -- Don't auto-jump if there's only 1 match (show label instead)
      },
      -- Flash modes
      modes = {
        search = { enabled = false }, -- Don't hijack native / search
        char = { enabled = false },   -- Don't hijack f/F/t/T (keep native behavior)
        treesitter = {
          labels = "asdfghjklqwertyuiopzxcvbnm",
          label = { before = true, after = true },
        },
      },
    },
```

#### Why Flash Works Without Breaking Vim Habits:
- **`multi_window = true`**: Jump across any visible split in one motion without `<C-w>` switching first.
- **`autojump = false`**: Always displays the match label so you never land unexpectedly on a single match mid-typing.
- **`rainbow = { enabled = true, shade = 5 }`**: Multi-colored jump labels keep adjacent candidates visually distinct.
- **Preserved Native Behaviors (`search = false`, `char = false`)**: Leaves `/` search and `f`/`F`/`t`/`T` motions 100% native.
- **Remote Operator Pending (`flash.remote()`)**: Press `yr` / `dr` / `cr` + 2 chars + label to yank, delete, or change remote text anywhere on screen without moving your cursor.

---

### 2. Harpoon 2: Instant 5-Slot Working Set (`Lines 58-72`)

**Source:** `lua/plugins/navigation.lua (Lines 58-72)`

```lua {linenos=true, linenostart=58}
  {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      require("harpoon"):setup({
        settings = {
          save_on_toggle = true,   -- Save bookmarks when closing the menu
          sync_on_ui_close = true, -- Sync when UI closes
        },
      })
    end,
    -- Keymaps (<leader>ha, <leader>hh, <leader>ht, <leader>hn, <leader>hp, <leader>1-5)
    -- are registered centrally in lua/core/keymaps.lua.
  },
```

- **Pinning Files**: `<leader>ha` appends the current file to the project's Harpoon list.
- **Direct Addressing**: `<leader>1` through `<leader>5` jump straight to pinned buffers with 0ms modal delay.
- **Interactive Menu**: `<leader>hh` or `<leader>ht` opens the editable Harpoon menu (`save_on_toggle = true`, `sync_on_ui_close = true`).

---

### 3. Vim-Visual-Multi: Multi-Cursor Editing (`Lines 81-93`)

**Source:** `lua/plugins/navigation.lua (Lines 81-93)`

```lua {linenos=true, linenostart=81}
  {
    "mg979/vim-visual-multi",
    branch = "master",
    event = { "BufReadPost", "BufNewFile" },
    init = function()
      vim.g.VM_leader = [[\\]]
      vim.g.VM_theme = "nord"
      vim.g.VM_maps = {
        ["Find Under"] = "<C-n>",
        ["Find Subword Under"] = "<C-n>",
      }
    end,
  },
```

- **`<C-n>` Selection**: Pressing `<C-n>` over a word (or visual substring selection) spawns cursors across matches (`Find Under` / `Find Subword Under`).
- **Standard VM Leader (`\`)**: Preserves `vim-visual-multi`'s `\\` leader namespace (`VM_leader = [[\\]]`) and `"nord"` theme so `<leader>` (`<Space>`) stays collision-free.

---

## ⌨️ Complete Keymap Reference (`lua/core/keymaps.lua` + `navigation.lua`)

| Keybinding | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `s` | Normal / Visual / Op | `require("flash").jump()` | 2-character screen jump (teleport) |
| `S` | Normal / Visual / Op | `require("flash").treesitter()` | TreeSitter AST node selection |
| `r` | Operator-Pending | `require("flash").remote()` | Operate on remote text without moving cursor |
| `<leader>ha` | Normal | `require("harpoon"):list():add()` | Pin current file to Harpoon |
| `<leader>ht` / `<leader>hh` | Normal | `harpoon.ui:toggle_quick_menu()` | Toggle interactive Harpoon menu |
| `<leader>1` / `<leader>2` / `<leader>3` / `<leader>4` / `<leader>5` | Normal | `require("harpoon"):list():select(1..5)` | Switch directly to Harpoon slot 1–5 |
| `<leader>hn` / `<leader>hp` | Normal | `harpoon:next()` / `prev()` | Cycle to next / previous Harpoon bookmark |
| `<C-n>` | Normal / Visual | `Find Under` / `Find Subword Under` | Select word / spawn next multi-cursor (`vim-visual-multi`) |
| `]}` / `[{` / `][` / `[]` | Normal / Visual | `vim.fn.search` | Jump to next / previous bracket delimiter (`{`, `}`, `[`, `]`) |
| `]w` / `[w` | Normal / Term | `Snacks.words.jump(1/-1, true)` | Jump to next / previous highlighted word occurrence |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["Code Navigation Needs"] --> B["Flash.nvim"]
    A --> C["Harpoon 2"]
    A --> D["Vim-Visual-Multi"]
    
    B --> B1["Screen Teleport (s + 2 chars)"]
    B --> B2["TreeSitter Node Select (S)"]
    B --> B3["Remote Operator (yr, dr)"]
    
    C --> C1["5 Fast Pin Slots (<leader>1-5)"]
    C --> C2["Persistent Project Cache"]
    
    D --> D1["Word Match (<C-n>)"]
    D --> D2["Concurrent Substring Editing"]
```
