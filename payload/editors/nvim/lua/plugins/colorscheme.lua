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
  return "noctalia" -- Default fallback if no theme saved yet
end

local function save_theme(theme_name)
  vim.fn.writefile({ theme_name }, theme_cache_file)
end

-- ── 2. NOCTALIA LIVE THEME LOADER ──────────────
_G.is_noctalia_reloading = false

local function install_noctalia_signal_handler()
  local uv = vim.uv or vim.loop
  if _G.__matugen_signal then
    pcall(function()
      _G.__matugen_signal:stop()
      _G.__matugen_signal:close()
    end)
    _G.__matugen_signal = nil
  end

  local signal = uv.new_signal()
  if signal then
    _G.__matugen_signal = signal
    signal:start(
      "sigusr1",
      vim.schedule_wrap(function()
        if vim.g.noctalia_mode and _G.reload_noctalia_theme then
          _G.reload_noctalia_theme()
        end
      end)
    )
  end
end

local function load_matugen_module()
  package.loaded["matugen"] = nil
  local ok, matugen = pcall(require, "matugen")
  if ok and type(matugen) == "table" and type(matugen.setup) == "function" then
    return matugen
  end

  local fallback_path = vim.fn.expand("~/.config/nvim/lua/matugen.lua")
  if vim.fn.filereadable(fallback_path) == 1 then
    local f_ok, f_mod = pcall(dofile, fallback_path)
    if f_ok and type(f_mod) == "table" and type(f_mod.setup) == "function" then
      return f_mod
    end
  end

  return nil
end

local function sync_background_from_base16(matugen)
  local b16_ok, b16 = pcall(require, "base16-colorscheme")
  if b16_ok and b16.colors and type(b16.colors.base00) == "string" then
    local hex = b16.colors.base00:gsub("^#", "")
    local r = tonumber(hex:sub(1, 2), 16)
    local g = tonumber(hex:sub(3, 4), 16)
    local b = tonumber(hex:sub(5, 6), 16)
    if r and g and b then
      local target_bg = (0.299 * r + 0.587 * g + 0.114 * b) > 128 and "light" or "dark"
      if vim.o.background ~= target_bg then
        vim.o.background = target_bg
        pcall(matugen.setup)
      end
    end
  end
end

local function reload_noctalia_theme()
  _G.is_noctalia_reloading = true

  local function do_reload()
    pcall(require("lazy").load, { plugins = { "base16-nvim" } })

    local matugen = load_matugen_module()
    if matugen and pcall(matugen.setup) then
      sync_background_from_base16(matugen)
      vim.g.colors_name = "noctalia"
      pcall(vim.api.nvim_exec_autocmds, "ColorScheme", { pattern = "noctalia", modeline = false })
      vim.cmd("redraw!")
      return true
    end

    -- Fallback to tokyonight if Noctalia matugen.lua is not generated yet
    vim.cmd("highlight clear")
    if vim.fn.exists("syntax_on") == 1 then
      vim.cmd("syntax reset")
    end
    pcall(vim.cmd.colorscheme, "tokyonight-night")
    vim.cmd("redraw!")
    return true
  end

  pcall(do_reload)
  install_noctalia_signal_handler()
  _G.is_noctalia_reloading = false
end

_G.reload_noctalia_theme = reload_noctalia_theme

-- ── 4. CURATED THEMES LIST FOR PICKER ──────────
local available_themes = {
  "noctalia",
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
  local original_theme = vim.g.noctalia_mode and "noctalia" or vim.g.colors_name or "noctalia"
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
      if item.text == "noctalia" then
        icon = " "
        label = "noctalia (System Theme)"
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
      local cur = vim.g.noctalia_mode and "noctalia" or vim.g.colors_name
      for i, item in ipairs(picker:items()) do
        if item.text == cur then
          picker.list:view(i)
          Snacks.picker.actions.list_scroll_center(picker)
          break
        end
      end
    end,
    on_change = function(picker, item)
      if item and item.text then
        if item.text == "noctalia" then
          _G.reload_noctalia_theme()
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
      picker:close()
      if item then
        confirmed = true
        is_previewing = false
        vim.schedule(function()
          if item.text == "noctalia" then
            vim.g.noctalia_mode = true
            save_theme("noctalia")
            _G.reload_noctalia_theme()
            vim.notify("Theme set to: noctalia (System Synced)", vim.log.levels.INFO, { title = "Colorscheme" })
          else
            vim.g.noctalia_mode = false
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
          if original_theme == "noctalia" or vim.g.noctalia_mode then
            _G.reload_noctalia_theme()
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
  -- 0. Base16 (Noctalia dynamic system theme engine via matugen.lua)
  {
    "RRethy/base16-nvim",
    lazy = false,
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

  -- Theme Bootstrapper (standalone — no dependency hijacking)
  {
    "atomic-theme-bootstrap",
    virtual = true,
    lazy = false,
    priority = 1000,
    init = function()
      -- Load previously saved theme (or noctalia by default)
      local theme = get_saved_theme()
      if theme == "noctalia" then
        vim.g.noctalia_mode = true
        _G.reload_noctalia_theme()
      else
        vim.g.noctalia_mode = false
        local ok = pcall(vim.cmd.colorscheme, theme)
        if not ok then
          vim.g.noctalia_mode = true
          _G.reload_noctalia_theme()
        else
          install_noctalia_signal_handler()
        end
      end

      -- Automatically persist manual `:colorscheme <name>` commands (bypassed during live picker preview)
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("AtomicThemePersist", { clear = true }),
        callback = function(args)
          if is_previewing then
            return
          end
          if _G.is_noctalia_reloading or args.match == "noctalia" then
            vim.g.noctalia_mode = true
            save_theme("noctalia")
          else
            vim.g.noctalia_mode = false
            if args.match and args.match ~= "" then
              save_theme(args.match)
            end
          end
        end,
      })

      -- Keymap (<leader>tc theme chooser) will be registered in keymaps phase.
      -- Use: vim.keymap.set("n", "<leader>tc", open_theme_picker, { desc = "[T]heme [C]hooser" })
      -- The `open_theme_picker` function is defined at the top of this file.

      -- Expose the picker function globally so keymaps.lua can access it
      _G.atomic_theme_picker = open_theme_picker

      -- Watch lua/matugen.lua for Noctalia desktop theme changes (in addition to SIGUSR1)
      local uv = vim.uv or vim.loop
      local debounce_timer = nil

      local function on_change(err, filename)
        if not err and vim.g.noctalia_mode and (not filename or filename == "matugen.lua") then
          if debounce_timer then
            debounce_timer:stop()
            debounce_timer:close()
            debounce_timer = nil
          end
          debounce_timer = uv.new_timer()
          if debounce_timer then
            debounce_timer:start(200, 0, vim.schedule_wrap(function()
              if vim.g.noctalia_mode then
                _G.reload_noctalia_theme()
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

      local watch_dirs = { vim.fn.stdpath("config") .. "/lua" }
      local default_lua_dir = vim.fn.expand("~/.config/nvim/lua")
      if default_lua_dir ~= watch_dirs[1] then
        table.insert(watch_dirs, default_lua_dir)
      end

      _G._noctalia_fs_watchers = _G._noctalia_fs_watchers or {}
      for _, w in ipairs(_G._noctalia_fs_watchers) do
        pcall(function()
          w:stop()
          w:close()
        end)
      end
      _G._noctalia_fs_watchers = {}

      for _, dir in ipairs(watch_dirs) do
        if vim.fn.isdirectory(dir) == 1 then
          local ev = uv.new_fs_event()
          if ev then
            ev:start(dir, {}, on_change)
            table.insert(_G._noctalia_fs_watchers, ev)
          end
        end
      end
    end,
  },
}
