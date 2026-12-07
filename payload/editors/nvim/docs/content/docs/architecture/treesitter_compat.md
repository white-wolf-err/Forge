---
weight: 120
title: "TreeSitter Neovim 0.12+ Shim"
description: "Solves Neovim 0.12+ table-wrapped TSNode directives, AST predicates, and \"except*\" query sanitizer crashes."
icon: "build"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
toc: true
---

`lua/core/treesitter_compat.lua` is an advanced compatibility layer designed to resolve breaking changes introduced in Neovim 0.12+'s Tree-sitter query engine.

It performs two critical duties:
1. Hooks `vim.treesitter.query.parse` to strip invalid `"except*"` node types that crash the Tree-sitter C query parser (e.g. in legacy Python query files).
2. Patches Tree-sitter directives (`set-lang-from-info-string!`, `set-lang-from-mimetype!`, `downcase!`, `make-range!`) and predicates (`nth?`, `kind-eq?`, `is?`) so queries written for both Neovim 0.11 and Neovim 0.12+ execute without errors.

---

## 📋 File Metadata

| Property | Value | Description |
| :--- | :--- | :--- |
| **Source Path** | `lua/core/treesitter_compat.lua` | Upstream Tree-sitter compatibility shim |
| **Line Count** | 126 lines | Focused AST predicate/directive handlers + parser sanitizer |
| **Execution Order** | **1st** in `init.lua` (Line 12) and re-asserted in `treesitter.lua` (Lines 112–114) | Must load before any queries are compiled |
| **Target Runtime** | Neovim 0.11 & 0.12+ | Fixes `attempt to call method 'range' (a nil value)` and `"except*"` query crashes |
| **Dependencies** | `vim.treesitter.query`, optional `nvim-treesitter.locals` | Core Neovim tree-sitter subsystem |

---

## 💥 The Upstream Breaking Change Explained

In Neovim 0.11 and earlier, query predicates and directives passed to callback functions received matches as direct references to a single `TSNode` object:

```lua
-- Pre-0.12 behavior
local node = match[id] -- node is a TSNode
node:range()           -- Works
```

Starting in **Neovim 0.12**, to support multi-node captures and quantified patterns (`*`, `+`), the query engine refactored captures to pass matches as an array table of nodes:

```lua
-- Neovim 0.12+ behavior
local node = match[id] -- node is now a table<integer, TSNode[]>!
node:range()           -- CRASH: attempt to call method 'range' (a nil value)
```

Because many third-party queries (including markdown injections, HTML script blocks, and custom language grammars) still assume the pre-0.12 format, opening files would throw runtime Lua stacktraces and disable syntax highlighting completely.

---

## 💻 Complete Source Code

**Source:** `lua/core/treesitter_compat.lua`

```lua {linenos=true}
-- lua/core/treesitter_compat.lua
-- Neovim 0.12+ Treesitter Compatibility Shim
-- In Neovim 0.12, query predicates and directives receive `table<integer, TSNode[]>`
-- rather than `TSNode`. Directives like `set-lang-from-info-string!`, `downcase!`,
-- and `set-lang-from-mimetype!` must extract `node[1]` if `type(node) == "table"`
-- to prevent `attempt to call method 'range' (a nil value)`.

local M = {}

function M.setup()
  local ok, query = pcall(require, "vim.treesitter.query")
  if not ok then
    return
  end

  -- Sanitize invalid node types (e.g. "except*") that crash tree-sitter C query engine
  if not M._parse_hooked then
    local orig_parse = query.parse
    query.parse = function(lang, q_str)
      if type(q_str) == "string" and q_str:find('"except%*"') then
        q_str = q_str:gsub('"except%*"%s*', '')
      end
      return orig_parse(lang, q_str)
    end
    M._parse_hooked = true
  end

  local function get_first_node(match, id)
    local n = match[id]
    if type(n) == "table" then
      return n[1]
    end
    return n
  end

  local non_ft_aliases = {
    ex = "elixir",
    pl = "perl",
    sh = "bash",
    uxn = "uxntal",
    ts = "typescript",
  }

  local script_types = {
    ["importmap"] = "json",
    ["module"] = "javascript",
    ["application/ecmascript"] = "javascript",
    ["text/ecmascript"] = "javascript",
  }

  local function get_parser_from_markdown_info_string(alias)
    local match = vim.filetype.match({ filename = "a." .. alias })
    return match or non_ft_aliases[alias] or alias
  end

  query.add_directive("set-lang-from-info-string!", function(match, _, bufnr, pred, metadata)
    local node = get_first_node(match, pred[2])
    if not node then
      return
    end
    local text = vim.treesitter.get_node_text(node, bufnr):lower()
    metadata["injection.language"] = get_parser_from_markdown_info_string(text)
  end, { force = true })

  query.add_directive("set-lang-from-mimetype!", function(match, _, bufnr, pred, metadata)
    local node = get_first_node(match, pred[2])
    if not node then
      return
    end
    local text = vim.treesitter.get_node_text(node, bufnr)
    local configured = script_types[text]
    if configured then
      metadata["injection.language"] = configured
    else
      local parts = vim.split(text, "/", {})
      metadata["injection.language"] = parts[#parts]
    end
  end, { force = true })

  query.add_directive("downcase!", function(match, _, bufnr, pred, metadata)
    local id = pred[2]
    local node = get_first_node(match, id)
    if not node then
      return
    end
    local text = vim.treesitter.get_node_text(node, bufnr, { metadata = metadata[id] }) or ""
    metadata[id] = metadata[id] or {}
    metadata[id].text = string.lower(text)
  end, { force = true })

  query.add_directive("make-range!", function() end, { force = true })

  query.add_predicate("nth?", function(match, _, _, pred)
    local node = get_first_node(match, pred[2])
    local n = tonumber(pred[3])
    if n and node and node:parent() and node:parent():named_child_count() > n then
      return node:parent():named_child(n) == node
    end
    return false
  end, { force = true })

  query.add_predicate("kind-eq?", function(match, _, _, pred)
    local node = get_first_node(match, pred[2])
    local types = { unpack(pred, 3) }
    if not node then
      return true
    end
    return vim.tbl_contains(types, node:type())
  end, { force = true })

  query.add_predicate("is?", function(match, _, bufnr, pred)
    local node = get_first_node(match, pred[2])
    local types = { unpack(pred, 3) }
    if not node then
      return true
    end
    local ok_loc, locals = pcall(require, "nvim-treesitter.locals")
    if ok_loc and locals.find_definition then
      local _, _, kind = locals.find_definition(node, bufnr)
      return vim.tbl_contains(types, kind)
    end
    return true
  end, { force = true })
end

return M
```

---

## 🔍 Detailed Code Breakdown

### 1. Invalid Node Sanitizer: `"except*"` (`Lines 16-26`)

**Source:** `lua/core/treesitter_compat.lua (Lines 16-26)`

```lua {linenos=true, linenostart=16}
  -- Sanitize invalid node types (e.g. "except*") that crash tree-sitter C query engine
  if not M._parse_hooked then
    local orig_parse = query.parse
    query.parse = function(lang, q_str)
      if type(q_str) == "string" and q_str:find('"except%*"') then
        q_str = q_str:gsub('"except%*"%s*', '')
      end
      return orig_parse(lang, q_str)
    end
    M._parse_hooked = true
  end
```

Certain upstream Python highlight/textobject queries include `"except*"` (Python 3.11 exception groups) when the compiled `python.so` Tree-sitter grammar does not define an `"except*"` anonymous token. Wrapping `query.parse` once (`M._parse_hooked`) removes `"except*"` tokens before handing the query string to the C parser, preventing startup and buffer-open query compilation errors.

---

### 2. The Universal Unwrapper: `get_first_node()` (`Lines 28-34`)

**Source:** `lua/core/treesitter_compat.lua (Lines 28-34)`

```lua {linenos=true, linenostart=28}
  local function get_first_node(match, id)
    local n = match[id]
    if type(n) == "table" then
      return n[1]
    end
    return n
  end
```

This helper handles cross-version compatibility:
- If `match[id]` is a table (Neovim 0.12+), it extracts the first matched `TSNode` at index `1`.
- If `match[id]` is already a direct `TSNode` (Neovim 0.11), it returns it as-is.
- Every directive and predicate below routes its node extraction through this function.

---

### 3. Markdown Language Injection: `set-lang-from-info-string!` (`Lines 56-63`)

**Source:** `lua/core/treesitter_compat.lua (Lines 56-63)`

```lua {linenos=true, linenostart=56}
  query.add_directive("set-lang-from-info-string!", function(match, _, bufnr, pred, metadata)
    local node = get_first_node(match, pred[2])
    if not node then
      return
    end
    local text = vim.treesitter.get_node_text(node, bufnr):lower()
    metadata["injection.language"] = get_parser_from_markdown_info_string(text)
  end, { force = true })
```

#### What it does:
When you open a Markdown file with fenced code blocks (such as `lua` or `sh`), Tree-sitter injects the inner grammar inside that region:
1. Extracts the language tag text safely via `get_first_node`.
2. Uses `get_parser_from_markdown_info_string()` (lines 51–54) with `vim.filetype.match` and `non_ft_aliases` (`ex` → `elixir`, `pl` → `perl`, `sh` → `bash`, `uxn` → `uxntal`, `ts` → `typescript`).
3. Sets `metadata["injection.language"]` with `{ force = true }`.

---

### 4. HTML / Web Mimetype Injections & Case Normalization (`Lines 65-91`)

**Source:** `lua/core/treesitter_compat.lua (Lines 65-91)`

```lua {linenos=true, linenostart=65}
  query.add_directive("set-lang-from-mimetype!", function(match, _, bufnr, pred, metadata)
    local node = get_first_node(match, pred[2])
    if not node then
      return
    end
    local text = vim.treesitter.get_node_text(node, bufnr)
    local configured = script_types[text]
    if configured then
      metadata["injection.language"] = configured
    else
      local parts = vim.split(text, "/", {})
      metadata["injection.language"] = parts[#parts]
    end
  end, { force = true })

  query.add_directive("downcase!", function(match, _, bufnr, pred, metadata)
    local id = pred[2]
    local node = get_first_node(match, id)
    if not node then
      return
    end
    local text = vim.treesitter.get_node_text(node, bufnr, { metadata = metadata[id] }) or ""
    metadata[id] = metadata[id] or {}
    metadata[id].text = string.lower(text)
  end, { force = true })

  query.add_directive("make-range!", function() end, { force = true })
```

- **`set-lang-from-mimetype!`**: Enables injections inside HTML `<script type="...">` blocks (`importmap` → `json`, `module` / `application/ecmascript` / `text/ecmascript` → `javascript`, otherwise splits on `/` to take the subtype).
- **`downcase!`**: Reads node text with `metadata[id]` options, normalizes to lowercase, and stores `metadata[id].text`.
- **`make-range!`**: Registers a safe no-op handler with `{ force = true }` for queries referencing legacy `make-range!`.

---

### 5. AST Structural Predicates: `nth?`, `kind-eq?`, `is?` (`Lines 93-123`)

**Source:** `lua/core/treesitter_compat.lua (Lines 93-123)`

```lua {linenos=true, linenostart=93}
  query.add_predicate("nth?", function(match, _, _, pred)
    local node = get_first_node(match, pred[2])
    local n = tonumber(pred[3])
    if n and node and node:parent() and node:parent():named_child_count() > n then
      return node:parent():named_child(n) == node
    end
    return false
  end, { force = true })

  query.add_predicate("kind-eq?", function(match, _, _, pred)
    local node = get_first_node(match, pred[2])
    local types = { unpack(pred, 3) }
    if not node then
      return true
    end
    return vim.tbl_contains(types, node:type())
  end, { force = true })

  query.add_predicate("is?", function(match, _, bufnr, pred)
    local node = get_first_node(match, pred[2])
    local types = { unpack(pred, 3) }
    if not node then
      return true
    end
    local ok_loc, locals = pcall(require, "nvim-treesitter.locals")
    if ok_loc and locals.find_definition then
      local _, _, kind = locals.find_definition(node, bufnr)
      return vim.tbl_contains(types, kind)
    end
    return true
  end, { force = true })
```

- **`nth?`**: Verifies `n` is numeric and checks whether `node` is the `n`-th named child of its parent (`node:parent():named_child(n) == node`).
- **`kind-eq?`**: Checks whether `node:type()` matches any of the remaining predicate arguments (`unpack(pred, 3)`).
- **`is?`**: Queries `nvim-treesitter.locals.find_definition` when available to match definition kind.

---

## 🛡️ Dual-Load Architecture

Notice that `treesitter_compat.lua` is loaded in two locations:
1. **`init.lua` (Line 12)**: `require("core.treesitter_compat").setup()` runs before any buffers open.
2. **`lua/plugins/treesitter.lua` (Lines 112–114)**: Re-executed inside the plugin configuration via `pcall()` as defense-in-depth in case `nvim-treesitter` registers or resets directives during lazy plugin loading.
