# Colorschemes, Persistence & Omarchy Integration

<div class="atomic-badges">
  <span class="atomic-badge">Theme Engine</span>
  <span class="atomic-badge">464 + 25 + 110 Lines</span>
  <span class="atomic-badge">Live OS Sync</span>
  <span class="atomic-badge atomic-badge-accent">10 Picker + 18 Omarchy Engines</span>
</div>

`lua/plugins/colorscheme.lua`, `lua/plugins/omarchy_theme.lua`, and `omarchy/colors/omarchy.lua` form the visual foundation of Atomic Neovim v2. Together, they deliver a stateful theming subsystem that persists active themes across editor restarts, synchronizes with the host Omarchy Linux desktop in real time, and provides an interactive `Snacks.picker` chooser with live preview and automatic rollback.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/colorscheme.lua`, `lua/plugins/omarchy_theme.lua`, `omarchy/colors/omarchy.lua` | Colorscheme loaders, lazy Omarchy spec adapter, and `:colorscheme omarchy` entry |
| **Line Counts** | 464 + 25 + 110 lines | Core loader (464L) + dynamic spec (25L) + colorscheme script (110L) |
| **Persistence Target** | `~/.local/state/nvim/atomic_theme.txt` | Stores active theme across restarts (auto-creates state directory) |
| **Interactive Picker** | `Snacks.picker` (Trigger: `<leader>tc`) | Real-time hover preview (`on_change`) and rollback (`on_close`) |
| **Live Desktop Watcher** | LibUV `uv.new_fs_event` (200ms debounce) | Hot-reloads Neovim theme on `~/.local/state/omarchy/current` changes |

---

## 💻 Full Source Code: `colorscheme.lua`

```lua title="lua/plugins/colorscheme.lua" linenums="1"
-- lua/plugins/colorscheme.lua
-- Themes, Persistence, and Interactive Theme Picker

-- ── 1. THEME PERSISTENCE ENGINE ────────────────
local theme_cache_file = vim.fn.stdpath("state") .. "/atomic_theme.txt"

local function get_saved_theme()
  if vim.fn.filereadable(theme_cache_file) == 1 then
    local lines = vim.fn.readfile(theme_cache_file)
    if lines and #lines > 0 and lines[1] ~= "" then
      return vim.trim(lines[1])
    end
  end
  return "omarchy" -- Default fallback if no theme saved yet
end

local function save_theme(theme_name)
  vim.fn.mkdir(vim.fn.stdpath("state"), "p")
  vim.fn.writefile({ theme_name }, theme_cache_file)
end

-- ── 2. OMARCHY LIVE THEME LOADER ──────────────
_G.is_omarchy_reloading = false

local function reload_omarchy_theme()
  _G.is_omarchy_reloading = true
  local function do_reload()
    local state_theme = vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")
    local colors_file = vim.fn.expand("~/.local/state/omarchy/current/theme/colors.toml")
    local light_mode_file = vim.fn.expand("~/.local/state/omarchy/current/theme/light.mode")

    -- 1. Read dark/light mode from Omarchy
    if vim.fn.filereadable(light_mode_file) == 1 then
      vim.o.background = "light"
    elseif vim.fn.filereadable(colors_file) == 1 then
      local c_lines = vim.fn.readfile(colors_file)
      local c_text = table.concat(c_lines, "\n")
      local mode = c_text:match('mode%s*=%s*["\']([^"\']+)["\']')
      if mode == "light" or mode == "dark" then
        vim.o.background = mode
      else
        vim.o.background = "dark"
      end
    else
      vim.o.background = "dark"
    end

    -- 2. Read target colorscheme from neovim.lua
    if vim.fn.filereadable(state_theme) == 1 then
      local ok, spec = pcall(dofile, state_theme)
      if ok and type(spec) == "table" then
        local target_scheme = nil
        local target_repo = nil
        for _, entry in ipairs(spec) do
          if type(entry) == "table" then
            if type(entry.opts) == "table" and type(entry.opts.colorscheme) == "string" then
              target_scheme = entry.opts.colorscheme
            elseif type(entry[1]) == "string" and not entry[1]:match("LazyVim") then
              target_repo = entry[1]
            end
          end
        end

        if target_scheme == "catppuccin-nvim" then
          target_scheme = "catppuccin"
        end

        -- Auto-install the plugin if not yet downloaded on disk
        if target_repo then
          local plugin_name = target_repo:match("/([^/]+)$") or target_repo
          local plugin_dir = vim.fn.stdpath("data") .. "/lazy/" .. plugin_name
          if vim.fn.isdirectory(plugin_dir) == 0 then
            vim.notify("Omarchy theme: auto-installing " .. target_repo .. "...", vim.log.levels.INFO)
            vim.fn.system({ "git", "clone", "--depth=1", "https://github.com/" .. target_repo, plugin_dir })
            if vim.v.shell_error == 0 then
              vim.opt.rtp:append(plugin_dir)
              vim.notify("Omarchy theme: successfully installed " .. target_repo, vim.log.levels.INFO)
            end
          else
            vim.opt.rtp:append(plugin_dir)
          end
        end

        -- Attempt to apply the target colorscheme
        if target_scheme then
          pcall(function()
            require("lazy.core.loader").colorscheme(target_scheme)
          end)
          local applied = pcall(vim.cmd.colorscheme, target_scheme)
          if applied then
            vim.g.colors_name = target_scheme
            vim.cmd("redraw!")
            return true
          end
        end
      end
    end

    -- Fallback to aether or tokyonight
    vim.cmd("highlight clear")
    if vim.fn.exists("syntax_on") == 1 then
      vim.cmd("syntax reset")
    end
    pcall(require("lazy").load, { plugins = { "aether" } })
    local aether_ok = pcall(vim.cmd.colorscheme, "aether")
    if not aether_ok then
      pcall(vim.cmd.colorscheme, "tokyonight-night")
    end
    vim.cmd("redraw!")
    return true
  end

  pcall(do_reload)

  -- Reset terminal background to Omarchy default (only in interactive UI sessions)
  if #vim.api.nvim_list_uis() > 0 then
    local esc = string.char(27)
    local bel = string.char(7)
    pcall(function()
      io.stderr:write(esc .. "]111" .. bel)
      io.stderr:flush()
      local kitty_pid = os.getenv("KITTY_PID")
      if kitty_pid then
        local kitty_sock = string.format("%s/omarchy-kitty-%s", os.getenv("XDG_RUNTIME_DIR") or "/tmp", kitty_pid)
        if vim.fn.filereadable(kitty_sock) == 1 then
          vim.fn.jobstart({ "kitten", "@", "--to", "unix:" .. kitty_sock, "load-config" }, { detach = true })
        end
      end
    end)
  end

  _G.is_omarchy_reloading = false
end

_G.reload_omarchy_theme = reload_omarchy_theme

-- ── 4. CURATED THEMES LIST FOR PICKER ──────────
local available_themes = {
  "omarchy",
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

-- Interactive Theme Picker with live preview on hover and full Vim navigation (no side preview window)
local function open_theme_picker()
  is_previewing = true
  local original_theme = vim.g.omarchy_mode and "omarchy" or vim.g.colors_name or "omarchy"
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
      for idx, name in ipairs(available_themes) do
        table.insert(items, { text = name, idx = idx })
      end
      return items
    end,
    format = function(item)
      local icon = "󱥚 "
      local label = item.text
      if item.text == "omarchy" then
        icon = " "
        label = "omarchy (System Theme)"
      elseif item.text:match("^tokyonight") then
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
        { icon,  "SnacksPickerIcon" },
        { " " },
        { label, "SnacksPickerLabel" },
      }
    end,
    on_show = function(picker)
      local cur = vim.g.omarchy_mode and "omarchy" or vim.g.colors_name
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
        if item.text == "omarchy" then
          _G.reload_omarchy_theme()
        else
          pcall(vim.cmd.colorscheme, item.text)
        end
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
          if item.text == "omarchy" then
            vim.g.omarchy_mode = true
            save_theme("omarchy")
            _G.reload_omarchy_theme()
            vim.notify("Theme set to: omarchy (System Synced)", vim.log.levels.INFO, { title = "Colorscheme" })
          else
            vim.g.omarchy_mode = false
            pcall(vim.cmd.colorscheme, item.text)
            save_theme(item.text)
            vim.notify("Theme set to: " .. item.text, vim.log.levels.INFO, { title = "Colorscheme" })
          end
        end)
      end
    end,
    on_close = function()
      vim.schedule(function()
        if not confirmed then
          if original_theme == "omarchy" or vim.g.omarchy_mode then
            _G.reload_omarchy_theme()
          else
            pcall(vim.cmd.colorscheme, original_theme)
          end
        end
        is_previewing = false
      end)
    end,
  })
end

-- ── 5. LAZY PLUGIN SPECIFICATIONS ──────────────
return {
  -- 0. Aether (Omarchy dynamic system theme engine)
  {
    "bjarneo/aether.nvim",
    branch = "v3",
    name = "aether",
    lazy = false,
    priority = 1000,
  },

  -- Virtual adapter for LazyVim specs generated by Omarchy
  {
    "LazyVim/LazyVim",
    dir = vim.fn.stdpath("config"),
    lazy = true,
    priority = 1000,
  },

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

  -- ── Omarchy System Theme Engines (lazy = true, zero startup cost) ────
  -- Pre-registers theme engines used by Omarchy system themes so Neovim can
  -- hot-reload dynamically whenever your system theme switches to nord,
  -- osaka-jade, solitude, rose-pine, everforest, kanagawa, etc.
  { "EdenEast/nightfox.nvim",     lazy = true,                              priority = 1000 },
  { "shaunsingh/nord.nvim",       lazy = true,                              priority = 1000 },
  { "ribru17/bamboo.nvim",        lazy = true,                              priority = 1000 },
  { "neanias/everforest-nvim",    lazy = true,                              priority = 1000 },
  { "ficcdaf/ashen.nvim",         lazy = true,                              priority = 1000 },
  { "tahayvr/matteblack.nvim",    lazy = true,                              priority = 1000 },
  { "kepano/flexoki-neovim",      lazy = true,                              priority = 1000 },
  { "bjarneo/hackerman.nvim",     dependencies = { "bjarneo/aether.nvim" }, lazy = true,    priority = 1000 },
  { "bjarneo/ethereal.nvim",      lazy = true,                              priority = 1000 },
  { "bjarneo/vantablack.nvim",    lazy = true,                              priority = 1000 },
  { "bjarneo/white.nvim",         lazy = true,                              priority = 1000 },
  { "loctvl842/monokai-pro.nvim", lazy = true,                              priority = 1000 },
  { "OldJobobo/miasma.nvim",      lazy = true,                              priority = 1000 },
  { "OldJobobo/retro-82.nvim",    lazy = true,                              priority = 1000 },
  { "omacom-io/lumon.nvim",       lazy = true,                              priority = 1000 },
  { "rose-pine/neovim",           name = "rose-pine",                       lazy = true,    priority = 1000 },
  { "rebelot/kanagawa.nvim",      lazy = true,                              priority = 1000 },
  { "ellisonleao/gruvbox.nvim",   lazy = true,                              priority = 1000 },

  -- Theme Bootstrapper (standalone — no dependency hijacking)
  {
    "atomic-theme-bootstrap",
    virtual = true,
    lazy = false,
    priority = 1000,
    init = function()
      -- Allow Neovim to discover omarchy/colors/omarchy.lua
      local omarchy_dir = vim.fn.stdpath("config") .. "/omarchy"
      vim.opt.rtp:append(omarchy_dir)

      -- Load previously saved theme (or omarchy by default)
      local theme = get_saved_theme()
      if theme == "omarchy" then
        vim.g.omarchy_mode = true
        _G.reload_omarchy_theme()
      else
        vim.g.omarchy_mode = false
        local ok = pcall(vim.cmd.colorscheme, theme)
        if not ok then
          vim.g.omarchy_mode = true
          _G.reload_omarchy_theme()
        end
      end

      -- Automatically persist manual `:colorscheme <name>` commands (bypassed during live picker preview)
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("AtomicThemePersist", { clear = true }),
        callback = function(args)
          if is_previewing then
            return
          end
          if _G.is_omarchy_reloading or args.match == "omarchy" then
            vim.g.omarchy_mode = true
            save_theme("omarchy")
          else
            vim.g.omarchy_mode = false
            if args.match and args.match ~= "" then
              save_theme(args.match)
            end
          end
        end,
      })

      -- Expose the picker function globally so core/keymaps.lua (<leader>tc) can access it
      _G.atomic_theme_picker = open_theme_picker

      -- Watch ~/.local/state/omarchy/current and ~/.local/state/omarchy/current/theme for desktop theme changes
      local current_dir = vim.fn.expand("~/.local/state/omarchy/current")
      local theme_dir = vim.fn.expand("~/.local/state/omarchy/current/theme")
      local uv = vim.uv or vim.loop
      local debounce_timer = nil

      local function on_change(err, _)
        if not err and vim.g.omarchy_mode then
          if debounce_timer then
            debounce_timer:stop()
            debounce_timer:close()
            debounce_timer = nil
          end
          debounce_timer = uv.new_timer()
          if debounce_timer then
            debounce_timer:start(200, 0, vim.schedule_wrap(function()
              if vim.g.omarchy_mode then
                _G.reload_omarchy_theme()
              end
              if debounce_timer then
                debounce_timer:stop()
                debounce_timer:close()
                debounce_timer = nil
              end
            end))
          end
        end
      end

      if vim.fn.isdirectory(current_dir) == 1 then
        local ev1 = uv.new_fs_event()
        if ev1 then
          ev1:start(current_dir, {}, on_change)
        end
      end
      if vim.fn.isdirectory(theme_dir) == 1 then
        local ev2 = uv.new_fs_event()
        if ev2 then
          ev2:start(theme_dir, {}, on_change)
        end
      end
    end,
  },
}
```

---

## 💻 Full Source Code: `omarchy_theme.lua`

```lua title="lua/plugins/omarchy_theme.lua" linenums="1"
-- lua/plugins/omarchy_theme.lua
-- Dynamically registers the current Omarchy system theme spec with Lazy.nvim.
-- Ensures that if you use any new Omarchy theme, Lazy.nvim automatically
-- recognizes, downloads, and loads the required colorscheme plugin.

local current_theme_file = vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")
if vim.fn.filereadable(current_theme_file) == 1 then
  local ok, spec = pcall(dofile, current_theme_file)
  if ok and type(spec) == "table" then
    if type(spec[1]) == "string" then
      spec = { spec }
    end
    local clean_spec = {}
    for _, entry in ipairs(spec) do
      if type(entry) == "table" and type(entry[1]) == "string" and not entry[1]:match("LazyVim") then
        entry.lazy = true
        entry.priority = 1000
        table.insert(clean_spec, entry)
      end
    end
    return clean_spec
  end
end

return {}
```

---

## 💻 Full Source Code: `omarchy/colors/omarchy.lua`

```lua title="omarchy/colors/omarchy.lua" linenums="1"
-- omarchy/colors/omarchy.lua
-- Dynamic meta-colorscheme that mirrors the active Omarchy desktop theme

vim.g.omarchy_mode = true

if _G.reload_omarchy_theme then
  _G.reload_omarchy_theme()
  vim.g.colors_name = "omarchy"
  return
end

_G.is_omarchy_reloading = true

local state_theme_file = vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")
local colors_file = vim.fn.expand("~/.local/state/omarchy/current/theme/colors.toml")
local light_mode_file = vim.fn.expand("~/.local/state/omarchy/current/theme/light.mode")

local applied = false

-- 1. Read dark/light mode from Omarchy
if vim.fn.filereadable(light_mode_file) == 1 then
  vim.o.background = "light"
elseif vim.fn.filereadable(colors_file) == 1 then
  local c_lines = vim.fn.readfile(colors_file)
  local c_text = table.concat(c_lines, "\n")
  local mode = c_text:match('mode%s*=%s*["\']([^"\']+)["\']')
  if mode == "light" or mode == "dark" then
    vim.o.background = mode
  else
    vim.o.background = "dark"
  end
else
  vim.o.background = "dark"
end

-- 2. Read target colorscheme and dynamic palette from Omarchy neovim.lua
if vim.fn.filereadable(state_theme_file) == 1 then
  local ok, specs = pcall(dofile, state_theme_file)
  if ok and type(specs) == "table" then
    local target_scheme = nil
    local target_repo = nil

    for _, spec in ipairs(specs) do
      if type(spec) == "table" then
        if spec.opts and type(spec.opts.colorscheme) == "string" then
          target_scheme = spec.opts.colorscheme
        elseif type(spec[1]) == "string" and not spec[1]:match("LazyVim") then
          target_repo = spec[1]
        end
      end
    end

    if target_scheme == "catppuccin-nvim" then
      target_scheme = "catppuccin"
    end

    -- If there is a dedicated plugin repo, ensure it is added to rtp
    if target_repo then
      local plugin_name = target_repo:match("/([^/]+)$") or target_repo
      local plugin_dir = vim.fn.stdpath("data") .. "/lazy/" .. plugin_name
      if vim.fn.isdirectory(plugin_dir) == 1 then
        vim.opt.rtp:append(plugin_dir)
      end
    end

    -- Attempt lazy-aware loader + colorscheme application
    if target_scheme then
      pcall(function()
        require("lazy.core.loader").colorscheme(target_scheme)
      end)
      local s_ok = pcall(vim.cmd.colorscheme, target_scheme)
      if s_ok then
        applied = true
      end
    end
  end
end

-- 3. Fallback to aether if theme does not have neovim.lua or if neovim.lua failed
if not applied then
  pcall(require("lazy").load, { plugins = { "aether" } })
  local aether_ok, aether = pcall(require, "aether")
  if aether_ok and aether then
    pcall(vim.cmd.colorscheme, "aether")
    applied = true
  end
end

-- 4. Ultimate fallback to tokyonight-night
if not applied then
  pcall(vim.cmd.colorscheme, "tokyonight-night")
end

vim.g.colors_name = "omarchy"
_G.is_omarchy_reloading = false

-- Reset terminal background to Omarchy default
local esc = string.char(27)
local bel = string.char(7)
pcall(function()
  io.stderr:write(esc .. "]111" .. bel)
  io.stderr:flush()
  local kitty_pid = os.getenv("KITTY_PID")
  if kitty_pid then
    local kitty_sock = string.format("%s/omarchy-kitty-%s", os.getenv("XDG_RUNTIME_DIR") or "/tmp", kitty_pid)
    if vim.fn.filereadable(kitty_sock) == 1 then
      vim.fn.jobstart({ "kitten", "@", "--to", "unix:" .. kitty_sock, "load-config" }, { detach = true })
    end
  end
end)
```

---

## 🔍 Detailed Architecture Breakdown

### 1. Theme Persistence Engine (`colorscheme.lua Lines 4-20`, `399-416`)

```lua title="lua/plugins/colorscheme.lua (Lines 4-20)" linenums="4"
-- ── 1. THEME PERSISTENCE ENGINE ────────────────
local theme_cache_file = vim.fn.stdpath("state") .. "/atomic_theme.txt"

local function get_saved_theme()
  if vim.fn.filereadable(theme_cache_file) == 1 then
    local lines = vim.fn.readfile(theme_cache_file)
    if lines and #lines > 0 and lines[1] ~= "" then
      return vim.trim(lines[1])
    end
  end
  return "omarchy" -- Default fallback if no theme saved yet
end

local function save_theme(theme_name)
  vim.fn.mkdir(vim.fn.stdpath("state"), "p")
  vim.fn.writefile({ theme_name }, theme_cache_file)
end
```

#### How it works:
- Records your active theme inside `vim.fn.stdpath("state") .. "/atomic_theme.txt"` (resolving to `~/.local/state/nvim/atomic_theme.txt`), ensuring the directory exists via `vim.fn.mkdir(..., "p")`.
- On startup, `get_saved_theme()` reads line 1 (defaulting to `"omarchy"`).
- `AtomicThemePersist` listens to `ColorScheme` events (lines 400–416), skipping saves while `is_previewing` is `true`, and writing `"omarchy"` whenever `_G.is_omarchy_reloading` or `args.match == "omarchy"` is true.

---

### 2. Omarchy Linux Desktop Live Synchronization (`Lines 25-135`, `421-462`)

```mermaid
flowchart TD
    DESKTOP["User changes theme on Linux Desktop"] --> STATE["Omarchy writes ~/.local/state/omarchy/current/theme/"]
    STATE --> WATCHER["LibUV Watcher (uv.new_fs_event, 200ms debounce)"]
    WATCHER --> BG["Reads light.mode or colors.toml (sets vim.o.background)"]
    BG --> PARSE["Parses neovim.lua specification"]
    PARSE --> CLONE["Auto-clones missing repo into lazy dir if needed"]
    CLONE --> APPLY["Applies vim.cmd.colorscheme(target_scheme)"]
    APPLY --> OSC["If interactive UI: resets Kitty / terminal bg via OSC 111"]
```

#### Key Technical Capabilities in `reload_omarchy_theme()`:
1. **Dark vs. Light Auto-Detection (Lines 32–46)**: Checks `~/.local/state/omarchy/current/theme/light.mode` and parses `mode = "light"` / `"dark"` from `colors.toml` to update `vim.o.background`.
2. **On-The-Fly Plugin Cloning (Lines 68–82)**: If Omarchy switches to a theme repo not yet installed in `stdpath("data") .. "/lazy/"`, `reload_omarchy_theme()` clones it (`git clone --depth=1`) and appends it to `vim.opt.rtp`.
3. **Interactive-Only Terminal Sync (Lines 115–130)**: Guarded by `if #vim.api.nvim_list_uis() > 0`, emits `\x1b]111\x07` and signals Kitty socket (`omarchy-kitty-$KITTY_PID`) without polluting headless Neovim runs.
4. **Debounced LibUV File Watcher (Lines 421–462)**: Watches both `~/.local/state/omarchy/current` and `~/.local/state/omarchy/current/theme` with a 200ms timer whenever `vim.g.omarchy_mode` is enabled.

---

### 3. Interactive Theme Picker (`open_theme_picker()`, `Lines 154-264`)

Bound globally in `lua/core/keymaps.lua` to `<leader>tc` via `_G.atomic_theme_picker()`:

```lua title="lua/plugins/colorscheme.lua (Lines 197-263)" linenums="197"
    on_show = function(picker)
      local cur = vim.g.omarchy_mode and "omarchy" or vim.g.colors_name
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
        if item.text == "omarchy" then
          _G.reload_omarchy_theme()
        else
          pcall(vim.cmd.colorscheme, item.text)
        end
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
          if item.text == "omarchy" then
            vim.g.omarchy_mode = true
            save_theme("omarchy")
            _G.reload_omarchy_theme()
            vim.notify("Theme set to: omarchy (System Synced)", vim.log.levels.INFO, { title = "Colorscheme" })
          else
            vim.g.omarchy_mode = false
            pcall(vim.cmd.colorscheme, item.text)
            save_theme(item.text)
            vim.notify("Theme set to: " .. item.text, vim.log.levels.INFO, { title = "Colorscheme" })
          end
        end)
      end
    end,
    on_close = function()
      vim.schedule(function()
        if not confirmed then
          if original_theme == "omarchy" or vim.g.omarchy_mode then
            _G.reload_omarchy_theme()
          else
            pcall(vim.cmd.colorscheme, original_theme)
          end
        end
        is_previewing = false
      end)
    end,
  })
```

#### What makes it distinctive:
- **Curated Themes List (Lines 138–149)**: Includes `omarchy`, `tokyonight-moon`, `tokyonight-night`, `tokyonight-storm`, `catppuccin-mocha`, `catppuccin-macchiato`, `catppuccin-frappe`, `gruvbox-material`, `onedark`, and `dracula`.
- **Hover Preview (`on_change`)**: Scrolling through themes applies them live, updating `ui.lua`'s NvChad highlight engine in real time.
- **Input/List Navigation (`win`)**: `<Esc>` or `//` jumps from input back to list navigation; `/` in list mode refocuses search input.
- **Defensive Rollback (`on_close`)**: Sets `confirmed = true` before `picker:close()` on selection; otherwise restores `original_theme` (reloading Omarchy if active).

---

### 4. Curated Core & Omarchy Lazy Theme Engines (`Lines 285-372`)

| Theme | Flavour / Style | Accent Highlights |
| :--- | :--- | :--- |
| **Tokyonight** | `moon` (configured default), `night`, `storm` | Neon blues, magentas, deep indigo |
| **Catppuccin** | `mocha`, `macchiato`, `frappe` | Soothing pastels, lavender, peach, rosewater |
| **Gruvbox Material** | `medium` background (`better_performance = 1`) | Warm retro golds, greens, and terracotta |
| **OneDark** | `deep` style | Classic Atom editor palette |
| **Dracula** | Standard (`transparent_bg = false`) | High-contrast purple, green, and pink |

Additionally, lines 355–372 pre-register **18 lazy-loaded Omarchy theme engines** (`lazy = true`, `priority = 1000`): `nightfox`, `nord`, `bamboo`, `everforest-nvim`, `ashen`, `matteblack`, `flexoki-neovim`, `hackerman`, `ethereal`, `vantablack`, `white`, `monokai-pro`, `miasma`, `retro-82`, `lumon`, `rose-pine`, `kanagawa`, and `gruvbox`, alongside `aether.nvim` (`v3`) and the `LazyVim` virtual adapter for Omarchy `neovim.lua` specs.

---

## ⌨️ Keymaps & Commands

| Shortcut / Command | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>tc` | Normal | `_G.atomic_theme_picker()` | Opens fuzzy theme chooser with live hover preview |
| `:colorscheme <name>` | Command | `vim.cmd.colorscheme` | Manually loads and auto-persists a theme to disk |
| `:colorscheme omarchy` | Command | `omarchy/colors/omarchy.lua` | Re-enables `vim.g.omarchy_mode` and mirrors desktop theme |
| `:lua _G.reload_omarchy_theme()` | Command | Manual reload hook | Forces a rescan of host desktop theme state |
