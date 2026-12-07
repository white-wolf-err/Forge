# Interactive Debugging: DAP & DAP-UI

<div class="atomic-badges">
  <span class="atomic-badge">Tier 5: Workflow</span>
  <span class="atomic-badge">100 Lines</span>
  <span class="atomic-badge">Debug Adapter Protocol</span>
  <span class="atomic-badge">Automated DAP-UI Layout</span>
  <span class="atomic-badge">Conditional Breakpoints</span>
</div>

Debugging in Atomic Neovim v2 is powered by **`mfussenegger/nvim-dap`** and **`rcarriga/nvim-dap-ui`** inside **`lua/plugins/dap.lua` (100 lines)**. It provides breakpoints, conditional expressions, call stack frames, variable scopes, watch expressions, REPL/console panels, and automatic Java JDTLS debug adapter wiring.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/plugins/dap.lua` | Core debug client, visual breakpoint signs, and layout panels |
| **Line Count** | 100 lines | Modular debugging configuration with automated lifecycle listeners |
| **Primary Plugins** | `mfussenegger/nvim-dap`, `rcarriga/nvim-dap-ui`, `nvim-neotest/nvim-nio` | Protocol engine + dual-panel debugging layout + async I/O |
| **Active Integration** | Java / JDTLS (via `languages.lua`) | Pre-wired for `java-debug-adapter` + hot code replace + remote JVM attach |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/plugins/dap.lua`. Use the copy button in the top-right corner to copy the configuration directly.

```lua title="lua/plugins/dap.lua" linenums="1"
-- lua/plugins/dap.lua
-- Debug Adapter Protocol: nvim-dap (core) + nvim-dap-ui (visual panels)
-- Java DAP is configured via nvim-jdtls in languages.lua.
-- Other language DAPs are placeholders — uncomment when installed.

return {
-- ─────────────────────────────────────────────
-- ◈ NVIM-DAP
--   Debug Adapter Protocol Client
--   Set breakpoints, step through code, inspect
--   variables, call stacks.
-- ─────────────────────────────────────────────
  {
    "mfussenegger/nvim-dap",
    lazy = true, -- Loaded by nvim-jdtls or on keymap trigger
    config = function()
      -- ── Breakpoint Signs (NvChad-inspired clean icons) ────
      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError", linehl = "", numhl = "" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn", linehl = "", numhl = "" })
      vim.fn.sign_define("DapBreakpointRejected", { text = "", texthl = "DiagnosticError", linehl = "", numhl = "" })
      vim.fn.sign_define("DapLogPoint", { text = "󰛿", texthl = "DiagnosticInfo", linehl = "", numhl = "" })
      vim.fn.sign_define("DapStopped", { text = "", texthl = "DiagnosticOk", linehl = "DapStoppedLine", numhl = "" })

      -- Highlight for the stopped line
      vim.api.nvim_set_hl(0, "DapStoppedLine", { default = true, link = "Visual" })

      -- ── Placeholder: Python DAP (uncomment when debugpy is installed) ────
      -- local dap = require("dap")
      -- dap.adapters.python = {
      --   type = "executable",
      --   command = mason_path("debugpy", "venv", "bin", "python"),
      --   args = { "-m", "debugpy.adapter" },
      -- }
      -- dap.configurations.python = {{
      --   type = "python", request = "launch", name = "Launch file",
      --   program = "${file}",
      -- }}

      -- ── Placeholder: Go DAP (uncomment when delve is installed) ────
      -- dap.adapters.delve = { ... }

      -- ── Placeholder: Rust/C/C++ DAP (uncomment when codelldb is installed)
      -- dap.adapters.codelldb = { ... }
    end,
    -- Keymaps (F5 continue, F10 step over, F11 step in, F12 step out,
    -- <leader>db breakpoint, <leader>dc continue, <leader>dx terminate, etc.)
    -- will be registered during the central keymaps phase.
  },

-- ─────────────────────────────────────────────
-- ◈ NVIM-DAP-UI
--   Visual Debugging Panels
--   Splits the editor into debug layout:
--   variables, call stack, REPL,
--   breakpoints, watches. Auto-opens on debug
--   start, closes on terminate.
-- ─────────────────────────────────────────────
  {
    "rcarriga/nvim-dap-ui",
    dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
    lazy = true,
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")

      dapui.setup({
        controls = { enabled = true },
        floating = { border = "single" },
        layouts = {
          {
            elements = {
              { id = "scopes",      size = 0.35 },
              { id = "breakpoints", size = 0.15 },
              { id = "stacks",      size = 0.25 },
              { id = "watches",     size = 0.25 },
            },
            position = "left",
            size = 40,
          },
          {
            elements = {
              { id = "repl",    size = 0.5 },
              { id = "console", size = 0.5 },
            },
            position = "bottom",
            size = 10,
          },
        },
      })

      -- Auto-open/close DAP UI when debugging starts/ends
      dap.listeners.before.attach.dapui_config = dapui.open
      dap.listeners.before.launch.dapui_config = dapui.open
      dap.listeners.before.event_terminated.dapui_config = dapui.close
      dap.listeners.before.event_exited.dapui_config = dapui.close

      -- Keymap (e.g. <leader>du toggle UI) registered in keymaps phase.
    end,
  },
}
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. Breakpoint Sign Aesthetics & Adapter Placeholders (`Lines 16-44`)

```lua title="lua/plugins/dap.lua (Lines 16-26)" linenums="16"
    config = function()
      -- ── Breakpoint Signs (NvChad-inspired clean icons) ────
      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError", linehl = "", numhl = "" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn", linehl = "", numhl = "" })
      vim.fn.sign_define("DapBreakpointRejected", { text = "", texthl = "DiagnosticError", linehl = "", numhl = "" })
      vim.fn.sign_define("DapLogPoint", { text = "󰛿", texthl = "DiagnosticInfo", linehl = "", numhl = "" })
      vim.fn.sign_define("DapStopped", { text = "", texthl = "DiagnosticOk", linehl = "DapStoppedLine", numhl = "" })

      -- Highlight for the stopped line
      vim.api.nvim_set_hl(0, "DapStoppedLine", { default = true, link = "Visual" })

```

- Defines gutter signs for `DapBreakpoint` (`●`), `DapBreakpointCondition` (`◆`), `DapBreakpointRejected`, `DapLogPoint` (`󰛿`), and `DapStopped` (linking `DapStoppedLine` to `Visual`).
- Includes ready-to-uncomment adapter stubs on lines 27–43 for **Python** (`debugpy`), **Go** (`delve`), and **Rust/C/C++** (`codelldb`), complementing the active Java DAP setup inside `lua/plugins/languages.lua`.

---

### 2. Dual-Panel Visual Layout & Automated Lifecycle (`Lines 66-96`)

```lua title="lua/plugins/dap.lua (Lines 66-96)" linenums="66"
      dapui.setup({
        controls = { enabled = true },
        floating = { border = "single" },
        layouts = {
          {
            elements = {
              { id = "scopes",      size = 0.35 },
              { id = "breakpoints", size = 0.15 },
              { id = "stacks",      size = 0.25 },
              { id = "watches",     size = 0.25 },
            },
            position = "left",
            size = 40,
          },
          {
            elements = {
              { id = "repl",    size = 0.5 },
              { id = "console", size = 0.5 },
            },
            position = "bottom",
            size = 10,
          },
        },
      })

      -- Auto-open/close DAP UI when debugging starts/ends
      dap.listeners.before.attach.dapui_config = dapui.open
      dap.listeners.before.launch.dapui_config = dapui.open
      dap.listeners.before.event_terminated.dapui_config = dapui.close
      dap.listeners.before.event_exited.dapui_config = dapui.close

```

- **Left Panel (40 cols)**: Houses `scopes` (35%), `breakpoints` (15%), `stacks` (25%), and `watches` (25%).
- **Bottom Panel (10 rows)**: Houses interactive `repl` (50%) and `console` output (50%).
- **Uniform Borders**: Sets `floating = { border = "single" }`.
- **Automatic Orchestration (`Lines 92-95`)**: Hooks `attach` and `launch` events to open DAP-UI automatically, and `event_terminated` / `event_exited` to close it cleanly when debugging finishes.

---

## ⌨️ Complete Keymap Reference (`lua/core/keymaps.lua`)

| Keybinding | Mode | Action | Description |
| :--- | :--- | :--- | :--- |
| `<leader>dc` / `<F5>` | Normal | `dap.continue()` | Start debugging / continue execution |
| `<leader>do` / `<F10>` | Normal | `dap.step_over()` | Step over next line |
| `<leader>di` / `<F11>` | Normal | `dap.step_into()` | Step into function call |
| `<leader>dO` / `<F12>` | Normal | `dap.step_out()` | Step out of current stack frame |
| `<leader>db` | Normal | `dap.toggle_breakpoint()` | Toggle breakpoint on current line |
| `<leader>dB` | Normal | `dap.set_breakpoint(vim.fn.input())` | Set conditional breakpoint |
| `<leader>dx` | Normal | `dap.terminate()` | Terminate active debug session |
| `<leader>du` | Normal | `dapui.toggle()` | Manually toggle DAP UI panels |
| `<leader>de` | Normal | `dapui.eval()` | Evaluate expression under cursor |

---

## 🔗 Architecture & Dependency Graph

```mermaid
flowchart TD
    A["Developer Action (<F5>, <leader>db)"] --> B["nvim-dap Core Client"]
    
    B --> C["Debug Adapter"]
    C --> C1["Java Debug Adapter (JDTLS auto-wired)"]
    C --> C2["Optional: Delve / Debugpy / CodeLLDB"]
    
    B -->|attach / launch| D["DAP-UI Open Listener"]
    D --> D1["Left Sidebar (Scopes, Breakpoints, Stacks, Watches)"]
    D --> D2["Bottom Panel (REPL, Console)"]
    
    B -->|terminated / exited| E["DAP-UI Close Listener"]
```
