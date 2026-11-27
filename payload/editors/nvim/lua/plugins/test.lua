-- lua/plugins/test.lua
-- Neotest: Run/debug tests inline with visual indicators.
-- Currently configured for Java (JUnit). Add adapters as needed.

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
    -- Keymaps (e.g. <leader>tt run nearest, <leader>tf run file,
    -- <leader>td debug test, <leader>ts toggle summary, <leader>to output)
    -- will be registered during the central keymaps phase.
    -- Available actions for keymaps:
    --   require("neotest").run.run()                           -- nearest test
    --   require("neotest").run.run(vim.fn.expand("%"))         -- current file
    --   require("neotest").run.run({ strategy = "dap" })       -- debug test
    --   require("neotest").summary.toggle()                    -- summary panel
    --   require("neotest").output.open({ enter = true })       -- output window
    --   require("neotest").output_panel.toggle()               -- output panel
  },
}
