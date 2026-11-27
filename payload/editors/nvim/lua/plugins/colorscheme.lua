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
    on_change = function(picker, item)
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
      picker:close()
      if item then
        confirmed = true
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

      -- Keymap (<leader>tc theme chooser) will be registered in keymaps phase.
      -- Use: vim.keymap.set("n", "<leader>tc", open_theme_picker, { desc = "[T]heme [C]hooser" })
      -- The `open_theme_picker` function is defined at the top of this file.

      -- Expose the picker function globally so keymaps.lua can access it
      _G.atomic_theme_picker = open_theme_picker

      -- Watch ~/.local/state/omarchy/current and ~/.local/state/omarchy/current/theme for desktop theme changes
      local current_dir = vim.fn.expand("~/.local/state/omarchy/current")
      local theme_dir = vim.fn.expand("~/.local/state/omarchy/current/theme")
      local uv = vim.uv or vim.loop
      local debounce_timer = nil

      local function on_change(err, filename)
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
