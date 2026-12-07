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
