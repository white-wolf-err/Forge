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
