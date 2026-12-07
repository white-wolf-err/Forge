local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup

-- 1. Highlight on yank (vibrant, punchy high-contrast flash)
vim.api.nvim_set_hl(0, "YankHighlight", { bg = "#fab387", fg = "#1a1b26", bold = true, default = true })
autocmd("TextYankPost", {
  group = augroup("HighlightYank", { clear = true }),
  desc = "Briefly highlight yanked text",
  callback = function()
    (vim.hl or vim.highlight).on_yank({ higroup = "YankHighlight", timeout = 250 })
  end,
})

-- 2. Restore cursor position on file open
autocmd("BufReadPost", {
  group = augroup("RestoreCursor", { clear = true }),
  desc = "Return to last edit position when reopening files",
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 0 and mark[1] <= line_count then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- 3. Don't auto-continue comments on newlines
autocmd("BufEnter", {
  group = augroup("NoCommentContinuation", { clear = true }),
  desc = "Disable automatic comment continuation on o/O/Enter",
  callback = function()
    vim.opt_local.formatoptions:remove({ "c", "r", "o" })
  end,
})

-- 4. Close utility windows with 'q'
autocmd("FileType", {
  group = augroup("CloseWithQ", { clear = true }),
  desc = "Make q close utility windows",
  pattern = {
    "help",
    "man",
    "qf",
    "lspinfo",
    "checkhealth",
    "notify",
    "startuptime",
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<CR>", {
      buffer = event.buf,
      silent = true,
      desc = "Quit buffer",
    })
  end,
})

-- 5. Auto-resize splits when terminal is resized
autocmd("VimResized", {
  group = augroup("ResizeSplits", { clear = true }),
  desc = "Keep splits balanced on terminal resize",
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd("tabdo wincmd =")
    vim.cmd("tabnext " .. current_tab)
  end,
})

-- 6. Standard 4-space indentation for C / C++
autocmd("FileType", {
  group = augroup("CIndentation", { clear = true }),
  desc = "Standard 4-space indentation for C and C++",
  pattern = { "c", "cpp", "h", "hpp" },
  callback = function()
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
    vim.opt_local.softtabstop = 4
    vim.opt_local.expandtab = true
  end,
})

-- 7. Clean terminal windows (disable winbar heading, line numbers, and signcolumn)
autocmd({ "TermOpen", "BufEnter" }, {
  group = augroup("TerminalClean", { clear = true }),
  desc = "Disable winbar heading and line numbers in terminal windows",
  callback = function(args)
    if vim.bo[args.buf].buftype == "terminal" or vim.bo[args.buf].filetype == "snacks_terminal" then
      vim.opt_local.winbar = ""
      vim.opt_local.number = false
      vim.opt_local.relativenumber = false
      vim.opt_local.signcolumn = "no"
    end
  end,
})
