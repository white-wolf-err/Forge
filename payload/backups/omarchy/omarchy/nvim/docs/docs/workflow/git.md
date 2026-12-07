# Git Integration & Merge Conflicts: Gitsigns & Diffview

<div class="atomic-badges">
  <span class="atomic-badge">Tier 5: Workflow</span>
  <span class="atomic-badge">78 Lines</span>
  <span class="atomic-badge">Gitsigns Gutter</span>
  <span class="atomic-badge">Inline Git Blame</span>
  <span class="atomic-badge">Diffview 3-Way Merge</span>
</div>

Version control integration in Atomic Neovim v2 inside **`lua/plugins/git.lua` (78 lines)** combines micro-level hunk manipulation in the active editor buffer via **`lewis6991/gitsigns.nvim`** with macro-level repository diffing and 3-way merge conflict resolution via **`sindrets/diffview.nvim`**.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/git.lua` | Git status indicators, hunk staging, single-border previews, and visual diff windows |
| **Line Count** | 78 lines | High-efficiency version control suite with zero terminal context-switching |
| **Primary Plugins** | `lewis6991/gitsigns.nvim`, `sindrets/diffview.nvim` | In-buffer git gutter indicators + full repository diff interface |
| **Performance Profile** | Asynchronous LibUV | Reads `.git/index` non-blockingly without shell spawning overhead |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/git.lua`. Use the copy button in the top-right corner to copy the configuration directly.

```lua title="lua/plugins/git.lua" linenums="1"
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
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. Minimalist Gutter Signs & Single-Border Hunk Previews (`Lines 16-34`)

```lua title="lua/plugins/git.lua (Lines 16-34)" linenums="16"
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
```

- **Clean Vertical Bars (`│`)**: Differentiates working-tree changes (`signs`) from staged changes (`signs_staged`) without crowding the gutter.
- **Uniform Chrome (`preview_config.border = "single"`)**: Floating hunk previews (`<leader>gh`) match the global single-border aesthetic.

---

### 2. End-of-Line Git Blame & Micro-Hunk Actions (`Lines 35-41`)

- **`current_line_blame = false`**: Off by default to keep code clean, toggled anytime with `<leader>gb` (300ms delay, `eol` virtual text) or inspected in full with `<leader>gB`.
- **Hunk Actions Without Leaving the Buffer**:
  - `<leader>gn` / `<leader>gp`: Jump to next / previous changed hunk.
  - `<leader>gs` / `<leader>gr`: Stage or reset the hunk (or Visual line selection) directly.
  - `<leader>gh`: Preview the hunk diff in a single-border float.

---

### 3. Diffview: 2-Way Diff & 3-Way Merge Resolution (`Lines 65-77`)

```lua title="lua/plugins/git.lua (Lines 65-77)" linenums="65"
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
```

- **`DiffviewOpen` (`<leader>gd`)**: Toggles a side-by-side repository diff dashboard (`diff2_horizontal` with `enhanced_diff_hl = true`).
- **`diff3_horizontal` Merge Tool**: Splits Git merge conflicts into synchronized **OURS / BASE / THEIRS** panes.
- **`DiffviewFileHistory %` (`<leader>gf`)**: Opens the commit history timeline for the active file.

---

## ⌨️ Complete Keymap Reference (`lua/core/keymaps.lua`)

| Keybinding | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>gn` | Normal | `gitsigns.nav_hunk("next")` | Jump to next git change hunk |
| `<leader>gp` | Normal | `gitsigns.nav_hunk("prev")` | Jump to previous git change hunk |
| `<leader>gs` | Normal / Visual | `gitsigns.stage_hunk()` | Stage hunk or selected lines |
| `<leader>gr` | Normal / Visual | `gitsigns.reset_hunk()` | Revert hunk or selected lines to HEAD |
| `<leader>gh` | Normal | `gitsigns.preview_hunk()` | Float preview diff of current hunk |
| `<leader>gb` | Normal | `gitsigns.toggle_current_line_blame()` | Toggle inline git blame virtual text |
| `<leader>gB` | Normal | `gitsigns.blame_line({ full = true })` | Full commit metadata float popup |
| `<leader>gd` | Normal | `:DiffviewOpen` / `:DiffviewClose` | Toggle full repository diff dashboard |
| `<leader>gf` | Normal | `:DiffviewFileHistory %` | Browse git commit history for current file |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["Local Git Repository (.git)"] --> B["LibUV Async Watcher"]
    
    B --> C["Gitsigns Core"]
    C --> C1["Sign Column Markers (│, 󰍵)"]
    C --> C2["End of Line Blame Virtual Text"]
    C --> C3["Hunk Operations (<leader>gn/gp/gs/gr/gh)"]
    
    A --> D["Diffview Dashboard"]
    D --> D1["Side-by-side 2-Way Diff (<leader>gd)"]
    D --> D2["3-Way Merge Conflict Resolver"]
    D --> D3["Commit File History (<leader>gf)"]
```
