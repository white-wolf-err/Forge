-- lua/plugins/navigation.lua
-- Fast Motion: flash.nvim (screen teleportation) + harpoon2 (file bookmarks)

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
    -- Keymaps (e.g. s for flash jump, S for treesitter select, r for remote operator)
    -- will be registered during the central keymaps phase.
    -- Available actions for keymaps:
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
    -- Keymaps (e.g. <leader>ha add, <leader>hh menu, <leader>1-5 select)
    -- will be registered during the central keymaps phase.
    -- Available actions for keymaps:
    --   require("harpoon"):list():add()          -- Add current file
    --   require("harpoon"):list():select(N)      -- Jump to file N
    --   harpoon.ui:toggle_quick_menu(harpoon:list()) -- Toggle visual menu
  },

-- ─────────────────────────────────────────────
-- ◈ VIM-VISUAL-MULTI
--   Real Multi-Cursor Editing (VSCode / Zed style)
--   Ctrl+D to select word under cursor / next
--   match, or highlight substring (e.g. "hello"
--   inside "hello_world") and Ctrl+D to multi-edit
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
