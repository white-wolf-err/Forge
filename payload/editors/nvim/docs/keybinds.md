# Atomic Neovim v2 — Keybindings Reference Manual

> **Leader Key**: `<Space>`
> **Global Cheatsheet**: Press `<leader>?` anywhere in Neovim for the full-screen NvChad card view.
> **Fuzzy Keymap Search**: Press `<leader>fk` to fuzzy-search any shortcut.

---

## 1. Core Vim Ergonomics (Pure Neovim)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `jk` | Insert (`i`) | Exit Insert Mode | Instantly returns to Normal mode without reaching for the physical `Esc` key. |
| `<A-j>` | Normal / Visual | Move line / selection down | Slides line or highlighted code down and auto-indents to fit scope. |
| `<A-k>` | Normal / Visual | Move line / selection up | Slides line or highlighted code up and auto-indents to fit scope. |
| `J` / `K` | Visual (`v`) | Drag Selection Down / Up | Slides highlighted lines down/up and auto-indents to fit scope. |
| `<C-d>` | Normal (`n`) | Scroll Down Half-Page | Scrolls down half-page with centered viewport (`<C-d>zz`). |
| `<C-u>` | Normal (`n`) | Scroll Up Half-Page | Scrolls up half-page with centered viewport (`<C-u>zz`). |
| `<C-s>` | Normal / Insert | Save File | Writes buffer to disk (`:w`). Also automatically runs code formatting. |
| `<leader>W` | Normal (`n`) | Sudo Write File | Writes/saves current file with root / sudo permissions (`:w suda://%`). |
| `<A-CR>` | Normal / Insert | Smart Semicolon & Newline | Automatically appends `;` in C/Java/JS/Rust (if missing) and starts a new line. Safe in Go/Python. |
| `<A-;>` | Normal / Insert | Smart Semicolon at Line End | Appends `;` to the end of the current line without moving your cursor. |
| `<` | Visual (`v`) | Shift Indent Left | Shifts code left and **keeps the visual selection active** (`<gv`). |
| `>` | Visual (`v`) | Shift Indent Right | Shifts code right and **keeps the visual selection active** (`>gv`). |
| `H` | Normal / Visual | Jump to Line Start | Jumps cursor to first non-blank character of the current line (replaces `^`). |
| `L` | Normal / Visual | Jump to Line End | Jumps cursor to the end of the current line (replaces `$`). |
| `<Esc>` | Normal (`n`) | Clear Search Highlight | Clears yellow search highlight boxes from the screen (`:nohlsearch`). |
| `J` | Normal (`n`) | Join Line in Place | Joins line below into current line while keeping cursor in its exact position. |
| `<leader>y` | Normal (`n`) | Yank All | Copies the entire file buffer to your system clipboard (`:%y+`). |
| `<leader>x` | Normal (`n`) | Cut All | Cuts the entire file buffer into your system clipboard (`:%delete +`). |
| `<leader>da` | Normal (`n`) | Delete All | Empties the buffer into black-hole register without overwriting clipboard. |
| `<leader>Q` | Normal (`n`) | Force Quit All | Instantly closes all windows and buffers without save prompts (`:qa!`). |
| `g<C-a>` / `g<C-x>` | Visual (`v`) | Sequential Numbering | Increments / decrements numbers sequentially across selected columns. |
| `gp` | Normal (`n`) | Select Pasted Text | Visually highlights whatever text or block was just pasted. |

---

## 2. Window & Split Management

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `<C-h>` | Normal (`n`) | Focus Left Window | Moves cursor to the split window on the left. |
| `<C-j>` | Normal (`n`) | Focus Lower Window | Moves cursor to the split window below. |
| `<C-k>` | Normal (`n`) | Focus Upper Window | Moves cursor to the split window above. |
| `<C-l>` | Normal (`n`) | Focus Right Window | Moves cursor to the split window on the right. |
| `<leader>wv` | Normal (`n`) | Split Vertically | Creates a side-by-side vertical split (`:vsplit`). |
| `<leader>ws` | Normal (`n`) | Split Horizontally | Creates a top-and-bottom horizontal split (`:split`). |
| `<leader>w=` | Normal (`n`) | Equalize Splits | Re-balances all open split windows to equal width and height (`<C-w>=`). |
| `<leader>wx` | Normal (`n`) | Close Split | Closes active split window without unloading the buffer (`:close`). |
| `<C-Up>` / `<A-Up>` | Normal / Term | Increase Height | Resizes window/terminal height up by +2 lines. Works directly inside terminal! |
| `<C-Down>` / `<A-Down>` | Normal / Term | Decrease Height | Resizes window/terminal height down by -2 lines. Works directly inside terminal! |
| `<C-Left>` / `<A-Left>` | Normal / Term | Decrease Width | Resizes window/terminal width left by -2 columns. |
| `<C-Right>` / `<A-Right>` | Normal / Term | Increase Width | Resizes window/terminal width right by +2 columns. |
| `<leader>w+` / `<leader>w-` | Normal (`n`) | Height Step (±5) | Fast vertical jump resizing (+5 / -5 lines). |
| `<leader>w>` / `<leader>w<` | Normal (`n`) | Width Step (±5) | Fast horizontal jump resizing (+5 / -5 columns). |

---

## 3. Buffer & Tab Bar Management (`bufferline.nvim` + `snacks.bufdelete`)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `<Tab>` | Normal (`n`) | Next Buffer Tab | Cycles forward to the next open buffer tab. |
| `<S-Tab>` | Normal (`n`) | Previous Buffer Tab | Cycles backward to the previous open buffer tab. |
| `<leader>bn` | Normal (`n`) | Buffer: Next | Mnemonic shortcut to jump to next buffer tab. |
| `<leader>bp` | Normal (`n`) | Buffer: Previous | Mnemonic shortcut to jump to previous buffer tab. |
| `<leader>bx` / `<leader>bd` | Normal (`n`) | Save & Close Buffer | Saves file if modified, then closes buffer **without collapsing split layout**. |
| `<leader>bo` | Normal (`n`) | Close Other Buffers | Saves all modified buffers, then closes all tabs except the active one. |
| `<leader>br` | Normal (`n`) | Close Buffers to Right | Saves modified buffers, then closes all tabs to the right. |
| `<leader>bl` | Normal (`n`) | Close Buffers to Left | Saves modified buffers, then closes all tabs to the left. |
| `<leader>bP` | Normal (`n`) | Toggle Tab Pin | Pins/unpins active tab to keep it anchored on the far left. |

---

## 4. File Exploration (`neo-tree.nvim` + `oil.nvim`)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `<leader>e` / `<leader>ee` | Normal (`n`) | Toggle Explorer | Instantly opens/closes the Neo-tree sidebar (zero timeout delay). |
| `<leader>E` | Normal (`n`) | Reveal File | Opens Neo-tree and highlights the exact file you are currently editing. |
| `<leader>eg` | Normal (`n`) | Floating Git Status | Opens Neo-tree git status in a floating window. |
| `-` | Normal (`n`) | Open Parent Dir (Oil) | Replaces current buffer with its parent directory listing in Oil. |
| `<leader>o` | Normal (`n`) | Floating Oil Editor | Opens Oil directory editor in a centered floating window. |

---

## 5. Search & Fuzzy Finding (`snacks.picker` + `grug-far.nvim`)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `/` + `<Up>` | Command (`/`) | Recall Previous Search | In `/` search, press `<Up>` to paste your previous search query into the prompt. |
| `<leader>/` | Normal (`n`) | Pre-filled Search | Opens in-buffer `/` search pre-populated with your last search string. |
| `<leader>ff` | Normal (`n`) | Find Files | Fuzzy-searches all project files by name via `Snacks.picker`. |
| `<leader>fr` | Normal (`n`) | Find Recent Files | Fuzzy-searches recently opened files. |
| `<leader>fb` | Normal (`n`) | Find Buffers | Fuzzy-searches open buffer tabs. |
| `<leader>fg` | Normal (`n`) | Find Grep (Project) | Live-greps project text in real time as you type (ripgrep). |
| `<leader>fw` | Normal (`n`) | Find Word Under Cursor | Searches project for the exact identifier under your cursor. |
| `<leader>fh` | Normal (`n`) | Find Help Tags | Fuzzy-searches official Neovim documentation. |
| `<leader>fk` | Normal (`n`) | Find Keymaps | Fuzzy-searches all registered shortcuts and descriptions. |
| `<leader>sr` | Normal (`n`) | Search & Replace | Opens Grug-Far for project-wide multi-file search and replace. |

---

## 6. Code & Language Server (LSP) Essentials

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `gd` | Normal (`n`) | Go to Definition | Jumps cursor to where the symbol under cursor is declared. |
| `gr` | Normal (`n`) | Go to References | Lists all usages of the symbol across the project in Snacks picker. |
| `gi` | Normal (`n`) | Go to Implementation | Jumps directly to interface implementations (e.g. `Service` ➜ `ServiceImpl`). |
| `K` | Normal (`n`) | Hover Documentation | Opens doc popup with type signatures and docstrings. |
| `<leader>k` | Normal (`n`) | Hover Documentation | Alternate mnemonic shortcut for hover docs. |
| `<leader>doc`| Normal (`n`) | Hover Documentation | Named shortcut for hover docs. |
| `<C-k>` | Insert (`i`) | Signature Help | Shows parameter signature hints while typing function arguments. |
| `<leader>ca` | Normal / Visual | Code Action / Quickfix | Opens automated fixes, missing imports, try/catch surround. |
| `<leader>cr` | Normal (`n`) | Symbol Rename | Opens a clean floating input box to rename symbol across project (`dressing.nvim`). |
| `<leader>cf` | Normal / Visual | Format Code | Formats buffer or selection using `conform.nvim`. *(Also auto-runs on `:w`).* |
| `<leader>cs` | Normal (`n`) | Symbol Outline (Aerial) | Opens structural code outline sidebar (classes, methods, fields). |

---

## 7. Refactoring & Code Modifications

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `<leader>co` | Normal (`n`) | Organize Imports | Removes unused imports, sorts imports, and adds missing imports across all languages. |
| `<leader>cu` | Normal (`n`) | Reload Project / LSP | Forces Maven/Gradle re-sync in Java or restarts the active language server. |
| `<leader>cv` | Visual (`v`) | Extract Variable | Extracts highlighted expression into a typed local variable (LSP / Java). |
| `<leader>cm` | Visual (`v`) | Extract Method | Extracts highlighted code block into a new function/method (LSP / Java). |

---

## 8. Navigation Helpers (`flash.nvim` + `harpoon2`)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `s` | Normal/Visual/Op | Flash 2-Char Jump | Type `s` + 2 characters ➜ press match label ➜ cursor teleports there. |
| `S` | Normal/Visual/Op | Flash Treesitter Jump | Visually highlights and selects code blocks (if-statement, method, class). |
| `r` | Operator (`o`) | Flash Remote | Run any operator (yank, delete, change) across screen without moving cursor. |
| `<C-n>` | Normal (`n`) | Multi-Cursor Word | Selects word under cursor and subsequent matches (`vim-visual-multi`). |
| `<leader>ha` | Normal (`n`) | Harpoon: Add File | Adds the current file to your persistent 4-slot bookmark list. |
| `<leader>ht` | Normal (`n`) | Harpoon: Toggle Menu | Opens the Harpoon visual list popup. |
| `<leader>1` | Normal (`n`) | Harpoon Slot 1 | Jumps directly to bookmarked file 1. |
| `<leader>2` | Normal (`n`) | Harpoon Slot 2 | Jumps directly to bookmarked file 2. |
| `<leader>3` | Normal (`n`) | Harpoon Slot 3 | Jumps directly to bookmarked file 3. |
| `<leader>4` | Normal (`n`) | Harpoon Slot 4 | Jumps directly to bookmarked file 4. |
| `<leader>hn` | Normal (`n`) | Harpoon: Next File | Cycles to the next bookmarked file. |
| `<leader>hp` | Normal (`n`) | Harpoon: Prev File | Cycles to the previous bookmarked file. |

---

## 9. Git Workflow (`gitsigns.nvim` + `diffview.nvim`)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `<leader>gn` | Normal (`n`) | Next Changed Hunk | Jumps directly to the next modified code block. |
| `<leader>gp` | Normal (`n`) | Previous Changed Hunk| Jumps directly to the previous modified code block. |
| `<leader>gh` | Normal (`n`) | Preview Hunk Diff | Opens a floating popup showing what was edited in this block. |
| `<leader>gs` | Normal / Visual | Stage Hunk | Stages the current block or highlighted lines into git index. |
| `<leader>gr` | Normal / Visual | Reset Hunk | Discards changes in this block, reverting code to git HEAD. |
| `<leader>gb` | Normal (`n`) | Toggle Inline Blame | Toggles virtual text at line end showing author, date, and commit. |
| `<leader>gB` | Normal (`n`) | Full Blame Modal | Opens floating window with full commit hash, author, and commit message. |
| `<leader>gd` | Normal (`n`) | Toggle Diffview | Opens/closes side-by-side interactive git diff view for all project files. |
| `<leader>gf` | Normal (`n`) | File Commit History | Opens past commit revisions for the current active file. |

---

## 10. Diagnostics & Symbols (`trouble.nvim` + `aerial.nvim`)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `<leader>tt` | Normal (`n`) | Trouble: Workspace | Opens bottom panel aggregating all errors/warnings across whole project. |
| `<leader>td` | Normal (`n`) | Trouble: Document | Filters Trouble panel to show errors in current file only. |
| `<leader>tq` | Normal (`n`) | Trouble: Quickfix | Opens Trouble quickfix list panel. |
| `<leader>tn` | Normal (`n`) | Next Diagnostic Error | Jumps cursor directly to next compiler error/warning. |
| `<leader>tp` | Normal (`n`) | Prev Diagnostic Error | Jumps cursor directly to previous compiler error/warning. |
| `<leader>at` | Normal (`n`) | Toggle Aerial Outline | Opens structural tree sidebar on the right (classes, methods, fields). |

---

## 11. Utilities & UI

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `<leader>?` | Normal (`n`) | Toggle Cheatsheet | Opens NvChad-style visual card grid cheatsheet. *(Press `q` or `<leader>?` to exit).* |
| `<leader>tc` | Normal (`n`) | Theme Chooser | Opens interactive colorscheme menu with live preview & persistence. |
| `<C-t>` | Normal / Term | Bottom Terminal Split | Toggles a persistent bottom terminal split at standard 40% height. |
| `<A-t>` | Normal / Term | Floating Terminal | Toggles a spacious centered floating terminal popup (80% × 75%). |
| `<leader>ut` | Normal (`n`) | Toggle Undo Tree | Opens visual undo tree diagram on the left to recover any past edit branch. |
| `<leader>qs` | Normal (`n`) | Restore Session | Reopens all tabs, splits, and buffers from your last session in this project. |
| `<leader>ql` | Normal (`n`) | Restore Last Session | Restores your previous session regardless of directory. |
| `<leader>qd` | Normal (`n`) | Discard Session | Disables session saving when quitting Neovim. |

---

## 12. Debugging (`nvim-dap`) & Testing (`neotest`)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `<leader>db` | Normal (`n`) | Toggle Breakpoint | Toggles a breakpoint on the current line (red circle sign). |
| `<leader>dB` | Normal (`n`) | Conditional Breakpoint| Prompts for an expression to trigger breakpoint (e.g. `i == 10`). |
| `<leader>dc` / `<F5>` | Normal (`n`) | Debug: Continue / Start| Starts debugging session or continues execution to next breakpoint. |
| `<leader>di` / `<F11>`| Normal (`n`) | Debug: Step Into | Steps inside the highlighted function call. |
| `<leader>do` / `<F10>`| Normal (`n`) | Debug: Step Over | Executes current line and pauses on the next line. |
| `<leader>dO` / `<F12>`| Normal (`n`) | Debug: Step Out | Runs to the end of the current function and pauses in caller. |
| `<leader>dx` | Normal (`n`) | Debug: Terminate | Stops and closes active debugging session. |
| `<leader>du` | Normal (`n`) | Toggle Debugger UI | Opens/closes DAP UI panels (scopes, variables, stacks, watches). |
| `<leader>de` | Normal (`n`) | Eval Expression | Evaluates expression under cursor in a floating inspect window. |
| `<leader>Tr` | Normal (`n`) | Test: Run Nearest | Runs the nearest unit test under cursor (JUnit or Go test). |
| `<leader>Tf` | Normal (`n`) | Test: Run File | Runs all test suites in the current active file. |
| `<leader>Ts` | Normal (`n`) | Test: Toggle Summary | Opens interactive test results sidebar with pass/fail badges. |
| `<leader>To` | Normal (`n`) | Test: View Output | Opens detailed test execution log and failure trace window. |

---

## 13. Enhanced Text Objects (`mini.ai`) & Surrounds (`mini.surround`)

Powered by `mini.ai` with Treesitter integration, these text objects work seamlessly with any Operator (`v` visual, `d` delete, `c` change, `y` yank).

### Text Object Identifiers (Used after `i` [inside] or `a` [around])

| Target | Inside (`i`) | Around (`a`) | Description / Workflow Example |
|:---|:---:|:---:|:---|
| **Function** | `if` (`vif`, `dif`, `cif`) | `af` (`vaf`, `daf`, `yaf`) | `dif` deletes function body; `daf` deletes entire function definition. |
| **Argument / Param** | `ia` (`via`, `cia`) | `aa` (`vaa`, `daa`) | `cia` renames argument; `daa` deletes argument and its trailing comma. |
| **Class / Struct** | `ic` (`vic`, `dic`) | `ac` (`vac`, `dac`) | `vic` selects class contents; `vac` selects entire class definition. |
| **Block / Loop / Cond** | `io` (`vio`, `dio`) | `ao` (`vao`, `dao`) | `dio` clears inside of `if`, `for`, or `while` loop; `dao` deletes whole block. |
| **Bracket** | `ib` (`vib`, `cib`) | `ab` (`vab`, `dab`) | Matches any balanced `()`, `[]`, `{}` without needing specific key. |
| **Quote** | `iq` (`viq`, `ciq`) | `aq` (`vaq`, `daq`) | Matches any balanced `"`, `'`, or ` quote string. |
| **HTML / XML Tag** | `it` (`vit`, `cit`) | `at` (`vat`, `dat`) | `cit` changes contents between tags; `dat` deletes element and tags. |
| **Digits / Numbers** | `id` (`vid`, `cid`) | `ad` (`vad`, `dad`) | Selects or modifies contiguous sequence of digits. |
| **Subword Chunk** | `ie` (`vie`, `cie`) | `ae` (`vae`, `dae`) | Operates on camelCase, PascalCase, or snake_case word parts. |
| **Function Call** | `iu` (`viu`, `ciu`) | `au` (`vau`, `dau`) | Matches function call name and parameter list. |

### Next / Previous Directional Text Objects

| Keybinding | Action | Description / Workflow |
|:---|:---:|:---|
| `in` / `an` | Next Text Object | Jumps forward to target the *next* textobject on or after cursor (e.g. `cina` changes next argument). |
| `il` / `al` | Last Text Object | Targets the *previous* textobject before the cursor (e.g. `dlaf` deletes previous function). |

### Surround Operations (`mini.surround`)

| Keybinding | Mode | Action | Description / Workflow |
|:---|:---:|:---|:---|
| `sa<motion><char>` | Normal (`n`) | Add Surrounding | Surrounds text covering `<motion>` with `<char>` (e.g. `saiw"` wraps word in quotes). |
| `sd<char>` | Normal (`n`) | Delete Surrounding | Deletes surrounding `<char>` (e.g. `sd"` deletes surrounding quotes). |
| `sr<old><new>` | Normal (`n`) | Replace Surrounding | Replaces `<old>` surrounding with `<new>` (e.g. `sr"'` replaces double quotes with single). |
| `sh<char>` | Normal (`n`) | Highlight Surrounding | Visually highlights surrounding delimiter pair. |
