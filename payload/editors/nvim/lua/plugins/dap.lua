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
