-- lua/plugins/explorer.lua
-- Dual File Management: Neo-tree (IDE Sidebar) + Oil (Inline Buffer Editing)
-- Styled with NvChad-inspired aesthetics: darker sidebar, clean separators, high-contrast git badges

return {
-- ─────────────────────────────────────────────
-- ◈ NEO-TREE
--   Full IDE-grade Sidebar Explorer
--   3 tabbed sources: Files / Buffers / Git
--   Status
--   Themed to match NvChad's nvim-tree: darker
--   sidebar, hidden separator
-- ─────────────────────────────────────────────
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    cmd = "Neotree",
    -- Keymaps (e.g. <leader>e toggle, <leader>E reveal, <leader>eg git)
    -- will be registered during the central keymaps phase.
    config = function()
      -- ── NvChad-Inspired Highlight Groups ─────
      -- These adapt dynamically: they read the current colorscheme's Normal bg
      -- and derive a slightly darker shade for the sidebar panel, creating the
      -- characteristic NvChad "darker sidebar" depth effect.
      local function get_colors()
        local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
        local bg = normal.bg and string.format("#%06x", normal.bg) or "#1a1b26"

        -- Helper: darken a hex color by a factor (0.0 = black, 1.0 = unchanged)
        local function darken(hex, factor)
          local r = tonumber(hex:sub(2, 3), 16)
          local g = tonumber(hex:sub(4, 5), 16)
          local b = tonumber(hex:sub(6, 7), 16)
          r = math.floor(r * factor)
          g = math.floor(g * factor)
          b = math.floor(b * factor)
          return string.format("#%02x%02x%02x", r, g, b)
        end

        -- Helper: lighten a hex color by a factor
        local function lighten(hex, amount)
          local r = tonumber(hex:sub(2, 3), 16)
          local g = tonumber(hex:sub(4, 5), 16)
          local b = tonumber(hex:sub(6, 7), 16)
          r = math.min(255, math.floor(r + (255 - r) * amount))
          g = math.min(255, math.floor(g + (255 - g) * amount))
          b = math.min(255, math.floor(b + (255 - b) * amount))
          return string.format("#%02x%02x%02x", r, g, b)
        end

        local sidebar_bg = darken(bg, 0.82)         -- Noticeably darker than editor
        local cursor_bg = lighten(sidebar_bg, 0.1)  -- Subtle selection highlight
        local separator = lighten(sidebar_bg, 0.15) -- Visible but not glaring
        local dimmed = lighten(sidebar_bg, 0.35)    -- Structural chrome

        return {
          sidebar_bg = sidebar_bg,
          cursor_bg = cursor_bg,
          separator = separator,
          dimmed = dimmed,
        }
      end

      local function apply_highlights()
        local c = get_colors()

        -- Diagnostic highlight groups
        local diag_error = vim.api.nvim_get_hl(0, { name = "DiagnosticError", link = false })
        local diag_warn = vim.api.nvim_get_hl(0, { name = "DiagnosticWarn", link = false })
        local diag_info = vim.api.nvim_get_hl(0, { name = "DiagnosticInfo", link = false })
        local diag_hint = vim.api.nvim_get_hl(0, { name = "DiagnosticHint", link = false })

        -- Git colors from the diff highlight groups
        local git_add = vim.api.nvim_get_hl(0, { name = "DiffAdd", link = false })
        local git_change = vim.api.nvim_get_hl(0, { name = "DiffChange", link = false })
        local git_delete = vim.api.nvim_get_hl(0, { name = "DiffDelete", link = false })

        local hl_groups = {
          -- ── Core window: darker sidebar bg (NvChad signature look) ────
          NeoTreeNormal = { bg = c.sidebar_bg },
          NeoTreeNormalNC = { bg = c.sidebar_bg },
          NeoTreeEndOfBuffer = { bg = c.sidebar_bg, fg = c.sidebar_bg },
          NeoTreeSignColumn = { bg = c.sidebar_bg },

          -- ── Win separator: invisible seam (NvChad style) ────
          NeoTreeWinSeparator = { fg = c.sidebar_bg, bg = c.sidebar_bg },
          NeoTreeVertSplit = { fg = c.sidebar_bg, bg = c.sidebar_bg },

          -- ── Cursor / selection ───────────────
          NeoTreeCursorLine = { bg = c.cursor_bg },

          -- ── Structural chrome ────────────────
          NeoTreeIndentMarker = { fg = c.dimmed },
          NeoTreeExpander = { fg = c.dimmed },
          NeoTreeDimText = { fg = c.dimmed },

          -- ── Root name ────────────────────────
          NeoTreeRootName = { bold = true, italic = true },

          -- ── Modified indicator ───────────────
          NeoTreeModified = { link = "DiffChange" },

          -- ── Git status colors (inherit from theme's diff highlights) ────
          NeoTreeGitAdded = { fg = git_add.fg },
          NeoTreeGitModified = { fg = git_change.fg },
          NeoTreeGitDeleted = { fg = git_delete.fg },
          NeoTreeGitRenamed = { link = "DiffChange" },
          NeoTreeGitUntracked = { link = "DiffAdd" },
          NeoTreeGitIgnored = { fg = c.dimmed },
          NeoTreeGitUnstaged = { link = "DiffChange" },
          NeoTreeGitStaged = { link = "DiffAdd" },
          NeoTreeGitConflict = { fg = git_delete.fg, bold = true },

          -- ── Float borders (single, clean) ────
          NeoTreeFloatNormal = { bg = c.sidebar_bg },
          NeoTreeFloatBorder = { fg = c.separator, bg = c.sidebar_bg },
          NeoTreeFloatTitle = { bold = true },

          -- ── Source selector tab bar (NvChad-style active/inactive) ────
          NeoTreeTabActive = { fg = diag_info.fg, bg = c.sidebar_bg, bold = true },
          NeoTreeTabInactive = { fg = c.dimmed, bg = c.sidebar_bg },
          NeoTreeTabSeparatorActive = { fg = c.sidebar_bg, bg = c.sidebar_bg },
          NeoTreeTabSeparatorInactive = { fg = c.sidebar_bg, bg = c.sidebar_bg },

          -- ── Diagnostic file highlights ───────
          NeoTreeDiagnosticError = { fg = diag_error.fg },
          NeoTreeDiagnosticWarn = { fg = diag_warn.fg },
          NeoTreeDiagnosticInfo = { fg = diag_info.fg },
          NeoTreeDiagnosticHint = { fg = diag_hint.fg },
        }

        for group, opts in pairs(hl_groups) do
          vim.api.nvim_set_hl(0, group, opts)
        end
      end

      -- Apply highlights now and re-apply on every theme change
      apply_highlights()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("NeoTreeThemeSync", { clear = true }),
        callback = apply_highlights,
      })

      -- ── Neo-tree Setup ───────────────────────
      require("neo-tree").setup({
        close_if_last_window = true,
        popup_border_style = "single",
        enable_git_status = true,
        enable_diagnostics = true,
        sort_case_insensitive = true,

        hide_root_node = true,
        retain_hidden_root_indent = false,

        -- ── Source selector: sleek seamless tabs (Files / Bufs / Git) ────
        source_selector = {
          winbar = true,
          statusline = false,
          show_scrolled_off_parent_node = false,
          sources = {
            { source = "filesystem", display_name = " 󰉓 Files " },
            { source = "buffers", display_name = " 󰈚 Bufs " },
            { source = "git_status", display_name = " 󰊢 Git " },
          },
          content_layout = "center",
          tabs_layout = "equal",
          separator = "",
          separator_active = "",
          show_separator_on_edge = false,
          highlight_tab = "NeoTreeTabInactive",
          highlight_tab_active = "NeoTreeTabActive",
          highlight_background = "NeoTreeNormal",
          highlight_separator = "NeoTreeTabSeparatorInactive",
          highlight_separator_active = "NeoTreeTabSeparatorActive",
        },

        -- ── Sidebar window configuration ───────
        window = {
          position = "left",
          width = 30,
          mapping_options = { noremap = true, nowait = true },
          mappings = {
            -- Core navigation (vim-style: l = open/expand, h = collapse)
            ["l"] = "open",
            ["h"] = "close_node",
            ["<cr>"] = "open",
            ["<tab>"] = "toggle_node",

            -- Open in splits
            ["v"] = "open_vsplit",
            ["s"] = "open_split",
            ["t"] = "open_tabnew",

            -- Floating preview (peek without leaving tree)
            ["P"] = { "toggle_preview", config = { use_float = true, use_image_nvim = false } },

            -- File operations
            ["a"] = { "add", config = { show_path = "relative" } },
            ["A"] = "add_directory",
            ["d"] = "delete",
            ["r"] = "rename",

            -- Cut / copy / paste
            ["x"] = "cut_to_clipboard",
            ["c"] = "copy",
            ["p"] = "paste_from_clipboard",
            ["y"] = "copy_to_clipboard",

            -- UI / meta
            ["q"] = "close_window",
            ["R"] = "refresh",
            ["i"] = "show_file_details",
            ["?"] = "show_help",

            -- Git navigation

            -- Prevent leader key from triggering toggle_node inside tree
            ["<space>"] = false,
            ["w"] = false,
          },
        },

        -- ── Component styling ──────────────────
        default_component_configs = {
          container = { enable_character_fade = true },
          indent = {
            indent_size = 2,
            padding = 1,
            with_markers = true,
            indent_marker = "│",
            last_indent_marker = "└",
            highlight = "NeoTreeIndentMarker",
            with_expanders = true,
            expander_collapsed = "",
            expander_expanded = "",
            expander_highlight = "NeoTreeExpander",
          },
          icon = {
            folder_closed = "󰉋",
            folder_open = "󰉓",
            folder_empty = "󰜮",
            folder_empty_open = "󰜮",
            default = "󰈚",
            highlight = "NeoTreeFileIcon",
          },
          modified = {
            symbol = "●",
            highlight = "NeoTreeModified",
          },
          name = {
            trailing_slash = false,
            use_git_status_colors = true,
            highlight = "NeoTreeFileName",
          },
          git_status = {
            symbols = {
              added = "✚",
              modified = "",
              deleted = "✖",
              renamed = "󰁕",
              untracked = "",
              ignored = "",
              unstaged = "",
              staged = "",
              conflict = "",
            },
          },
          diagnostics = {
            symbols = {
              error = " ",
              warn = " ",
              info = " ",
              hint = " ",
            },
            highlights = {
              error = "NeoTreeDiagnosticError",
              warn = "NeoTreeDiagnosticWarn",
              info = "NeoTreeDiagnosticInfo",
              hint = "NeoTreeDiagnosticHint",
            },
          },
        },

        -- ── Filesystem source ──────────────────
        filesystem = {
          window = {
            mappings = {
              ["H"] = "navigate_up",
              ["<bs>"] = "navigate_up",
              ["."] = "set_root",
              ["<C-x>"] = "clear_filter",
              ["]g"] = "next_git_modified",
              ["[g"] = "prev_git_modified",
            },
          },
          filtered_items = {
            visible = false,
            hide_dotfiles = true,
            hide_gitignored = true,
            hide_by_name = {
              ".git",
              "node_modules",
              "__pycache__",
              ".DS_Store",
              "thumbs.db",
            },
          },
          follow_current_file = {
            enabled = true,
            leave_dirs_open = false,
          },
          group_empty_dirs = false,
          hijack_netrw_behavior = "disabled",
          use_libuv_file_watcher = true,
        },

        -- ── Buffers source ─────────────────────
        buffers = {
          follow_current_file = { enabled = true },
          group_empty_dirs = true,
          show_unloaded = true,
        },

        -- ── Git status source ──────────────────
        git_status = {
          window = {
            position = "float",
          },
        },
      })

      -- Re-apply custom highlights immediately after setup so neo-tree internal defaults don't override
      apply_highlights()
    end,
  },

-- ─────────────────────────────────────────────
-- ◈ OIL.NVIM
--   Inline Buffer File Editor
--   Edit directories as text. Rename = cw,
--   Create = o, Delete = dd, :w
-- ─────────────────────────────────────────────
  {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = "Oil",
    -- Keymaps (e.g. `-` to open parent, `<leader>o` for floating Oil)
    -- will be registered during the central keymaps phase.
    opts = {
      -- Show file icons in the listing
      columns = { "icon" },

      -- Float window styling (NvChad-inspired: clean single border)
      float = {
        padding = 2,
        max_width = 90,
        max_height = 30,
        border = "single",
        win_options = {
          winblend = 0,
        },
      },

      -- Oil-internal keymaps (these are WITHIN the Oil buffer, not global)
      keymaps = {
        ["<CR>"] = "actions.select",
        ["-"] = "actions.parent",
        ["_"] = "actions.open_cwd",
        ["`"] = "actions.cd",
        ["~"] = "actions.tcd",
        ["gs"] = "actions.change_sort",
        ["gx"] = "actions.open_external",
        ["g."] = "actions.toggle_hidden",
        ["g\\"] = "actions.toggle_trash",
        ["q"] = "actions.close",
        ["<Esc>"] = "actions.close",

        -- Disable Oil defaults that clash with window navigation
        ["<C-l>"] = false,
        ["<C-h>"] = false,
        ["<C-j>"] = false,
        ["<C-k>"] = false,

        -- Use Meta key for splits instead
        ["<M-v>"] = { "actions.select", opts = { vertical = true }, desc = "Open in vertical split" },
        ["<M-s>"] = { "actions.select", opts = { horizontal = true }, desc = "Open in horizontal split" },
      },

      -- Show dotfiles / hidden files by default
      view_options = {
        show_hidden = true,
        -- Files that are never shown (even with hidden = true)
        is_always_hidden = function(name, _)
          return name == ".." or name == ".git"
        end,
      },
    },
  },
}
