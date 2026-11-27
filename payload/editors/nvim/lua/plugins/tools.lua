-- lua/plugins/tools.lua
-- Utility Toolkit: which-key, trouble, aerial, undotree, persistence,
-- inc-rename, bigfile, guess-indent, todo-comments, dressing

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
        { "<leader>d", group = "Debug (DAP)", icon = " " },
        { "<leader>f", group = "Find / Search", icon = " " },
        { "<leader>g", group = "Git", icon = "󰊢 " },
        { "<leader>h", group = "Harpoon", icon = "󰛢 " },
        { "<leader>q", group = "Quick / Session", icon = "󰦛 " },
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
    },
    -- Keymaps (e.g. <leader>xx diagnostics, <leader>xw workspace, <leader>xq quickfix)
    -- will be registered during the central keymaps phase.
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
    -- Keymap (e.g. <leader>co toggle outline) registered in keymaps phase.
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
    -- Keymap (e.g. <leader>uu toggle) registered in keymaps phase.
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
    -- Keymap (e.g. <leader>qs restore, <leader>qd stop session)
    -- registered in keymaps phase.
    -- Available actions:
    --   require("persistence").load()          -- restore session for cwd
    --   require("persistence").select()        -- pick a session
    --   require("persistence").load({ last = true }) -- restore last session
    --   require("persistence").stop()          -- stop auto-saving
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
    -- Keymap (e.g. <leader>cr rename) registered in keymaps phase.
    -- Usage: vim.keymap.set("n", "<leader>cr", function()
    --   return ":IncRename " .. vim.fn.expand("<cword>")
    -- end, { expr = true })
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
    -- Keymaps (e.g. ]t next todo, [t prev, <leader>xt todo list)
    -- registered in keymaps phase.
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
      if Snacks and Snacks.picker then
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
}
