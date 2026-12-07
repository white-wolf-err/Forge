-- lua/plugins/tools.lua
-- Utility Toolkit: which-key, trouble, aerial, undotree, persistence,
-- inc-rename, guess-indent, todo-comments, dressing, vim-suda, comment-box

-- Shared Trouble in-panel quickfix helper: jumps to the selected item
-- and invokes the global cursor-tolerant quickfix engine.
local function trouble_quickfix(view, ctx)
  if ctx.item then
    view:jump(ctx.item)
    vim.schedule(function()
      if _G.atomic_quickfix then
        _G.atomic_quickfix()
      else
        vim.lsp.buf.code_action({ apply = true })
      end
    end)
  end
end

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
        { "<leader>cb", group = "Comment Box", icon = "󰅺 ", mode = { "n", "v" } },
        { "<leader>d", group = "Debug (DAP)", icon = " " },
        { "<leader>f", group = "Find / Search", icon = " " },
        { "<leader>g", group = "Git", icon = "󰊢 " },
        { "<leader>h", group = "Harpoon", icon = "󰛢 " },
        { "<leader>q", group = "Quickfix / Session", icon = "󰁨 " },
        { "<leader>qf", desc = "Quick Fix (Code Action)", icon = "󰁨 " },
        { "<leader>qF", desc = "Quick Fix All (Auto-fix)", icon = "󰁨 " },
        { "<leader>cF", desc = "Fix All (Auto-fix)", icon = "󰅩 " },
        { "<leader>cR", desc = "Rename file on disk", icon = "󰅩 " },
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
      keys = {
        -- 1-click / 1-key quick fix directly from inside Trouble!
        qf = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action for item",
        },
        a = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action for item",
        },
        ["<M-CR>"] = {
          action = trouble_quickfix,
          desc = "Quick Fix (Alt+Enter)",
        },
        ["<leader>ca"] = {
          action = trouble_quickfix,
          desc = "Quick Fix / Code Action",
        },
      },
    },
    -- Keymaps (<leader>tt diagnostics, <leader>td document diagnostics,
    -- <leader>tq quickfix, <leader>tQ qflist) are registered centrally in lua/core/keymaps.lua.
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
    -- Keymap (<leader>at / <leader>cs toggle outline) registered in keymaps phase.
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
    -- Keymap (<leader>ut toggle) registered in keymaps phase.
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
    -- Keymaps (<leader>qs restore, <leader>ql restore last, <leader>qd stop session)
    -- registered in keymaps phase.
    -- Available actions:
    --   require("persistence").load()                -- restore session for cwd
    --   require("persistence").select()              -- pick a session
    --   require("persistence").load({ last = true }) -- restore last session
    --   require("persistence").stop()                -- stop auto-saving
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
    -- Usage: :IncRename <new_name>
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
      if _G.Snacks and Snacks.picker then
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

-- ─────────────────────────────────────────────
-- ◈ COMMENT-BOX.NVIM
--   Draw styled boxes and titled lines around comments
-- ─────────────────────────────────────────────
  {
    "LudoPinelli/comment-box.nvim",
    event = { "BufReadPost", "BufNewFile" },
    cmd = {
      "CBllbox",
      "CBccbox",
      "CBlabox",
      "CBcabox",
      "CBllline",
      "CBccline",
      "CBline",
      "CBd",
      "CBy",
      "CBcatalog",
    },
    opts = {
      doc_width = 80,
      box_width = 60,
      borders = {
        top          = "─",
        bottom       = "─",
        left         = "│",
        right        = "│",
        top_left     = "╭",
        top_right    = "╮",
        bottom_left  = "╰",
        bottom_right = "╯",
      },
      line_width = 70,
      lines = {
        line         = "─",
        line_start   = "─",
        line_end     = "─",
        title_left   = "─",
        title_right  = "─",
      },
      outer_blank_lines_above = false,
      outer_blank_lines_below = false,
      inner_blank_lines = false,
      line_blank_line_above = false,
      line_blank_line_below = false,
      comment_style = "line",
    },
    config = function(_, opts)
      local cb = require("comment-box")
      cb.setup(opts)

      -- Register Custom Style 23: Equals Banner (Adapted === with no side vertical borders)
      -- Formats as:
      --   # =====================================================================
      --   # COMMENT CONTENT
      --   # =====================================================================
      local cat = require("comment-box.catalog")
      cat.boxes[23] = {
        top          = "=",
        bottom       = "=",
        left         = " ",
        right        = " ",
        top_left     = "=",
        top_right    = "=",
        bottom_left  = "=",
        bottom_right = "=",
      }

      -- Enable <CR> inside the visual catalog (:CBcatalog) to select and apply style directly
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "comment-box",
        callback = function(args)
          -- Set interactive <CR> keymap inside the catalog window
          vim.keymap.set("n", "<CR>", function()
            local cursor = vim.api.nvim_win_get_cursor(0)
            local lnum = cursor[1]
            local style_num = nil
            local is_line_cat = false

            -- Check if cursor is in LINES section (BOXES appears before LINES;
            -- check BOXES first so the top "BOXES & LINES" header resolves cleanly)
            local buf_lines = vim.api.nvim_buf_get_lines(args.buf, 0, lnum, false)
            for _, l in ipairs(buf_lines) do
              if l:find("BOXES") then
                is_line_cat = false
              elseif l:find("LINES") then
                is_line_cat = true
              end
            end

            -- Find closest style number above cursor
            for i = lnum, 1, -1 do
              local text = vim.api.nvim_buf_get_lines(args.buf, i - 1, i, false)[1] or ""
              local num = text:match("^%s*(%d+)%s*%-")
              if num then
                style_num = tonumber(num)
                break
              end
            end

            if style_num then
              -- Close catalog window
              pcall(function()
                require("comment-box.catalog_view").close()
              end)
              -- Apply style to active buffer
              if is_line_cat then
                vim.cmd("CBllline " .. style_num)
              else
                vim.cmd("CBlabox " .. style_num)
              end
              vim.notify("Applied Comment Box style " .. style_num, vim.log.levels.INFO)
            else
              vim.notify("Move cursor to a style in the catalog and press <CR>", vim.log.levels.WARN)
            end
          end, { buffer = args.buf, silent = true, desc = "Apply selected style to buffer" })
        end,
      })
    end,
  },
}
