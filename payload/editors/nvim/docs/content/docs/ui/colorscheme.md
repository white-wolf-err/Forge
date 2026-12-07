---
weight: 210
title: "Colorschemes & Theme Picker"
description: "Distro-agnostic theme persistence, live-preview Snacks picker (<leader>tc), 5 core themes, and 19 lazy theme engines."
icon: "color_lens"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

`lua/plugins/colorscheme.lua` forms the distro-agnostic visual foundation of Atomic Neovim v2. It persists your active colorscheme across editor restarts, provides an interactive `Snacks.picker` chooser with live preview and automatic rollback, and pre-registers 5 core themes alongside 19 zero-startup-cost lazy theme engines.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/colorscheme.lua` | Colorscheme loaders, persistence, and picker |
| **Line Count** | 255 lines | Clean, distro-agnostic theme subsystem |
| **Default Theme** | `tokyonight-moon` | Automatic fallback when no saved theme exists |
| **Persistence Target** | `~/.local/state/nvim/atomic_theme.txt` | Stores active theme across restarts (auto-creates state directory) |
| **Interactive Picker** | `Snacks.picker` (Trigger: `<leader>tc`) | Real-time hover preview (`on_change`) and rollback (`on_close`) |

---

## 💻 Full Source Code: `colorscheme.lua`

**Source:** `lua/plugins/colorscheme.lua`

```lua {linenos=true}
-- lua/plugins/colorscheme.lua
-- Themes, Persistence, and Interactive Theme Picker

-- ── 1. THEME PERSISTENCE ENGINE ────────────────
local theme_cache_file = vim.fn.stdpath("state") .. "/atomic_theme.txt"
local default_theme = "tokyonight-moon"

local function get_saved_theme()
  if vim.fn.filereadable(theme_cache_file) == 1 then
    local lines = vim.fn.readfile(theme_cache_file)
    if lines and #lines > 0 then
      local saved = vim.trim(lines[1])
      if saved ~= "" then
        return saved
      end
    end
  end
  return default_theme
end

local function save_theme(theme_name)
  vim.fn.mkdir(vim.fn.stdpath("state"), "p")
  vim.fn.writefile({ theme_name }, theme_cache_file)
end

-- ── 2. CURATED THEMES LIST FOR PICKER ──────────
local curated_themes = {
  "tokyonight-moon",
  "tokyonight-night",
  "tokyonight-storm",
  "catppuccin-mocha",
  "catppuccin-macchiato",
  "catppuccin-frappe",
  "gruvbox-material",
  "onedark",
  "dracula",
}

local is_previewing = false

-- Interactive Theme Picker with live preview on hover and full Vim navigation (single border)
local function open_theme_picker()
  is_previewing = true
  local original_theme = vim.g.colors_name or default_theme
  local confirmed = false

  return Snacks.picker({
    source = "select",
    title = " Select Colorscheme ",
    layout = {
      preset = "select",
      preview = false,
    },
    focus = "list",
    finder = function()
      local items = {}
      for idx, name in ipairs(curated_themes) do
        table.insert(items, { text = name, idx = idx })
      end
      return items
    end,
    format = function(item)
      local icon = "󱥚 "
      if item.text:match("^tokyonight") then
        icon = "󰄛 "
      elseif item.text:match("^catppuccin") then
        icon = "󰄛 "
      elseif item.text:match("^gruvbox") then
        icon = "󱥚 "
      elseif item.text:match("^onedark") then
        icon = " "
      elseif item.text:match("^dracula") then
        icon = "🧛 "
      end
      return {
        { icon,      "SnacksPickerIcon" },
        { " " },
        { item.text, "SnacksPickerLabel" },
      }
    end,
    on_show = function(picker)
      local cur = vim.g.colors_name or default_theme
      for i, item in ipairs(picker:items()) do
        if item.text == cur then
          picker.list:view(i)
          Snacks.picker.actions.list_scroll_center(picker)
          break
        end
      end
    end,
    on_change = function(_, item)
      if item and item.text then
        pcall(vim.cmd.colorscheme, item.text)
      end
    end,
    win = {
      input = {
        keys = {
          ["<Esc>"] = { "focus_list", mode = { "n", "i" }, desc = "Back to navigation" },
          ["//"] = { "focus_list", mode = { "i", "n" }, desc = "Exit search" },
        },
      },
      list = {
        keys = {
          ["/"] = { "focus_input", mode = { "n" }, desc = "Search" },
        },
      },
    },
    confirm = function(picker, item)
      if item then
        confirmed = true
      end
      picker:close()
      if item then
        is_previewing = false
        vim.schedule(function()
          pcall(vim.cmd.colorscheme, item.text)
          save_theme(item.text)
          vim.notify("Theme set to: " .. item.text, vim.log.levels.INFO, { title = "Colorscheme" })
        end)
      end
    end,
    on_close = function()
      vim.schedule(function()
        if not confirmed then
          pcall(vim.cmd.colorscheme, original_theme)
        end
        is_previewing = false
      end)
    end,
  })
end

-- ── 3. LAZY PLUGIN SPECIFICATIONS ──────────────
return {
  -- 1. Tokyonight
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "moon",
      transparent = false,
      styles = {
        sidebars = "dark",
        floats = "dark",
      },
    },
  },

  -- 2. Catppuccin
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = false,
    priority = 1000,
    opts = {
      flavour = "mocha",
      transparent_background = false,
      integrations = {
        treesitter = true,
        native_lsp = { enabled = true },
        gitsigns = true,
        which_key = true,
      },
    },
  },

  -- 3. Gruvbox Material
  {
    "sainnhe/gruvbox-material",
    lazy = false,
    priority = 1000,
    init = function()
      vim.g.gruvbox_material_background = "medium"
      vim.g.gruvbox_material_better_performance = 1
      vim.g.gruvbox_material_transparent_background = 0
    end,
  },

  -- 4. OneDark (NvChad classic style)
  {
    "navarasu/onedark.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "deep",
      transparent = false,
    },
  },

  -- 5. Dracula
  {
    "Mofiqul/dracula.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      transparent_bg = false,
    },
  },

  -- ── Extra Theme Engines (lazy = true, zero startup cost) ────
  -- Available on-demand via `:colorscheme <name>` without impacting startup time.
  { "bjarneo/aether.nvim",        branch = "v3", name = "aether", lazy = true, priority = 1000 },
  { "EdenEast/nightfox.nvim",     lazy = true, priority = 1000 },
  { "shaunsingh/nord.nvim",       lazy = true, priority = 1000 },
  { "ribru17/bamboo.nvim",        lazy = true, priority = 1000 },
  { "neanias/everforest-nvim",    lazy = true, priority = 1000 },
  { "ficcdaf/ashen.nvim",         lazy = true, priority = 1000 },
  { "tahayvr/matteblack.nvim",    lazy = true, priority = 1000 },
  { "kepano/flexoki-neovim",      lazy = true, priority = 1000 },
  { "bjarneo/hackerman.nvim",     dependencies = { "bjarneo/aether.nvim" }, lazy = true, priority = 1000 },
  { "bjarneo/ethereal.nvim",      lazy = true, priority = 1000 },
  { "bjarneo/vantablack.nvim",    lazy = true, priority = 1000 },
  { "bjarneo/white.nvim",         lazy = true, priority = 1000 },
  { "loctvl842/monokai-pro.nvim", lazy = true, priority = 1000 },
  { "OldJobobo/miasma.nvim",      lazy = true, priority = 1000 },
  { "OldJobobo/retro-82.nvim",    lazy = true, priority = 1000 },
  { "omacom-io/lumon.nvim",       lazy = true, priority = 1000 },
  { "rose-pine/neovim",           name = "rose-pine", lazy = true, priority = 1000 },
  { "rebelot/kanagawa.nvim",      lazy = true, priority = 1000 },
  { "ellisonleao/gruvbox.nvim",   lazy = true, priority = 1000 },

  -- Theme Bootstrapper (standalone — restores last colorscheme and binds picker)
  {
    "atomic-theme-bootstrap",
    virtual = true,
    lazy = false,
    priority = 1000,
    init = function()
      -- Load previously saved theme (or tokyonight-moon by default)
      local theme = get_saved_theme()
      local ok = pcall(vim.cmd.colorscheme, theme)
      if not ok then
        pcall(vim.cmd.colorscheme, default_theme)
      end

      -- Automatically persist manual `:colorscheme <name>` commands (bypassed during live picker preview)
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("AtomicThemePersist", { clear = true }),
        callback = function(args)
          if is_previewing then
            return
          end
          if args.match and args.match ~= "" then
            save_theme(args.match)
          end
        end,
      })

      -- Expose the picker function globally so core/keymaps.lua (<leader>tc) can access it
      _G.atomic_theme_picker = open_theme_picker
    end,
  },
}
```

---

## 🔍 Detailed Architecture Breakdown

### 1. Theme Persistence Engine (`Lines 4-24`, `230-249`)

**Source:** `lua/plugins/colorscheme.lua (Lines 4-24)`

```lua {linenos=true, linenostart=4}
-- ── 1. THEME PERSISTENCE ENGINE ────────────────
local theme_cache_file = vim.fn.stdpath("state") .. "/atomic_theme.txt"
local default_theme = "tokyonight-moon"

local function get_saved_theme()
  if vim.fn.filereadable(theme_cache_file) == 1 then
    local lines = vim.fn.readfile(theme_cache_file)
    if lines and #lines > 0 then
      local saved = vim.trim(lines[1])
      if saved ~= "" then
        return saved
      end
    end
  end
  return default_theme
end

local function save_theme(theme_name)
  vim.fn.mkdir(vim.fn.stdpath("state"), "p")
  vim.fn.writefile({ theme_name }, theme_cache_file)
end
```

#### How it works:
- Records your active theme inside `vim.fn.stdpath("state") .. "/atomic_theme.txt"` (resolving to `~/.local/state/nvim/atomic_theme.txt`), ensuring the state directory exists via `vim.fn.mkdir(..., "p")`.
- On startup, `get_saved_theme()` reads line 1, defaulting to `default_theme` (`"tokyonight-moon"`). If a saved colorscheme fails to load, the bootstrapper falls back cleanly to `"tokyonight-moon"` (`Lines 232-236`).
- `AtomicThemePersist` listens to `ColorScheme` events (`Lines 239-249`), skipping writes while `is_previewing` is `true`, so scrolling through previews never pollutes your saved state.

---

### 2. Interactive Theme Picker (`open_theme_picker()`, `Lines 41-132`)

Bound globally in `lua/core/keymaps.lua` to `<leader>tc` via `_G.atomic_theme_picker()`:

**Source:** `lua/plugins/colorscheme.lua (Lines 81-131)`

```lua {linenos=true, linenostart=81}
    on_show = function(picker)
      local cur = vim.g.colors_name or default_theme
      for i, item in ipairs(picker:items()) do
        if item.text == cur then
          picker.list:view(i)
          Snacks.picker.actions.list_scroll_center(picker)
          break
        end
      end
    end,
    on_change = function(_, item)
      if item and item.text then
        pcall(vim.cmd.colorscheme, item.text)
      end
    end,
    win = {
      input = {
        keys = {
          ["<Esc>"] = { "focus_list", mode = { "n", "i" }, desc = "Back to navigation" },
          ["//"] = { "focus_list", mode = { "i", "n" }, desc = "Exit search" },
        },
      },
      list = {
        keys = {
          ["/"] = { "focus_input", mode = { "n" }, desc = "Search" },
        },
      },
    },
    confirm = function(picker, item)
      if item then
        confirmed = true
      end
      picker:close()
      if item then
        is_previewing = false
        vim.schedule(function()
          pcall(vim.cmd.colorscheme, item.text)
          save_theme(item.text)
          vim.notify("Theme set to: " .. item.text, vim.log.levels.INFO, { title = "Colorscheme" })
        end)
      end
    end,
    on_close = function()
      vim.schedule(function()
        if not confirmed then
          pcall(vim.cmd.colorscheme, original_theme)
        end
        is_previewing = false
      end)
    end,
  })
```

#### What makes it distinctive:
- **Curated Themes List (`Lines 27-37`)**: Includes `tokyonight-moon`, `tokyonight-night`, `tokyonight-storm`, `catppuccin-mocha`, `catppuccin-macchiato`, `catppuccin-frappe`, `gruvbox-material`, `onedark`, and `dracula`.
- **Hover Preview (`on_change`)**: Scrolling through themes applies them live, updating `ui.lua`'s NvChad highlight engine in real time.
- **Input/List Navigation (`win`)**: `<Esc>` or `//` jumps from input back to list navigation; `/` in list mode refocuses search input.
- **Defensive Rollback (`on_close`)**: Sets `confirmed = true` before `picker:close()` on selection; otherwise restores `original_theme` cleanly when cancelled.

---

### 3. Curated Core & Lazy Extra Theme Engines (`Lines 135-222`)

| Theme | Flavour / Style | Accent Highlights |
| :--- | :--- | :--- |
| **Tokyonight** | `moon` (configured default), `night`, `storm` | Neon blues, magentas, deep indigo |
| **Catppuccin** | `mocha`, `macchiato`, `frappe` | Soothing pastels, lavender, peach, rosewater |
| **Gruvbox Material** | `medium` background (`better_performance = 1`) | Warm retro golds, greens, and terracotta |
| **OneDark** | `deep` style | Classic Atom editor palette |
| **Dracula** | Standard (`transparent_bg = false`) | High-contrast purple, green, and pink |

Additionally, lines 204–222 pre-register **19 lazy-loaded extra theme engines** (`lazy = true`, `priority = 1000`): `aether` (`v3`), `nightfox`, `nord`, `bamboo`, `everforest-nvim`, `ashen`, `matteblack`, `flexoki-neovim`, `hackerman`, `ethereal`, `vantablack`, `white`, `monokai-pro`, `miasma`, `retro-82`, `lumon`, `rose-pine`, `kanagawa`, and `gruvbox`—all available on-demand via `:colorscheme <name>` with zero startup overhead.

---

## ⌨️ Keymaps & Commands

| Shortcut / Command | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>tc` | Normal | `_G.atomic_theme_picker()` | Opens fuzzy theme chooser with live hover preview |
| `:colorscheme <name>` | Command | `vim.cmd.colorscheme` | Manually loads and auto-persists a theme to disk |
