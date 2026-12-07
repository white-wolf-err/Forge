-- lua/plugins/completion.lua
-- Rust-powered autocompletion (blink.cmp) + Snippet engine (LuaSnip)
-- Styled with NvChad's "Atom Colored" completion menu aesthetic:
--   [ COLORED_ICON ] [ label ] [ Kind ]
-- with colored kind-icon background pills and clean single-border docs.

-- ── NvChad-style LSP Kind Icons ────────────────
-- Exact icon set from NvChad's lspkind module for visual consistency
local kind_icons = {
  Namespace = "󰌗",
  Text = "󰉿",
  Method = "󰆧",
  Function = "󰆧",
  Constructor = "",
  Field = "󰜢",
  Variable = "󰀫",
  Class = "󰠱",
  Interface = "",
  Module = "",
  Property = "󰜢",
  Unit = "󰑭",
  Value = "󰎠",
  Enum = "",
  Keyword = "󰌋",
  Snippet = "",
  Color = "󱓻",
  File = "󰈚",
  Reference = "󰈇",
  Folder = "󰉋",
  EnumMember = "",
  Constant = "󰏿",
  Struct = "󰙅",
  Event = "",
  Operator = "󰆕",
  TypeParameter = "󰊄",
}

return {
-- ─────────────────────────────────────────────
-- ◈ LUASNIP
--   Snippet Expansion Engine
--   Provides 3000+ VS Code-compatible snippets
--   for all languages
-- ─────────────────────────────────────────────
  {
    "L3MON4D3/LuaSnip",
    version = "v2.*",
    build = "make install_jsregexp",
    dependencies = {
      "rafamadriz/friendly-snippets",
    },
    config = function()
      require("luasnip.loaders.from_vscode").lazy_load()
    end,
  },

-- ─────────────────────────────────────────────
-- ◈ BLINK.CMP
--   Rust-Powered Completion Engine
--   Fastest completion in the Neovim ecosystem
--   (sub-1ms fuzzy matching)
--   Styled with NvChad's "Atom Colored" menu
--   layout
-- ─────────────────────────────────────────────
  {
    "saghen/blink.cmp",
    version = "1.*",
    build = "cargo build --release",
    dependencies = { "L3MON4D3/LuaSnip" },
    event = "InsertEnter",
    opts = {
      -- ── Snippet Engine ───────────────────────
      snippets = { preset = "luasnip" },

      -- ── Fuzzy Matching ───────────────────────
      fuzzy = { implementation = "prefer_rust" },

      -- ── Appearance ───────────────────────────
      appearance = { nerd_font_variant = "mono" },

      -- ── Sources ──────────────────────────────
      sources = {
        default = { "lazydev", "lsp", "path", "snippets", "buffer" },
        providers = {
          lazydev = {
            name = "LazyDev",
            module = "lazydev.integrations.blink",
            score_offset = 100, -- Prioritize Neovim API completions in Lua files
          },
        },
      },

      -- ── Keymaps ──────────────────────────────
      -- Completion keybinds will be configured during the central keymaps phase.
      -- Planned bindings: <CR> accept, <Tab>/<S-Tab> navigate, <C-space> trigger,
      -- <C-e> cancel, <C-b>/<C-f> scroll docs.
      keymap = {
        preset = "enter",
        ["<CR>"] = { "select_and_accept", "fallback" },
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      },

      -- ── Completion Menu ──────────────────────
      completion = {
        list = {
          selection = {
            preselect = true,
            auto_insert = false,
          },
        },
        -- No ghost text (clean editor, no visual noise)
        ghost_text = { enabled = false },

        -- Auto-brackets: completing `print` auto-adds `()`
        accept = { auto_brackets = { enabled = true } },

        -- ── Documentation Window ───────────────
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 150,
          window = {
            border = "single",
            scrollbar = false,
          },
        },

        -- ── Menu Styling (NvChad "Atom Colored" Aesthetic) ────
        -- Layout: [ ICON_PILL ] [ label ] [ Kind_Text ]
        -- The kind_icon gets padded with spaces to create the "pill" look,
        -- and uses the kind's highlight group for a colored background effect.
        menu = {
          scrollbar = false,
          border = "single",
          draw = {
            padding = { 0, 1 },
            columns = {
              { "kind_icon" },
              { "label" },
              { "kind" },
            },
            components = {
              kind_icon = {
                text = function(ctx)
                  local icon = kind_icons[ctx.kind] or "󰈚"
                  return " " .. icon .. " " -- Padded pill style
                end,
                highlight = function(ctx)
                  return "BlinkCmpKind" .. ctx.kind
                end,
              },
              kind = {
                text = function(ctx)
                  return ctx.kind
                end,
                highlight = function(_)
                  return "Comment" -- Subtle, dimmed kind text (NvChad atom style)
                end,
              },
            },
          },
        },
      },

      -- ── Signature Help ───────────────────────
      -- Shows function parameter hints as you type (active param highlighted)
      signature = {
        enabled = true,
        window = {
          show_documentation = true,
          border = "single",
        },
      },

      -- ── Cmdline Completion ───────────────────
      -- Completion also works in the command line (`:`)
      cmdline = { enabled = true },
    },
  },
}
