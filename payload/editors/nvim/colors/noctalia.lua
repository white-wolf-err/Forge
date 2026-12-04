-- colors/noctalia.lua
-- Dynamic meta-colorscheme that mirrors the active Noctalia desktop theme (via Matugen + base16-nvim)

vim.g.noctalia_mode = true

if _G.reload_noctalia_theme then
  _G.reload_noctalia_theme()
  vim.g.colors_name = "noctalia"
  return
end

local ok, matugen = pcall(require, "matugen")
if ok and type(matugen) == "table" and type(matugen.setup) == "function" then
  local b16_ok = pcall(require, "base16-colorscheme")
  if b16_ok then
    pcall(matugen.setup)
    vim.g.colors_name = "noctalia"
    return
  end
end

pcall(vim.cmd.colorscheme, "tokyonight-night")
vim.g.colors_name = "noctalia"
