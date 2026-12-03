-- omarchy/colors/omarchy.lua
-- Dynamic meta-colorscheme that mirrors the active Omarchy Quattro desktop theme

vim.g.omarchy_mode = true

if _G.reload_omarchy_theme then
  _G.reload_omarchy_theme()
  vim.g.colors_name = "omarchy"
  return
end

_G.is_omarchy_reloading = true

local state_theme_file = vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")
local colors_file = vim.fn.expand("~/.local/state/omarchy/current/theme/colors.toml")
local light_mode_file = vim.fn.expand("~/.local/state/omarchy/current/theme/light.mode")

local applied = false

-- 1. Read dark/light mode from Omarchy
if vim.fn.filereadable(light_mode_file) == 1 then
  vim.o.background = "light"
elseif vim.fn.filereadable(colors_file) == 1 then
  local c_lines = vim.fn.readfile(colors_file)
  local c_text = table.concat(c_lines, "\n")
  local mode = c_text:match('mode%s*=%s*["\']([^"\']+)["\']')
  if mode == "light" or mode == "dark" then
    vim.o.background = mode
  else
    vim.o.background = "dark"
  end
else
  vim.o.background = "dark"
end

-- 2. Read target colorscheme and dynamic palette from Omarchy neovim.lua
if vim.fn.filereadable(state_theme_file) == 1 then
  local ok, specs = pcall(dofile, state_theme_file)
  if ok and type(specs) == "table" then
    local target_scheme = nil
    local target_repo = nil

    for _, spec in ipairs(specs) do
      if type(spec) == "table" then
        if spec.opts and type(spec.opts.colorscheme) == "string" then
          target_scheme = spec.opts.colorscheme
        elseif type(spec[1]) == "string" and not spec[1]:match("LazyVim") then
          target_repo = spec[1]
        end
      end
    end

    if target_scheme == "catppuccin-nvim" then
      target_scheme = "catppuccin"
    end

    -- If there is a dedicated plugin repo, ensure it is added to rtp
    if target_repo then
      local plugin_name = target_repo:match("/([^/]+)$") or target_repo
      local plugin_dir = vim.fn.stdpath("data") .. "/lazy/" .. plugin_name
      if vim.fn.isdirectory(plugin_dir) == 1 then
        vim.opt.rtp:append(plugin_dir)
      end
    end

    -- Attempt lazy-aware loader + colorscheme application
    if target_scheme then
      pcall(function()
        require("lazy.core.loader").colorscheme(target_scheme)
      end)
      local s_ok = pcall(vim.cmd.colorscheme, target_scheme)
      if s_ok then
        applied = true
      end
    end
  end
end

-- 3. Fallback to aether if theme does not have neovim.lua or if neovim.lua failed
if not applied then
  pcall(require("lazy").load, { plugins = { "aether" } })
  local aether_ok, aether = pcall(require, "aether")
  if aether_ok and aether then
    pcall(vim.cmd.colorscheme, "aether")
    applied = true
  end
end

-- 4. Ultimate fallback to tokyonight-night
if not applied then
  pcall(vim.cmd.colorscheme, "tokyonight-night")
end

vim.g.colors_name = "omarchy"
_G.is_omarchy_reloading = false

-- Reset terminal background to Omarchy default
local esc = string.char(27)
local bel = string.char(7)
pcall(function()
  io.stderr:write(esc .. "]111" .. bel)
  io.stderr:flush()
  local kitty_pid = os.getenv("KITTY_PID")
  if kitty_pid then
    local kitty_sock = string.format("%s/omarchy-kitty-%s", os.getenv("XDG_RUNTIME_DIR") or "/tmp", kitty_pid)
    if vim.fn.filereadable(kitty_sock) == 1 then
      vim.fn.jobstart({ "kitten", "@", "--to", "unix:" .. kitty_sock, "load-config" }, { detach = true })
    end
  end
end)
