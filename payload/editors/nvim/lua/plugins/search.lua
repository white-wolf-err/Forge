-- lua/plugins/search.lua
-- Project Search: snacks.nvim (picker, notifier, terminal, dashboard, words, bufdelete, bigfile)
-- + grug-far.nvim (project-wide search & replace)

return {
-- ─────────────────────────────────────────────
-- ◈ SNACKS.NVIM
--   Multi-Module Utility Plugin (folke)
--   Modules: picker, notifier, terminal,
--   dashboard, words, bufdelete, bigfile
-- ─────────────────────────────────────────────
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    config = function(_, opts)
      require("snacks").setup(opts)
      if Snacks and Snacks.picker then
        Snacks.picker.setup()
      end
    end,
    opts = {
      -- ── Picker: Fuzzy finder for files, grep, buffers, LSP ────
      picker = {
        enabled = true,
        ui_select = true, -- Use snacks picker for vim.ui.select()
        win = {
          input = {
            border = "single",
            keys = {
              ["<c-w>l"] = { "focus_preview", mode = { "i", "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "i", "n" } },
            },
          },
          list = {
            border = "single",
            keys = {
              ["<c-w>l"] = { "focus_preview", mode = { "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "n" } },
            },
          },
          preview = {
            border = "single",
            keys = {
              ["<c-w>h"] = { "focus_input", mode = { "n" } },
              ["<c-w>w"] = { "cycle_win", mode = { "n" } },
            },
          },
        },
        sources = {
          files = {
            layout = { preview = false },
          },
          buffers = {
            layout = { preview = false },
          },
          recent = {
            layout = { preview = false },
          },
          keymaps = {
            layout = { preview = false },
          },
          help = {
            layout = { preview = false },
          },
          commands = {
            layout = { preview = false },
          },
          colorschemes = {
            layout = { preview = false },
          },
          grep = {
            layout = { preview = true },
          },
          grep_word = {
            layout = { preview = true },
          },
        },
        -- Keymaps (e.g. <leader>ff files, <leader>fg grep, <leader>fb buffers)
        -- are registered centrally in lua/core/keymaps.lua.
        -- Available pickers:
        --   Snacks.picker.files()
        --   Snacks.picker.grep()
        --   Snacks.picker.buffers()
        --   Snacks.picker.recent()
        --   Snacks.picker.help()
        --   Snacks.picker.keymaps()
        --   Snacks.picker.colorschemes()
        --   Snacks.picker.lsp_definitions()
        --   Snacks.picker.lsp_references()
        --   Snacks.picker.lsp_implementations()
        --   Snacks.picker.lsp_type_definitions()
        --   Snacks.picker.lsp_symbols()
        --   Snacks.picker.diagnostics()
        --   Snacks.picker.diagnostics_buffer()
      },

      -- ── Notification Styles: Single border & line wrap for long errors ────
      styles = {
        notification = {
          border = "single",
          wo = {
            wrap = true, -- Wrap long lines instead of cutting them off with ellipsis (...)
          },
        },
      },

      -- ── Notifier: Toast notifications (top-right corner) ────
      notifier = {
        enabled = true,
        timeout = 4000,
        style = "compact", -- Clean, minimal notification style
        width = { min = 40, max = 0.8 }, -- Allow up to 80% screen width so long paths/errors don't truncate
        margin = { top = 1, right = 2, bottom = 0 }, -- Clean margin from top and right screen edges
      },

      -- ── Terminal: Floating terminal toggle ────
      terminal = {
        enabled = true,
        win = {
          border = "single",
          position = "float",
          width = 0.8,
          height = 0.75,
          wo = {
            winbar = "",
          },
        },
        -- Keymaps (<C-t>, <A-t>) registered in lua/core/keymaps.lua.
      },

      -- ── Dashboard: Startup screen (configured in ui.lua) ────
      dashboard = {
        enabled = true,
      },

      -- ── Words: Auto-highlight word under cursor + jump ────
      words = {
        enabled = true,
        debounce = 200,
        -- Jump keymaps (]w next, [w prev) registered in lua/core/keymaps.lua.
      },

      -- ── Bufdelete: Safe buffer deletion ──────
      -- Usage: Snacks.bufdelete() — closes buffer without breaking layout.
      -- Keymaps (<leader>bd, <leader>bx) registered in lua/core/keymaps.lua.

      -- ── Bigfile: Large File Protection ───────
      bigfile = {
        enabled = true,
        notify = true,
        size = 1.5 * 1024 * 1024, -- 1.5MB
      },

      -- ── Disabled modules ─────────────────────
      indent = { enabled = false },  -- We use hlchunk.nvim instead
      input = { enabled = false },   -- We use dressing.nvim / vim.ui.input
      scope = { enabled = false },   -- We use hlchunk.nvim instead
      scroll = { enabled = false },  -- Native scrolling is fine
      statuscolumn = { enabled = false },
    },
  },

-- ─────────────────────────────────────────────
-- ◈ GRUG-FAR.NVIM
--   Project-Wide Search & Replace
--   Opens a live preview buffer showing all
--   matches across the project.
--   Apply replacements selectively or all at
--   once.
-- ─────────────────────────────────────────────
  {
    "MagicDuck/grug-far.nvim",
    cmd = "GrugFar",
    opts = {
      headerMaxWidth = 80,
      -- Keymap (<leader>sr) registered in lua/core/keymaps.lua.
    },
  },
}
