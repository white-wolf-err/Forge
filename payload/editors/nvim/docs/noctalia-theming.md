# Noctalia & Colorscheme Architecture

This Neovim configuration integrates with **Noctalia Shell** (via its Matugen `neovim` template and `RRethy/base16-nvim`) while preserving curated static colorschemes.

## How Live Noctalia Sync Works

1. **Noctalia Template Output**:
   - Noctalia writes the generated palette module to `$XDG_CONFIG_HOME/nvim/lua/matugen.lua` (with a fallback lookup to `~/.config/nvim/lua/matugen.lua`).
   - Its `post_hook` signals running Neovim instances with `pkill -SIGUSR1 nvim`.

2. **Colorscheme Loader (`lua/plugins/colorscheme.lua` & `colors/noctalia.lua`)**:
   - When `"noctalia"` is active (default when no static theme is persisted in `stdpath("state") .. "/atomic_theme.txt"`), `reload_noctalia_theme()` loads `base16-nvim`, runs `matugen.setup()`, syncs `vim.o.background` (`dark` / `light`) from `base00` luminance, sets `vim.g.colors_name = "noctalia"`, and fires the `ColorScheme` autocmd so UI plugins (`lualine`, `neo-tree`, `hlchunk`, `cheatsheet`) refresh immediately.
   - Live updates are triggered both by `SIGUSR1` (`_G.__matugen_signal`) and a `uv.new_fs_event()` watcher on `lua/matugen.lua`, guarded by `vim.g.noctalia_mode` so picking a static theme prevents Noctalia from overriding it.
   - If `matugen.lua` is not present yet, it falls back to `tokyonight-night`.

3. **Switching Themes**:
   - Press `<leader>tc` to preview and persist `"noctalia"` (system-synced) or any curated static theme (`tokyonight-*`, `catppuccin-*`, `gruvbox-material`, `onedark`, `dracula`).
   - Run `:colorscheme noctalia` at any time to re-enable Noctalia live sync.
