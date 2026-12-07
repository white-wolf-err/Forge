# Inline Testing Engine: Neotest

<div class="atomic-badges">
  <span class="atomic-badge">Tier 5: Workflow</span>
  <span class="atomic-badge">38 Lines</span>
  <span class="atomic-badge">Neotest Core</span>
  <span class="atomic-badge">Virtual Text Results</span>
  <span class="atomic-badge">JUnit & Go Adapters</span>
</div>

Test execution in Atomic Neovim v2 is managed by **`nvim-neotest/neotest`** inside **`lua/plugins/test.lua` (38 lines)**. It discovers test suites from TreeSitter AST hierarchies, renders pass/fail virtual text beside test signatures, opens assertion output automatically, and supports Java (JUnit) and Go (`neotest-golang`) adapters out of the box.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/test.lua` | Unified test runner adapters, indicators, and output management |
| **Line Count** | 38 lines | Lean, modular test runner configuration |
| **Primary Plugins** | `nvim-neotest/neotest`, `rcasia/neotest-java`, `fredrikaverpil/neotest-golang` | Multi-language test discovery, execution, and tree reporting |
| **Architecture Role** | Tier 5: Developer Workflow | Closes the loop between code edits, unit test verification, and debugging |
| **Debugger Hook** | `strategy = "dap"` | Run any unit test under `nvim-dap` breakpoints (`neotest.run.run({ strategy = "dap" })`) |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/test.lua`. Use the copy button in the top-right corner to copy the configuration directly.

```lua title="lua/plugins/test.lua" linenums="1"
-- lua/plugins/test.lua
-- Neotest: Run/debug tests inline with visual indicators.
-- Configured for Java (JUnit) and Go (neotest-golang). Add adapters as needed.

return {
  {
    "nvim-neotest/neotest",
    lazy = true,
    dependencies = {
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      "rcasia/neotest-java",
      "fredrikaverpil/neotest-golang",
    },
    config = function()
      require("neotest").setup({
        adapters = {
          require("neotest-java")({}),
          require("neotest-golang")({}),
        },
        status = { virtual_text = true },
        output = { open_on_run = true },
        quickfix = { open = false },
      })
    end,
    -- Keymaps (<leader>Tr run nearest, <leader>Tf run file,
    -- <leader>Ts toggle summary, <leader>To output)
    -- are registered centrally in lua/core/keymaps.lua.
    -- Available actions:
    --   require("neotest").run.run()                           -- nearest test
    --   require("neotest").run.run(vim.fn.expand("%"))         -- current file
    --   require("neotest").run.run({ strategy = "dap" })       -- debug test
    --   require("neotest").summary.toggle()                    -- summary panel
    --   require("neotest").output.open({ enter = true })       -- output window
    --   require("neotest").output_panel.toggle()               -- output panel
  },
}
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. AST Test Discovery & Virtual Text Indicators (`Lines 16-26`)

```lua title="lua/plugins/test.lua (Lines 16-26)" linenums="16"
    config = function()
      require("neotest").setup({
        adapters = {
          require("neotest-java")({}),
          require("neotest-golang")({}),
        },
        status = { virtual_text = true },
        output = { open_on_run = true },
        quickfix = { open = false },
      })
    end,
```

- **TreeSitter-Based Discovery**: Queries TreeSitter syntax trees for language-specific tests (`@Test` in Java via `neotest-java`, `Test*` functions in Go via `neotest-golang`).
- **`status = { virtual_text = true }`**: Displays pass/fail/running indicators inline beside test signatures.
- **`output = { open_on_run = true }` & `quickfix = { open = false }`**: Opens the floating assertion output popup cleanly without hijacking your Vim quickfix split.

---

### 2. Testing Under the DAP Debugger

Neotest integrates directly with `nvim-dap`:
```lua
require("neotest").run.run({ strategy = "dap" })
```
Place a breakpoint (`<leader>db`) inside a Java or Go test and invoke the DAP strategy (or `:lua require("neotest").run.run({ strategy = "dap" })`) to pause and inspect variables inside your test case.

---

## ⌨️ Complete Keymap Reference (`lua/core/keymaps.lua`)

| Keybinding | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>Tr` | Normal | `require("neotest").run.run()` | Run nearest test under cursor |
| `<leader>Tf` | Normal | `require("neotest").run.run(vim.fn.expand("%"))` | Run all tests in current file |
| `<leader>Ts` | Normal | `require("neotest").summary.toggle()` | Toggle test suite summary tree panel |
| `<leader>To` | Normal | `require("neotest").output.open({ enter = true })` | Open test assertion output window |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["Buffer with Unit Tests (Java / Go)"] --> B["TreeSitter AST Query"]
    B --> C["Neotest Engine"]
    
    C --> D1["neotest-java (JUnit)"]
    C --> D2["neotest-golang (go test)"]
    
    C --> E1["Virtual Text Status Indicators"]
    C --> E2["Output Window (<leader>To)"]
    C --> E3["Summary Sidebar (<leader>Ts)"]
    C --> E4["nvim-dap Hook (strategy = dap)"]
```
