-- lua/plugins/omarchy_theme.lua
-- Dynamically registers the current Omarchy system theme spec with Lazy.nvim.
-- Ensures that if you use any new Omarchy theme, Lazy.nvim automatically
-- recognizes, downloads, and loads the required colorscheme plugin.

local current_theme_file = vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")
if vim.fn.filereadable(current_theme_file) == 1 then
  local ok, spec = pcall(dofile, current_theme_file)
  if ok and type(spec) == "table" then
    if type(spec[1]) == "string" then
      spec = { spec }
    end
    local clean_spec = {}
    for _, entry in ipairs(spec) do
      if type(entry) == "table" and type(entry[1]) == "string" and not entry[1]:match("LazyVim") then
        entry.lazy = true
        entry.priority = 1000
        table.insert(clean_spec, entry)
      end
    end
    return clean_spec
  end
end

return {}
