-- lua/plugins/git.lua
-- Git Integration: gitsigns (gutter signs + inline blame) + diffview (diff viewer)
-- LazyGit is launched via Snacks.terminal (configured in search.lua).

return {
-- ─────────────────────────────────────────────
-- ◈ GITSIGNS
--   Git Gutter Signs + Inline Blame + Hunk
--   Staging
--   Shows added/changed/deleted indicators in
--   the sign column.
-- ─────────────────────────────────────────────
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      signs = {
        add = { text = "│" },
        change = { text = "│" },
        delete = { text = "󰍵" },
        topdelete = { text = "‾" },
        changedelete = { text = "~" },
        untracked = { text = "│" },
      },
      signs_staged = {
        add = { text = "│" },
        change = { text = "│" },
        delete = { text = "󰍵" },
        topdelete = { text = "‾" },
        changedelete = { text = "~" },
      },
      preview_config = {
        border = "single",
      },
      current_line_blame = false, -- Toggle with keymap (e.g. <leader>gb)
      current_line_blame_opts = {
        virt_text = true,
        virt_text_pos = "eol",
        delay = 300,
      },
      current_line_blame_formatter = "  <author>, <author_time:%R> • <summary>",
      -- Keymaps (e.g. <leader>gn next hunk, <leader>gp prev, <leader>gs stage, <leader>gh preview)
      -- will be registered during the central keymaps phase.
      -- Available actions for keymaps:
      --   gitsigns.stage_hunk()
      --   gitsigns.reset_hunk()
      --   gitsigns.undo_stage_hunk()
      --   gitsigns.preview_hunk()
      --   gitsigns.blame_line({ full = true })
      --   gitsigns.toggle_current_line_blame()
      --   gitsigns.diffthis()
      --   gitsigns.toggle_deleted()
      --   gitsigns.nav_hunk("next")
      --   gitsigns.nav_hunk("prev")
    },
  },

-- ─────────────────────────────────────────────
-- ◈ DIFFVIEW
--   Full Git Diff Viewer & Merge Conflict
--   Resolver
--   Side-by-side file diffs, file history,
--   merge tool.
-- ─────────────────────────────────────────────
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    opts = {
      enhanced_diff_hl = true,
      view = {
        default = { layout = "diff2_horizontal" },
        merge_tool = { layout = "diff3_horizontal" },
      },
    },
    -- Keymaps (e.g. <leader>gd open diffview, <leader>gf file history)
    -- will be registered during the central keymaps phase.
  },
}
