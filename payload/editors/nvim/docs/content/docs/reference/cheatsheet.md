---
weight: 620
title: "Masonry Grid Cheatsheet"
description: "Zero-dependency NvChad-style greedy masonry cheatsheet modal (<leader>? / <leader>ch) with native / search."
icon: "grid_view"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

Atomic Neovim v2 includes a built-in, zero-dependency visual keymap cheatsheet (**`lua/core/cheatsheet.lua`**). Triggered with **`<leader>?`**, **`<leader>ch`**, or **`:Cheatsheet`**, it displays all curated shortcuts inside an elegant, multi-column masonry grid modal with dynamic colorscheme contrast and native `/` regex search.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/core/cheatsheet.lua` | Custom NvChad-style visual masonry grid modal |
| **Line Count** | 674 lines | Pure Lua implementation without external UI plugin dependencies |
| **Trigger Key** | `<leader>?` / `<leader>ch` / `:Cheatsheet` | Instant centered floating popup (`zindex = 150`) |
| **Grid Engine** | Balanced Greedy Masonry | Sorts cards descending and assigns each to shortest column |
| **Search Engine** | Neovim Native `/` Search | Searchable `nofile` buffer with protected `n`/`N` error suppression |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `lua/core/cheatsheet.lua`. Use the copy button in the top-right corner to copy the configuration directly.

**Source:** `lua/core/cheatsheet.lua`

```lua {linenos=true}
-- lua/core/cheatsheet.lua
-- NvChad-style Multi-Column Masonry Grid Cheatsheet
-- Features:
--   • 100% Native Neovim Searchable (Press / to search any key or description)
--   • Protected n / N search navigation (No E486 crashes or terminal escapes)
--   • Balanced Greedy Masonry Grid (All columns terminate together, no empty voids)
--   • Pure Curated Categories (Zero insert-mode pairs or auto-generated surround noise)
--   • Theme-Aware Dynamic Elevation & Contrast (Pill headers, elevated card tiles)
--   • Isolated floating window modal with zero disturbance to underlying buffers

local M = {}
local api = vim.api

-- ─────────────────────────────────────────────
-- ◈ 1. THEME-AWARE HIGHLIGHTS
-- ─────────────────────────────────────────────
local function setup_theme_highlights()
    local function get_fg(name, fallback)
        local hl = api.nvim_get_hl(0, { name = name, link = false })
        return hl.fg and string.format("#%06x", hl.fg) or fallback
    end
    local function get_bg(name, fallback)
        local hl = api.nvim_get_hl(0, { name = name, link = false })
        return hl.bg and string.format("#%06x", hl.bg) or fallback
    end

    local float_bg = get_bg("NormalFloat", "#15161f")
    local card_bg = get_bg("CursorLine", get_bg("Pmenu", "#222436"))
    local base_fg = get_fg("Normal", "#c0caf5")
    local key_fg = get_fg("Special", get_fg("DiagnosticWarn", "#00f5d4"))
    local dim_fg = get_fg("Comment", "#565f89")
    local title_fg = get_fg("Function", "#7aa2f7")
    local border_fg = get_fg("FloatBorder", "#3b4261")

    local hls = {
        NvChWindow = { bg = float_bg },
        NvChBorder = { fg = border_fg, bg = float_bg },
        NvChTitle = { fg = title_fg, bg = float_bg, bold = true },
        NvChSubTitle = { fg = dim_fg, bg = float_bg },
        NvChSection = { bg = card_bg },
        NvChDesc = { fg = base_fg, bg = card_bg },
        NvChKey = { fg = key_fg, bg = card_bg, bold = true },
        NvChGutter = { bg = float_bg },
        NvChHeadblue = { fg = float_bg, bg = get_fg("Function", "#7aa2f7"), bold = true },
        NvChHeadgreen = { fg = float_bg, bg = get_fg("String", "#9ece6a"), bold = true },
        NvChHeadpurple = { fg = float_bg, bg = get_fg("@keyword", "#bb9af7"), bold = true },
        NvChHeadcyan = { fg = float_bg, bg = get_fg("Operator", "#7dcfff"), bold = true },
        NvChHeadorange = { fg = float_bg, bg = get_fg("Constant", "#ff9e64"), bold = true },
        NvChHeadyellow = { fg = float_bg, bg = get_fg("DiagnosticWarn", "#e0af68"), bold = true },
        NvChHeadred = { fg = float_bg, bg = get_fg("DiagnosticError", "#f7768e"), bold = true },
        NvChHeadteal = { fg = float_bg, bg = get_fg("Type", "#2ac3de"), bold = true },
    }

    for group, spec in pairs(hls) do
        api.nvim_set_hl(0, group, spec)
    end
end

-- ─────────────────────────────────────────────
-- ◈ 2. CURATED CATEGORY SPECIFICATIONS
-- ─────────────────────────────────────────────
local category_specs = {
    {
        cat = "󰈞 Find & Search",
        color = "blue",
        lhs = { "^<leader>f", "^<leader>s[rf]", "^<leader>/" },
        desc = { "find", "grep", "search", "grug", "recent", "keymap", "help documentation" }
    },
    {
        cat = "󰅩 Code & LSP",
        color = "green",
        lhs = { "^<leader>c", "^<leader>q[fF]$", "^<M%-CR>$", "^<C%-%.>$", "^gd$", "^gD$", "^gi$", "^gr$", "^K$", "^<leader>k$", "^<leader>doc$" },
        desc = { "format", "rename", "hover", "definition", "reference", "declaration", "implementation", "action", "quickfix", "imports", "organize" }
    },
    {
        cat = "󰊢 Git & Version",
        color = "purple",
        lhs = { "^<leader>g" },
        desc = { "git", "diffview", "hunk", "blame", "history" }
    },
    {
        cat = "󰓩 Buffers & Tabs",
        color = "cyan",
        lhs = { "^<leader>b", "^<Tab>$", "^<S%-Tab>$" },
        desc = { "buffer", "next buffer", "previous buffer", "tab" }
    },
    {
        cat = " Windows & Layout",
        color = "orange",
        lhs = { "^<leader>w", "^<C%-[HJKL]>$", "^<C%-Up>", "^<C%-Down>", "^<C%-Left>", "^<C%-Right>", "^<M%-Up>", "^<M%-Down>", "^<M%-Left>", "^<M%-Right>" },
        desc = { "window", "split", "equalize", "focus window", "resize" }
    },
    {
        cat = "󰙨 Debug & Testing",
        color = "red",
        lhs = { "^<leader>d[^a]", "^<leader>T", "^<F[0-9]+>" },
        desc = { "debug", "test", "breakpoint", "step", "terminate", "neotest", "eval" }
    },
    {
        cat = "󰛢 Harpoon Bookmarks",
        color = "teal",
        lhs = { "^<leader>h", "^<leader>[1-5]$" },
        desc = { "harpoon" }
    },
    {
        cat = "󱏒 Tools & UI",
        color = "yellow",
        lhs = { "^<leader>t", "^<leader>a", "^<leader>u", "^<leader>e", "^<leader>E", "^<leader>o", "^%-$" },
        desc = { "trouble", "aerial", "undo", "theme", "explorer", "outline", "context", "oil" }
    },
    {
        cat = "󰁯 Motion & Jump",
        color = "blue",
        lhs = { "^s$", "^S$", "^<M%-[jk]>$", "^H$", "^L$", "^%[w$", "^%]w$", "^%[%{$", "^%]%}$", "^%[%]$", "^%]%[$", "^<C%-U>$", "^<C%-D>$" },
        desc = { "flash", "jump", "move line", "scroll", "occurrence" }
    },
    {
        cat = "󰦛 Sessions & Terminal",
        color = "purple",
        lhs = { "^<M%-t>$", "^<C%-T>$", "^<leader>q" },
        desc = { "terminal", "session" }
    },
    {
        cat = "󰌌 Editing & Clipboard",
        color = "teal",
        lhs = { "^<leader>y$", "^<leader>x$", "^<leader>da$", "^gc", "^<C%-S>$", "^go$", "^gO$", "^jk$", "^<Esc>$", "^J$", "^X$", "^gp$", "^sa$", "^sd$", "^sr$", "^sh$", "^>$", "^<$", "^<lt>$" },
        desc = { "clipboard", "comment", "blank line", "save file", "surrounding", "delete character", "join line", "indent" }
    },
}

-- Strict noise filters: eliminate insert-mode pairs, surround permutations, duplicates
local ignored_pats = {
    "^:[a-z]", "<plug>", "<snr>", "vim%.lsp", "bracket delimiter", "opens filepath",
    "surrounding.*left", "surrounding.*right", "next surrounding", "previous surrounding",
    "pair %(i%)", "snacks%)", "closeopen action", "open action", "close action",
    "textobject", -- Ignore raw mini.ai permutations in cheatsheet
    "<leader>ch$" -- only show <leader>? once
}

local function is_ignored(lhs, desc, mode)
    -- Exclude insert mode and terminal mode mappings completely
    if mode == "i" or mode == "t" then
        return true
    end

    local l_lhs = lhs:lower()
    local l_desc = desc:lower()

    for _, p in ipairs(ignored_pats) do
        if l_lhs:find(p) or l_desc:find(p) then
            return true
        end
    end

    -- Keep only the 4 canonical surround actions (sa, sd, sr, sh); drop all internal permutations
    if l_desc:find("surrounding") and lhs ~= "sa" and lhs ~= "sd" and lhs ~= "sr" and lhs ~= "sh" then
        return true
    end

    return false
end

local function normalize_desc(desc, lhs)
    -- Canonical overrides for common keys
    if lhs == "sa" then return "Add surrounding (brackets, quotes)" end
    if lhs == "sd" then return "Delete surrounding" end
    if lhs == "sr" then return "Replace surrounding" end
    if lhs == "sh" then return "Highlight surrounding" end
    if lhs == "<leader>?" then return "Keymap cheatsheet modal" end
    if lhs == "<C-s>" then return "Save current file" end
    if lhs == "go" then return "Insert two blank lines below" end
    if lhs == "gO" then return "Insert blank line above" end
    if lhs == "<Esc>" then return "Clear search highlight" end
    if lhs == "<Tab>" then return "Next buffer tab" end
    if lhs == "<S-Tab>" then return "Previous buffer tab" end

    local s = desc:gsub("%[([A-Za-z])%]([A-Za-z]+)", "%1%2")
    s = s:gsub("^%[[%a]%s*[%a]*%]%s*", "")
    s = s:gsub("^[A-Za-z]+:%s*", "")
    s = s:gsub("^%l", string.upper)
    return s
end

local function truncate_utf8(str, max_len)
    if vim.fn.strdisplaywidth(str) <= max_len then
        return str
    end
    local chars = vim.fn.strchars(str)
    for i = chars, 1, -1 do
        local sub = vim.fn.strcharpart(str, 0, i) .. "…"
        if vim.fn.strdisplaywidth(sub) <= max_len then
            return sub
        end
    end
    return "…"
end

-- ─────────────────────────────────────────────
-- ◈ 3. EXTRACT & ORGANIZE MAPPINGS
-- ─────────────────────────────────────────────
function M.get_organized_mappings()
    local categories = {}
    for _, spec in ipairs(category_specs) do
        categories[spec.cat] = { color = spec.color, items = {} }
    end

    local seen_lhs = {}
    local modes = { "n", "v", "x" }

    for _, mode in ipairs(modes) do
        local maps = api.nvim_get_keymap(mode)
        for _, m in ipairs(maps) do
            local desc = m.desc
            local lhs = m.lhs

            if desc and desc ~= "" and not desc:find("\n") then
                local clean_lhs = lhs
                if clean_lhs:sub(1, 1) == " " then
                    clean_lhs = "<leader>" .. clean_lhs:sub(2)
                end

                if not is_ignored(clean_lhs, desc, mode) then
                    if not seen_lhs[clean_lhs] then
                        seen_lhs[clean_lhs] = true

                        local assigned = nil
                        local l_desc = desc:lower()

                        -- PASS 1: Exact LHS prefix match (highest structural accuracy)
                        for _, spec in ipairs(category_specs) do
                            for _, pat in ipairs(spec.lhs) do
                                if clean_lhs:find(pat) then
                                    assigned = spec.cat
                                    break
                                end
                            end
                            if assigned then break end
                        end

                        -- PASS 2: Description pattern fallback
                        if not assigned then
                            for _, spec in ipairs(category_specs) do
                                for _, pat in ipairs(spec.desc) do
                                    if l_desc:find(pat) then
                                        assigned = spec.cat
                                        break
                                    end
                                end
                                if assigned then break end
                            end
                        end

                        assigned = assigned or "󰌌 Editing & Clipboard"
                        local norm = normalize_desc(desc, clean_lhs)

                        table.insert(categories[assigned].items, {
                            lhs = clean_lhs,
                            desc = norm,
                        })
                    end
                end
            end
        end
    end

    -- Build cards list
    local result = {}
    for _, spec in ipairs(category_specs) do
        local data = categories[spec.cat]
        if #data.items > 0 then
            table.insert(result, {
                title = spec.cat,
                color = spec.color,
                items = data.items,
            })
        end
    end

    return result
end

-- ─────────────────────────────────────────────
-- ◈ 4. DRAW CHEATSHEET GRID
-- ─────────────────────────────────────────────
function M.draw(buf, win)
    setup_theme_highlights()

    local win_width = api.nvim_win_get_width(win)
    local win_height = api.nvim_win_get_height(win)
    local ns = api.nvim_create_namespace("atomic_cheatsheet")
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)

    -- Responsive multi-column layout
    local gap_width = 3
    local target_w = 44
    local num_cols = math.floor((win_width - 4) / (target_w + gap_width))
    num_cols = math.max(1, math.min(num_cols, 4))
    local card_width = math.floor((win_width - 4 - (num_cols - 1) * gap_width) / num_cols)
    card_width = math.max(34, card_width)

    local categories = M.get_organized_mappings()

    -- Generate rendered card objects
    local cards = {}
    for _, cat_data in ipairs(categories) do
        local card_rows = {}

        -- Top card margin bar
        table.insert(card_rows, {
            { text = string.rep(" ", card_width), hl = "NvChSection" },
        })

        -- Pill header row
        local pill_title = " " .. cat_data.title .. " "
        local title_w = vim.fn.strdisplaywidth(pill_title)
        local pad_l = math.max(0, math.floor((card_width - title_w) / 2))
        local pad_r = math.max(0, card_width - title_w - pad_l)
        local hl_head = "NvChHead" .. cat_data.color

        table.insert(card_rows, {
            { text = string.rep(" ", pad_l), hl = "NvChSection" },
            { text = pill_title,              hl = hl_head },
            { text = string.rep(" ", pad_r), hl = "NvChSection" },
        })

        -- Gap row below header
        table.insert(card_rows, {
            { text = string.rep(" ", card_width), hl = "NvChSection" },
        })

        -- Keymap item rows
        for _, item in ipairs(cat_data.items) do
            local key_str = item.lhs
            local desc_str = item.desc
            local key_w = vim.fn.strdisplaywidth(key_str)
            local max_desc_w = card_width - 4 - key_w - 2

            if vim.fn.strdisplaywidth(desc_str) > max_desc_w then
                desc_str = truncate_utf8(desc_str, max_desc_w)
            end

            local desc_w = vim.fn.strdisplaywidth(desc_str)
            local gap = math.max(2, card_width - 4 - desc_w - key_w)

            table.insert(card_rows, {
                { text = "  ",                 hl = "NvChSection" },
                { text = desc_str,              hl = "NvChDesc" },
                { text = string.rep(" ", gap), hl = "NvChSection" },
                { text = key_str,               hl = "NvChKey" },
                { text = "  ",                 hl = "NvChSection" },
            })
        end

        -- Bottom card margin bar
        table.insert(card_rows, {
            { text = string.rep(" ", card_width), hl = "NvChSection" },
        })

        -- Spacer between cards in column
        table.insert(card_rows, {
            { text = string.rep(" ", card_width), hl = "NvChGutter" },
        })

        table.insert(cards, {
            title = cat_data.title,
            rows = card_rows,
            height = #card_rows,
        })
    end

    -- GREEDY MASONRY BIN PACKING:
    -- Sort cards descending so all columns terminate evenly
    table.sort(cards, function(a, b)
        return a.height > b.height
    end)

    local columns = {}
    local col_heights = {}
    for i = 1, num_cols do
        columns[i] = { rows = {} }
        col_heights[i] = 0
    end

    for _, card in ipairs(cards) do
        local min_col = 1
        for c = 2, num_cols do
            if col_heights[c] < col_heights[min_col] then
                min_col = c
            end
        end

        for _, row in ipairs(card.rows) do
            table.insert(columns[min_col].rows, row)
        end
        col_heights[min_col] = col_heights[min_col] + card.height
    end

    local max_grid_h = 0
    for _, h in ipairs(col_heights) do
        if h > max_grid_h then
            max_grid_h = h
        end
    end

    -- Assemble buffer lines (REAL TEXT FOR INSTANT VIM / SEARCH)
    local buffer_lines = {}
    local highlights = {}

    local function add_line(str, row_hls)
        table.insert(buffer_lines, str)
        local line_idx = #buffer_lines - 1
        for _, h in ipairs(row_hls or {}) do
            table.insert(highlights, {
                line = line_idx,
                start_col = h.start_col,
                end_col = h.end_col,
                hl = h.hl,
            })
        end
    end

    -- Top Header Banner
    add_line(string.rep(" ", win_width), { { start_col = 0, end_col = win_width, hl = "NvChGutter" } })

    local banner_title = "⚡ ATOMIC KEYMAP CHEATSHEET"
    local banner_title_w = vim.fn.strdisplaywidth(banner_title)
    local b_pad_l = math.max(0, math.floor((win_width - banner_title_w) / 2))
    local b_pad_r = math.max(0, win_width - banner_title_w - b_pad_l)
    local title_str = string.rep(" ", b_pad_l) .. banner_title .. string.rep(" ", b_pad_r)
    local title_start = b_pad_l
    local title_end = b_pad_l + #banner_title

    add_line(title_str, {
        { start_col = 0, end_col = win_width, hl = "NvChGutter" },
        { start_col = title_start, end_col = title_end, hl = "NvChTitle" },
    })

    local banner_sub = "[/] Search Keymaps  •  [n / N] Next / Prev  •  [j / k] Scroll  •  [q / Esc] Close"
    local banner_sub_w = vim.fn.strdisplaywidth(banner_sub)
    local s_pad_l = math.max(0, math.floor((win_width - banner_sub_w) / 2))
    local s_pad_r = math.max(0, win_width - banner_sub_w - s_pad_l)
    local sub_str = string.rep(" ", s_pad_l) .. banner_sub .. string.rep(" ", s_pad_r)
    local sub_start = s_pad_l
    local sub_end = s_pad_l + #banner_sub

    add_line(sub_str, {
        { start_col = 0, end_col = win_width, hl = "NvChGutter" },
        { start_col = sub_start, end_col = sub_end, hl = "NvChSubTitle" },
    })

    add_line(string.rep(" ", win_width), { { start_col = 0, end_col = win_width, hl = "NvChGutter" } })

    -- Multi-Column Grid Rows
    for r = 1, max_grid_h do
        local line_str = "  " -- Left window margin
        local row_hls = {}

        for c = 1, num_cols do
            local col_data = columns[c]
            if r <= #col_data.rows then
                local row_chunks = col_data.rows[r]
                for _, chunk in ipairs(row_chunks) do
                    local s_col = #line_str
                    line_str = line_str .. chunk.text
                    local e_col = #line_str
                    table.insert(row_hls, { start_col = s_col, end_col = e_col, hl = chunk.hl })
                end
            else
                local s_col = #line_str
                line_str = line_str .. string.rep(" ", card_width)
                local e_col = #line_str
                table.insert(row_hls, { start_col = s_col, end_col = e_col, hl = "NvChGutter" })
            end

            if c < num_cols then
                local s_col = #line_str
                line_str = line_str .. string.rep(" ", gap_width)
                local e_col = #line_str
                table.insert(row_hls, { start_col = s_col, end_col = e_col, hl = "NvChGutter" })
            end
        end

        add_line(line_str, row_hls)
    end

    -- Write lines into buffer
    vim.bo[buf].modifiable = true
    api.nvim_buf_set_lines(buf, 0, -1, false, buffer_lines)
    vim.bo[buf].modifiable = false

    -- Apply native syntax highlights
    for _, h in ipairs(highlights) do
        api.nvim_buf_add_highlight(buf, ns, h.hl, h.line, h.start_col, h.end_col)
    end
end

-- ─────────────────────────────────────────────
-- ◈ 5. WINDOW LIFECYCLE & MODAL MANAGEMENT
-- ─────────────────────────────────────────────
local active_buf = nil
local active_win = nil

function M.close()
    if active_win and api.nvim_win_is_valid(active_win) then
        pcall(api.nvim_win_close, active_win, true)
    end
    if active_buf and api.nvim_buf_is_valid(active_buf) then
        pcall(api.nvim_buf_delete, active_buf, { force = true })
    end
    active_buf = nil
    active_win = nil
    pcall(api.nvim_del_augroup_by_name, "AtomicCheatsheetAu")
end

function M.open()
    if active_win and api.nvim_win_is_valid(active_win) then
        M.close()
        return
    end

    -- Clean up any lingering corrupted search patterns
    local cur_reg = vim.fn.getreg("/")
    if cur_reg and (cur_reg:find("_â") or cur_reg:find("<t_") or cur_reg:find("\27")) then
        vim.fn.setreg("/", "")
        pcall(vim.cmd, "nohlsearch")
        pcall(vim.cmd, "wshada!")
    end

    local screen_w = vim.o.columns
    local screen_h = vim.o.lines - (vim.o.cmdheight or 1)

    -- Responsive dimensions
    local win_width = math.max(64, math.min(160, math.floor(screen_w * 0.92)))
    local win_height = math.max(22, math.min(48, math.floor(screen_h * 0.88)))

    local row = math.max(1, math.floor((screen_h - win_height) / 2))
    local col = math.max(1, math.floor((screen_w - win_width) / 2))

    local buf = api.nvim_create_buf(false, true)

    local win_opts = {
        relative = "editor",
        width = win_width,
        height = win_height,
        row = row,
        col = col,
        style = "minimal",
        border = "single",
        title = " 󰋖 KEYMAP CHEATSHEET (Press / to search • q to exit) ",
        title_pos = "center",
        zindex = 150,
    }

    local win = api.nvim_open_win(buf, true, win_opts)
    active_buf = buf
    active_win = win

    -- Buffer options
    vim.bo[buf].buflisted = false
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].swapfile = false
    vim.bo[buf].modifiable = false
    vim.bo[buf].filetype = "atomic_cheatsheet"

    -- Window options
    vim.wo[win].number = false
    vim.wo[win].relativenumber = false
    vim.wo[win].wrap = false
    vim.wo[win].cursorline = false
    vim.wo[win].colorcolumn = "0"
    vim.wo[win].foldcolumn = "0"
    vim.wo[win].scrolloff = 3
    vim.wo[win].winhighlight = "Normal:NvChWindow,FloatBorder:NvChBorder,FloatTitle:NvChTitle"

    -- Draw initial canvas
    M.draw(buf, win)

    -- Navigation & search keymaps
    local map_opts = { buffer = buf, silent = true, nowait = true }

    local function close_modal()
        M.close()
    end

    -- Escape handles both search clear and modal exit
    vim.keymap.set("n", "<ESC>", function()
        if vim.v.hlsearch == 1 then
            vim.cmd("nohlsearch")
        else
            M.close()
        end
    end, map_opts)

    -- Protected search navigation (prevents E486 crashes or unhandled jumps)
    local function safe_search_nav(direction)
        local cur_s = vim.fn.getreg("/")
        if not cur_s or cur_s == "" then
            vim.notify("No active search. Press / to search keymaps.", vim.log.levels.INFO, { title = "Cheatsheet" })
            return
        end

        vim.v.errmsg = ""
        local cmd = direction == "next" and "silent! normal! n" or "silent! normal! N"
        pcall(vim.cmd, cmd)
        vim.v.errmsg = ""
    end

    vim.keymap.set("n", "n", function() safe_search_nav("next") end, map_opts)
    vim.keymap.set("n", "N", function() safe_search_nav("prev") end, map_opts)

    vim.keymap.set("n", "q", close_modal, map_opts)
    vim.keymap.set("n", "<C-c>", close_modal, map_opts)
    vim.keymap.set("n", "<leader>?", close_modal, map_opts)
    vim.keymap.set("n", "<leader>ch", close_modal, map_opts)

    -- Autocmds for resize & dynamic colorscheme updates
    local augroup = api.nvim_create_augroup("AtomicCheatsheetAu", { clear = true })

    api.nvim_create_autocmd("VimResized", {
        group = augroup,
        callback = function()
            if active_win and api.nvim_win_is_valid(active_win) and active_buf and api.nvim_buf_is_valid(active_buf) then
                local sw = vim.o.columns
                local sh = vim.o.lines - (vim.o.cmdheight or 1)
                local nw = math.max(64, math.min(160, math.floor(sw * 0.92)))
                local nh = math.max(22, math.min(48, math.floor(sh * 0.88)))
                local nr = math.max(1, math.floor((sh - nh) / 2))
                local nc = math.max(1, math.floor((sw - nw) / 2))
                api.nvim_win_set_config(active_win, {
                    relative = "editor",
                    width = nw,
                    height = nh,
                    row = nr,
                    col = nc,
                })
                M.draw(active_buf, active_win)
            end
        end,
    })

    api.nvim_create_autocmd("ColorScheme", {
        group = augroup,
        callback = function()
            if active_win and api.nvim_win_is_valid(active_win) and active_buf and api.nvim_buf_is_valid(active_buf) then
                M.draw(active_buf, active_win)
            end
        end,
    })

    api.nvim_create_autocmd("WinClosed", {
        group = augroup,
        pattern = tostring(win),
        once = true,
        callback = function()
            active_buf = nil
            active_win = nil
            pcall(api.nvim_del_augroup_by_name, "AtomicCheatsheetAu")
        end,
    })
end

function M.toggle()
    if active_win and api.nvim_win_is_valid(active_win) then
        M.close()
    else
        M.open()
    end
end

-- Global command
api.nvim_create_user_command("Cheatsheet", M.toggle, { desc = "Toggle visual keymap cheatsheet" })

return M
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. Theme-Aware Dynamic Highlighting (`Lines 17-57`)

**Source:** `lua/core/cheatsheet.lua (Lines 17-57)`

```lua {linenos=true, linenostart=17}
local function setup_theme_highlights()
    local function get_fg(name, fallback)
        local hl = api.nvim_get_hl(0, { name = name, link = false })
        return hl.fg and string.format("#%06x", hl.fg) or fallback
    end
    local function get_bg(name, fallback)
        local hl = api.nvim_get_hl(0, { name = name, link = false })
        return hl.bg and string.format("#%06x", hl.bg) or fallback
    end

    local float_bg = get_bg("NormalFloat", "#15161f")
    local card_bg = get_bg("CursorLine", get_bg("Pmenu", "#222436"))
    local base_fg = get_fg("Normal", "#c0caf5")
    local key_fg = get_fg("Special", get_fg("DiagnosticWarn", "#00f5d4"))
    local dim_fg = get_fg("Comment", "#565f89")
    local title_fg = get_fg("Function", "#7aa2f7")
    local border_fg = get_fg("FloatBorder", "#3b4261")

    local hls = {
        NvChWindow = { bg = float_bg },
        NvChBorder = { fg = border_fg, bg = float_bg },
        NvChTitle = { fg = title_fg, bg = float_bg, bold = true },
        NvChSubTitle = { fg = dim_fg, bg = float_bg },
        NvChSection = { bg = card_bg },
        NvChDesc = { fg = base_fg, bg = card_bg },
        NvChKey = { fg = key_fg, bg = card_bg, bold = true },
        NvChGutter = { bg = float_bg },
        NvChHeadblue = { fg = float_bg, bg = get_fg("Function", "#7aa2f7"), bold = true },
        NvChHeadgreen = { fg = float_bg, bg = get_fg("String", "#9ece6a"), bold = true },
        NvChHeadpurple = { fg = float_bg, bg = get_fg("@keyword", "#bb9af7"), bold = true },
        NvChHeadcyan = { fg = float_bg, bg = get_fg("Operator", "#7dcfff"), bold = true },
        NvChHeadorange = { fg = float_bg, bg = get_fg("Constant", "#ff9e64"), bold = true },
        NvChHeadyellow = { fg = float_bg, bg = get_fg("DiagnosticWarn", "#e0af68"), bold = true },
        NvChHeadred = { fg = float_bg, bg = get_fg("DiagnosticError", "#f7768e"), bold = true },
        NvChHeadteal = { fg = float_bg, bg = get_fg("Type", "#2ac3de"), bold = true },
    }

    for group, spec in pairs(hls) do
        api.nvim_set_hl(0, group, spec)
    end
end
```

- When the modal opens, it reads highlight tokens directly from the active colorscheme (`NormalFloat`, `CursorLine`, `Pmenu`, `Normal`, `Special`, `Function`, `DiagnosticError`, `Type`).
- Cards receive an elevated surface tone (`card_bg`) distinct from the modal backdrop (`float_bg`), creating tactile NvChad visual depth.
- Header pills (`NvChHeadblue`, `NvChHeadgreen`, etc.) use vibrant theme accents with inverted `float_bg` foreground text.

---

### 2. Curated Category Routing & Noise Filtering (`Lines 62-161`)

**Source:** `lua/core/cheatsheet.lua (Lines 62-138)`

```lua {linenos=true, linenostart=62}
local category_specs = {
    {
        cat = "󰈞 Find & Search",
        color = "blue",
        lhs = { "^<leader>f", "^<leader>s[rf]", "^<leader>/" },
        desc = { "find", "grep", "search", "grug", "recent", "keymap", "help documentation" }
    },
    {
        cat = "󰅩 Code & LSP",
        color = "green",
        lhs = { "^<leader>c", "^<leader>q[fF]$", "^<M%-CR>$", "^<C%-%.>$", "^gd$", "^gD$", "^gi$", "^gr$", "^K$", "^<leader>k$", "^<leader>doc$" },
        desc = { "format", "rename", "hover", "definition", "reference", "declaration", "implementation", "action", "quickfix", "imports", "organize" }
    },
    {
        cat = "󰊢 Git & Version",
        color = "purple",
        lhs = { "^<leader>g" },
        desc = { "git", "diffview", "hunk", "blame", "history" }
    },
    {
        cat = "󰓩 Buffers & Tabs",
        color = "cyan",
        lhs = { "^<leader>b", "^<Tab>$", "^<S%-Tab>$" },
        desc = { "buffer", "next buffer", "previous buffer", "tab" }
    },
    {
        cat = " Windows & Layout",
        color = "orange",
        lhs = { "^<leader>w", "^<C%-[HJKL]>$", "^<C%-Up>", "^<C%-Down>", "^<C%-Left>", "^<C%-Right>", "^<M%-Up>", "^<M%-Down>", "^<M%-Left>", "^<M%-Right>" },
        desc = { "window", "split", "equalize", "focus window", "resize" }
    },
    {
        cat = "󰙨 Debug & Testing",
        color = "red",
        lhs = { "^<leader>d[^a]", "^<leader>T", "^<F[0-9]+>" },
        desc = { "debug", "test", "breakpoint", "step", "terminate", "neotest", "eval" }
    },
    {
        cat = "󰛢 Harpoon Bookmarks",
        color = "teal",
        lhs = { "^<leader>h", "^<leader>[1-5]$" },
        desc = { "harpoon" }
    },
    {
        cat = "󱏒 Tools & UI",
        color = "yellow",
        lhs = { "^<leader>t", "^<leader>a", "^<leader>u", "^<leader>e", "^<leader>E", "^<leader>o", "^%-$" },
        desc = { "trouble", "aerial", "undo", "theme", "explorer", "outline", "context", "oil" }
    },
    {
        cat = "󰁯 Motion & Jump",
        color = "blue",
        lhs = { "^s$", "^S$", "^<M%-[jk]>$", "^H$", "^L$", "^%[w$", "^%]w$", "^%[%{$", "^%]%}$", "^%[%]$", "^%]%[$", "^<C%-U>$", "^<C%-D>$" },
        desc = { "flash", "jump", "move line", "scroll", "occurrence" }
    },
    {
        cat = "󰦛 Sessions & Terminal",
        color = "purple",
        lhs = { "^<M%-t>$", "^<C%-T>$", "^<leader>q" },
        desc = { "terminal", "session" }
    },
    {
        cat = "󰌌 Editing & Clipboard",
        color = "teal",
        lhs = { "^<leader>y$", "^<leader>x$", "^<leader>da$", "^gc", "^<C%-S>$", "^go$", "^gO$", "^jk$", "^<Esc>$", "^J$", "^X$", "^gp$", "^sa$", "^sd$", "^sr$", "^sh$", "^>$", "^<$", "^<lt>$" },
        desc = { "clipboard", "comment", "blank line", "save file", "surrounding", "delete character", "join line", "indent" }
    },
}

-- Strict noise filters: eliminate insert-mode pairs, surround permutations, duplicates
local ignored_pats = {
    "^:[a-z]", "<plug>", "<snr>", "vim%.lsp", "bracket delimiter", "opens filepath",
    "surrounding.*left", "surrounding.*right", "next surrounding", "previous surrounding",
    "pair %(i%)", "snacks%)", "closeopen action", "open action", "close action",
    "textobject", -- Ignore raw mini.ai permutations in cheatsheet
    "<leader>ch$" -- only show <leader>? once
}
```

#### Accurate Two-Pass Routing:
1. **Pass 1 (`lhs` patterns)**: Matches exact key prefixes first so `<leader>q[fF]` (`<leader>qf`, `<leader>qF`), `<M-CR>`, and `<C-.>` route cleanly into **Code & LSP**, `<leader>q` session commands (`<leader>qs`, `<leader>ql`, `<leader>qd`) route into **Sessions & Terminal**, `<leader>d[^a]` isolates DAP bindings away from `<leader>da` (Delete All), and `<lt>` (`<`) routes into **Editing & Clipboard**.
2. **Pass 2 (`desc` patterns)**: Falls back to description keywords when no `lhs` pattern matched.
3. **Noise Stripping (`is_ignored`, Lines 132-161)**: Excludes Insert (`i`) and Terminal (`t`) mappings, internal `<Plug>` / `<SNR>` entries, raw `mini.ai` textobject permutations, and duplicate `<leader>ch` / non-canonical surround entries so every card stays dense and scannable.

---

### 3. The Greedy Masonry Grid Balancing Algorithm (`Lines 371-403`)

**Source:** `lua/core/cheatsheet.lua (Lines 371-403)`

```lua {linenos=true, linenostart=371}
    -- GREEDY MASONRY BIN PACKING:
    -- Sort cards descending so all columns terminate evenly
    table.sort(cards, function(a, b)
        return a.height > b.height
    end)

    local columns = {}
    local col_heights = {}
    for i = 1, num_cols do
        columns[i] = { rows = {} }
        col_heights[i] = 0
    end

    for _, card in ipairs(cards) do
        local min_col = 1
        for c = 2, num_cols do
            if col_heights[c] < col_heights[min_col] then
                min_col = c
            end
        end

        for _, row in ipairs(card.rows) do
            table.insert(columns[min_col].rows, row)
        end
        col_heights[min_col] = col_heights[min_col] + card.height
    end

    local max_grid_h = 0
    for _, h in ipairs(col_heights) do
        if h > max_grid_h then
            max_grid_h = h
        end
    end
```

#### Why Standard Columns Look Broken:
In naive multi-column layouts, categories are placed sequentially into columns 1, 2, 3, etc., leaving uneven blank voids at the bottom.
- **Greedy Column Assignment**: Cards are sorted descending by row height, and each card is placed into whichever column currently has the smallest accumulated height (`col_heights[c] < col_heights[min_col]`).
- When the window finishes rendering (1 to 4 responsive columns), all columns terminate at nearly balanced vertical heights.

---

### 4. Native `/` Search & Self-Healing Lifecycle (`Lines 521-659`)

**Source:** `lua/core/cheatsheet.lua (Lines 595-615)`

```lua {linenos=true, linenostart=595}
    -- Protected search navigation (prevents E486 crashes or unhandled jumps)
    local function safe_search_nav(direction)
        local cur_s = vim.fn.getreg("/")
        if not cur_s or cur_s == "" then
            vim.notify("No active search. Press / to search keymaps.", vim.log.levels.INFO, { title = "Cheatsheet" })
            return
        end

        vim.v.errmsg = ""
        local cmd = direction == "next" and "silent! normal! n" or "silent! normal! N"
        pcall(vim.cmd, cmd)
        vim.v.errmsg = ""
    end

    vim.keymap.set("n", "n", function() safe_search_nav("next") end, map_opts)
    vim.keymap.set("n", "N", function() safe_search_nav("prev") end, map_opts)

    vim.keymap.set("n", "q", close_modal, map_opts)
    vim.keymap.set("n", "<C-c>", close_modal, map_opts)
    vim.keymap.set("n", "<leader>?", close_modal, map_opts)
    vim.keymap.set("n", "<leader>ch", close_modal, map_opts)
```

- **Corrupted Search Register Guard (Lines 521-527)**: Clears stale escape-sequence patterns from the `/` register before opening so stale terminal bytes never trigger errors.
- **Protected `n` / `N` Navigation (`safe_search_nav`)**: Checks for an active search pattern and wraps `normal! n` / `normal! N` in `pcall` while clearing `vim.v.errmsg`, suppressing `E486: Pattern not found` error noise.
- **`<Esc>` Smart Behavior**: Clears `hlsearch` first if a search highlight is active; presses `<Esc>` again (or `q`, `<C-c>`, `<leader>?`, `<leader>ch`) to close the modal cleanly.
- **Responsive Resize & Theme Watchers (Lines 620-659)**: Automatically redraws the grid on `VimResized` or `ColorScheme` events and cleans up the `AtomicCheatsheetAu` augroup when the window closes.
