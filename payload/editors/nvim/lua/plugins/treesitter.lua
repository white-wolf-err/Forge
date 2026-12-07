-- lua/plugins/treesitter.lua
-- AST-powered Syntax Highlighting, Smart Textobjects, Auto-tagging & Minimal Sticky Context
--
-- nvim-treesitter master branch (2025+) removed the old `nvim-treesitter.configs` module.
-- Highlight & indent are now Neovim-native. Parser installation uses the new API.
-- Textobject keymaps are set up directly via nvim-treesitter-textobjects' new module API.

-- Parsers we always want installed
local ensure_parsers = {
  "bash",
  "c",
  "cpp",
  "diff",
  "go",
  "html",
  "css",
  "hyprlang",
  "java",
  "javascript",
  "json",
  "lua",
  "luadoc",
  "markdown",
  "markdown_inline",
  "python",
  "query",
  "regex",
  "rust",
  "sql",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    build = ":TSUpdate",
    event = { "BufReadPost", "BufNewFile" },
    cmd = { "TSUpdate", "TSInstall", "TSLog" },
    dependencies = {
      "nvim-treesitter/nvim-treesitter-textobjects",
    },
    config = function()
      -- Auto-install any missing parsers from our list
      local ok_info, ts_info = pcall(require, "nvim-treesitter.info")
      local installed = ok_info and ts_info.installed_parsers and ts_info.installed_parsers() or {}
      local installed_set = {}
      for _, lang in ipairs(installed) do
        installed_set[lang] = true
      end
      local to_install = {}
      for _, lang in ipairs(ensure_parsers) do
        if not installed_set[lang] then
          local runtime_parser = vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", false)
          if #runtime_parser > 0 then
            installed_set[lang] = true
          else
            table.insert(to_install, lang)
          end
        end
      end
      if #to_install > 0 then
        pcall(function()
          vim.cmd("TSInstall " .. table.concat(to_install, " "))
        end)
      end

      -- Auto-install parser when entering a buffer with no parser
      -- Only attempts install for languages nvim-treesitter actually supports
      -- (avoids warnings for plugin filetypes like snacks_notif, atomic_cheatsheet, .txt, etc.)
      local ts_parsers_ok, ts_parsers = pcall(require, "nvim-treesitter.parsers")
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("ts-auto-install", { clear = true }),
        callback = function(args)
          local ft = vim.bo[args.buf].filetype
          if ft == "" then
            return
          end
          -- Map filetype to parser name (they're usually the same)
          local lang = vim.treesitter.language.get_lang(ft)
          if not lang then
            return
          end
          -- Already installed? skip
          if installed_set[lang] then
            return
          end
          -- Check if the parser binary already exists on disk
          local runtime_parser = vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", false)
          if #runtime_parser > 0 then
            installed_set[lang] = true
            return
          end
          -- Only attempt TSInstall if nvim-treesitter knows about this language
          -- This prevents warnings like "skipping unsupported language: snacks_notif"
          if ts_parsers_ok and ts_parsers.configs and ts_parsers.configs[lang] then
            pcall(function()
              vim.cmd("TSInstall " .. lang)
              installed_set[lang] = true
            end)
          end
        end,
      })

      -- Load treesitter compat shim for Neovim 0.12+ query predicate changes
      pcall(function()
        require("core.treesitter_compat").setup()
      end)

      -- ── Textobjects Setup ────────────────────────────────────────────
      -- Configure textobjects plugin (lookahead, set_jumps)
      require("nvim-treesitter-textobjects").setup({
        select = {
          lookahead = true,
        },
        move = {
          set_jumps = true,
        },
      })

      -- ── Textobject Selection Keymaps ──────────────────────────────────
      local select_textobject = require("nvim-treesitter-textobjects.select").select_textobject
      local select_maps = {
        ["af"] = { "@function.outer", "Select around function" },
        ["if"] = { "@function.inner", "Select inside function body" },
        ["ac"] = { "@class.outer", "Select around class/struct" },
        ["ic"] = { "@class.inner", "Select inside class/struct" },
        ["ai"] = { "@conditional.outer", "Select around conditional" },
        ["ii"] = { "@conditional.inner", "Select inside conditional" },
        ["al"] = { "@loop.outer", "Select around loop" },
        ["il"] = { "@loop.inner", "Select inside loop" },
        ["ab"] = { "@block.outer", "Select around block" },
        ["ib"] = { "@block.inner", "Select inside block" },
        ["aa"] = { "@parameter.outer", "Select around parameter" },
        ["ia"] = { "@parameter.inner", "Select inside parameter" },
      }
      for key, mapping in pairs(select_maps) do
        vim.keymap.set({ "x", "o" }, key, function()
          select_textobject(mapping[1])
        end, { desc = mapping[2] })
      end

      -- ── Textobject Movement Keymaps ───────────────────────────────────
      local move = require("nvim-treesitter-textobjects.move")
      local move_maps = {
        -- goto_next_start
        { "]f", "goto_next_start", "@function.outer", "Next function start" },
        { "]b", "goto_next_start", "@block.outer", "Next block start" },
        { "]c", "goto_next_start", "@class.outer", "Next class start" },
        { "]i", "goto_next_start", "@conditional.outer", "Next if-block start" },
        { "]l", "goto_next_start", "@loop.outer", "Next loop start" },
        { "]a", "goto_next_start", "@parameter.inner", "Next argument" },
        -- goto_next_end
        { "]F", "goto_next_end", "@function.outer", "Next function end" },
        { "]B", "goto_next_end", "@block.outer", "Next block end" },
        { "]C", "goto_next_end", "@class.outer", "Next class end" },
        { "]I", "goto_next_end", "@conditional.outer", "Next if-block end" },
        { "]L", "goto_next_end", "@loop.outer", "Next loop end" },
        -- goto_previous_start
        { "[f", "goto_previous_start", "@function.outer", "Previous function start" },
        { "[b", "goto_previous_start", "@block.outer", "Previous block start" },
        { "[c", "goto_previous_start", "@class.outer", "Previous class start" },
        { "[i", "goto_previous_start", "@conditional.outer", "Previous if-block start" },
        { "[l", "goto_previous_start", "@loop.outer", "Previous loop start" },
        { "[a", "goto_previous_start", "@parameter.inner", "Previous argument" },
        -- goto_previous_end
        { "[F", "goto_previous_end", "@function.outer", "Previous function end" },
        { "[B", "goto_previous_end", "@block.outer", "Previous block end" },
        { "[C", "goto_previous_end", "@class.outer", "Previous class end" },
        { "[I", "goto_previous_end", "@conditional.outer", "Previous if-block end" },
        { "[L", "goto_previous_end", "@loop.outer", "Previous loop end" },
      }
      for _, m in ipairs(move_maps) do
        vim.keymap.set({ "n", "x", "o" }, m[1], function()
          move[m[2]](m[3])
        end, { desc = m[4] })
      end

      -- ── Textobject Swap Keymaps ───────────────────────────────────────
      local swap = require("nvim-treesitter-textobjects.swap")
      vim.keymap.set("n", "<leader>cx", function()
        swap.swap_next("@parameter.inner")
      end, { desc = "Swap parameter with next" })
      vim.keymap.set("n", "<leader>cX", function()
        swap.swap_previous("@parameter.inner")
      end, { desc = "Swap parameter with previous" })
    end,
  },

  -- HTML / JSX / TSX / XML Auto-tag closing and renaming
  {
    "windwp/nvim-ts-autotag",
    event = { "BufReadPost", "BufNewFile" },
    opts = {},
  },

  -- Minimal Sticky Context Header (Never covers screen; max 3 lines)
  {
    "nvim-treesitter/nvim-treesitter-context",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      max_lines = 3,          -- Keep strictly minimal: at most 3 lines
      min_window_height = 20, -- Automatically disables on small window splits
      line_numbers = true,
      multiline_threshold = 1,
      trim_scope = "outer",
      mode = "cursor",
      separator = "─", -- Clean single line separator
      on_attach = function(buf)
        local ft = vim.bo[buf].filetype
        if ft == "markdown" or ft == "help" or ft == "text" or ft == "gitcommit" or ft == "" then
          return false
        end
        return true
      end,
    },
    -- Toggle function: `require("treesitter-context").toggle()`
    -- Keymap (e.g. <leader>th) will be registered in keymaps phase.
  },
}
