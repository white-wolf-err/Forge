---
weight: 110
title: "Startup & Bootstrap (init.lua)"
description: "Bytecode caching, leader initialization, core module ordering, lazy.nvim bootstrap, and 25 pruned legacy Vim built-ins."
icon: "rocket_launch"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

`init.lua` is the very first file Neovim evaluates when the editor launches. It initializes bytecode caching, establishes global leader keys, loads core editor behavior, bootstraps the package manager (`lazy.nvim`), and strips away obsolete legacy Vim plugins.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `init.lua` | Root configuration entry point |
| **Line Count** | 70 lines | Focused, minimalist bootstrap script |
| **Execution Order** | **1st** (Immediate) | Evaluated before any plugin or user script |
| **Dependencies** | Git, LibUV (`vim.uv`) | Required for cloning `lazy.nvim` if missing |
| **Output State** | Fully initialized Neovim | Core loaded, lazy.nvim ready, plugins deferred |

---

## 💻 Complete Source Code

Below is the complete, unabridged source code for `init.lua`. Use the copy button in the top-right corner of the code block to copy the configuration directly.

**Source:** `init.lua`

```lua {linenos=true}
-- 1. Bytecode caching (faster startup)
vim.loader.enable()

-- 2. Leader key (MUST be before any plugin loads)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- 3. Nerd Font flag (icons across all plugins)
vim.g.have_nerd_font = true

-- 4. Load core settings
require("core.treesitter_compat").setup()
require("core.options")
require("core.autocmds")
require("core.cheatsheet")
require("core.keymaps")

-- 5. Bootstrap lazy.nvim (auto-install if missing)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- 6. Load plugins
require("lazy").setup("plugins", {
  defaults = { lazy = true },
  install = { colorscheme = { "tokyonight" } },
  ui = { border = "single" },
  checker = { enabled = false },
  change_detection = { notify = false },
  performance = {
    rtp = {
      disabled_plugins = {
        "2html_plugin",
        "tohtml",
        "getscript",
        "getscriptPlugin",
        "gzip",
        "logipat",
        "netrw",
        "netrwPlugin",
        "netrwSettings",
        "netrwFileHandlers",
        "matchit",
        "tar",
        "tarPlugin",
        "rrhelper",
        "spellfile_plugin",
        "vimball",
        "vimballPlugin",
        "zip",
        "zipPlugin",
        "tutor",
        "rplugin",
        "synmenu",
        "optwin",
        "compiler",
        "bugreport",
      },
    },
  },
})
```

---

## 🔍 Detailed Code Breakdown & Analysis

### 1. Bytecode Caching (`vim.loader.enable()`)

**Source:** `init.lua (Lines 1-2)`

```lua {linenos=true}
-- 1. Bytecode caching (faster startup)
vim.loader.enable()
```

#### What it does:
Neovim 0.9+ includes a built-in Lua bytecode compilation loader called `vim.loader`. When invoked, it intercepts all subsequent Lua `require()` calls and caches their compiled bytecode in `stdpath("cache") .. "/luac"`.

#### Why it matters:
- Without bytecode caching, Neovim must read every `.lua` file off disk, parse the raw text syntax tree, and compile it via LuaJIT on every startup.
- With `vim.loader.enable()`, parsing is performed only once per file revision. Subsequent startups load pre-compiled binary bytecode directly into memory.
- **Performance Impact**: Reduces cold startup time significantly (saving roughly 15ms–25ms depending on storage speed).

---

### 2. Leader Keys Initialization

**Source:** `init.lua (Lines 4-6)`

```lua {linenos=true, linenostart=4}
-- 2. Leader key (MUST be before any plugin loads)
vim.g.mapleader = " "
vim.g.maplocalleader = " "
```

#### What it does:
Sets both the global `<leader>` key and `<localleader>` key to the `<Space>` bar character.

#### Why order of execution is critical:
{{% alert context="warning" %}}
**Critical Timing Constraint:** In Vim and Neovim, keymaps that use `<leader>` record the current value of `mapleader` at the exact instant `vim.keymap.set()` is executed. If a plugin defines a mapping before `vim.g.mapleader` is set, that mapping will permanently bind to Vim's default leader key (the backslash `\`) instead of `<Space>`.
{{% /alert %}}

Defining `mapleader` on lines 4–6 guarantees that every subsequent core module and lazy-loaded plugin inherits `<Space>` without exception.

---

### 3. Nerd Font Environment Flag

**Source:** `init.lua (Lines 8-9)`

```lua {linenos=true, linenostart=8}
-- 3. Nerd Font flag (icons across all plugins)
vim.g.have_nerd_font = true
```

#### What it does:
Sets a global boolean variable that communicates to UI plugins (such as `nvim-web-devicons`, `which-key.nvim`, `lualine`, and `snacks.nvim`) that a patched **Nerd Font** is active in the host terminal.

#### Why it matters:
When plugins detect `vim.g.have_nerd_font = true`, they render rich glyphs (filetype icons, Git branch symbols, warning icons, and folder symbols) instead of falling back to ASCII approximations.

---

### 4. Sequential Core Module Loading

**Source:** `init.lua (Lines 11-16)`

```lua {linenos=true, linenostart=11}
-- 4. Load core settings
require("core.treesitter_compat").setup()
require("core.options")
require("core.autocmds")
require("core.cheatsheet")
require("core.keymaps")
```

The core configuration is split into distinct, single-responsibility modules under `lua/core/`. The loading order is deliberate:

```mermaid
flowchart LR
    A["treesitter_compat"] --> B["options"]
    B --> C["autocmds"]
    C --> D["cheatsheet"]
    D --> E["keymaps"]
```

1. **`core.treesitter_compat`**: Loaded first to patch Neovim 0.12+ tree-sitter query directives, predicates, and `"except*"` node queries before any buffers or queries are compiled.
2. **`core.options`**: Establishes editor geometry, typography, 4-space indentation standard, and system clipboard (including `core.remote_clipboard`).
3. **`core.autocmds`**: Sets up lifecycle event listeners (high-contrast yank flash, cursor position restoration, split auto-balancing, and terminal chrome cleanup).
4. **`core.cheatsheet`**: Initializes the custom NvChad-style masonry grid cheatsheet modal and registers the `:Cheatsheet` command.
5. **`core.keymaps`**: Registers all distribution-wide ergonomic shortcuts, binding them to core functions and deferred plugin commands.

---

### 5. Automated Package Manager Bootstrap

**Source:** `init.lua (Lines 18-30)`

```lua {linenos=true, linenostart=18}
-- 5. Bootstrap lazy.nvim (auto-install if missing)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)
```

#### What it does:
1. Calculates the local storage path for `lazy.nvim` using `vim.fn.stdpath("data")` (which resolves to `~/.local/share/nvim/lazy/lazy.nvim` on Linux).
2. Uses Neovim's built-in LibUV filesystem API (`vim.uv.fs_stat`) to check whether the directory already exists.
3. If absent (e.g., on a clean install or container deployment), it executes a synchronous Git clone.
4. **`--filter=blob:none`**: Performs a blobless Git clone, downloading tree metadata while omitting historical file blobs until needed.
5. **`--branch=stable`**: Clones only tagged, stable releases of `lazy.nvim` to protect the environment from breaking upstream commits.
6. **`vim.opt.rtp:prepend(lazypath)`**: Inserts the cloned path at the front of Neovim's runtime path (`rtp`), ensuring `require("lazy")` resolves immediately.

---

### 6. `lazy.nvim` Engine Configuration

**Source:** `init.lua (Lines 32-38)`

```lua {linenos=true, linenostart=32}
-- 6. Load plugins
require("lazy").setup("plugins", {
  defaults = { lazy = true },
  install = { colorscheme = { "tokyonight" } },
  ui = { border = "single" },
  checker = { enabled = false },
  change_detection = { notify = false },
```

#### Deep Dive into the Configuration Options:

| Setting | Value | Architectural Purpose |
| :--- | :--- | :--- |
| `defaults.lazy` | `true` | **Zero eager loading by default**. Every plugin in `lua/plugins/` only loads when its explicit event (`BufReadPre`, `VeryLazy`), command, filetype, or keybind is triggered (unless `lazy = false` is specified). |
| `install.colorscheme` | `{"tokyonight"}` | Theme used by lazy.nvim's installer UI if no other colorscheme has finished loading yet. |
| `ui.border` | `"single"` | Enforces clean, crisp, 1-pixel borders across the `:Lazy` dashboard, matching the distribution-wide single-border aesthetic. |
| `checker.enabled` | `false` | Disables automated background Git update polling so startup and editing remain completely predictable offline or on metered networks. |
| `change_detection.notify` | `false` | When you edit Lua config files on disk, lazy.nvim detects changes silently without popping up intrusive toast notifications. |

---

### 7. Performance Optimization: Disabled Built-in Plugins

Neovim inherits dozens of legacy Vimscript runtime plugins from traditional Vim. Many of these plugins attach autocommands to every buffer open, slowing down startup and buffer navigation.

Lines 41–67 disable **25 redundant built-ins**:

**Source:** `init.lua (Lines 41-67)`

```lua {linenos=true, linenostart=41}
      disabled_plugins = {
        "2html_plugin",
        "tohtml",
        "getscript",
        "getscriptPlugin",
        "gzip",
        "logipat",
        "netrw",
        "netrwPlugin",
        "netrwSettings",
        "netrwFileHandlers",
        "matchit",
        "tar",
        "tarPlugin",
        "rrhelper",
        "spellfile_plugin",
        "vimball",
        "vimballPlugin",
        "zip",
        "zipPlugin",
        "tutor",
        "rplugin",
        "synmenu",
        "optwin",
        "compiler",
        "bugreport",
      },
```

#### Why disabling `netrw` is crucial:
When `netrw` is active, opening a directory like `nvim .` triggers Netrw's legacy Vimscript hooks. Disabling `netrw`, `netrwPlugin`, `netrwSettings`, and `netrwFileHandlers` allows **Oil.nvim** and **Neo-tree** to take ownership of directory buffers cleanly with zero race conditions.

---

## 🔗 Dependency Map

```mermaid
graph TD
    INIT["init.lua"] --> TC["core/treesitter_compat.lua"]
    INIT --> OP["core/options.lua"]
    INIT --> AC["core/autocmds.lua"]
    INIT --> CS["core/cheatsheet.lua"]
    INIT --> KM["core/keymaps.lua"]
    INIT --> LZ["lazy.nvim (Bootstrap)"]
    LZ --> PLUG["lua/plugins/* (Deferred Loading)"]
```

---

## 💡 Troubleshooting & FAQs

<details class="mb-3">
<summary class="fw-semibold" style="cursor: pointer;">What happens if GitHub is unreachable during first startup?</summary>
<div class="mt-2 ps-3">

If `lazy.nvim` is not already present and an internet connection is unavailable, the `git clone` step on lines 21–28 will fail. To support offline bootstrapping, clone `https://github.com/folke/lazy.nvim.git` (`--branch=stable`) into `~/.local/share/nvim/lazy/lazy.nvim` beforehand or launch Neovim once with network access.

</div>
</details>

<details class="mb-3">
<summary class="fw-semibold" style="cursor: pointer;">Why aren't relative line numbers or indentation configured here?</summary>
<div class="mt-2 ps-3">

All visual and buffer options are strictly isolated in [**`lua/core/options.lua`**](/docs/architecture/options/). `init.lua` only configures bootstrap-level flags (`mapleader`, `maplocalleader`, `have_nerd_font`).

</div>
</details>

<details class="mb-3">
<summary class="fw-semibold" style="cursor: pointer;">How do I add a new plugin?</summary>
<div class="mt-2 ps-3">

Create a new `.lua` file inside `lua/plugins/` (or add a spec table to an existing module). `lazy.nvim` automatically discovers all modules inside `lua/plugins/` because line 33 calls `require("lazy").setup("plugins", ...)`.

</div>
</details>