<div align="center">

# Forge

**Modular CachyOS / Arch Linux desktop configuration & deployment suite**  
Built around **Hyprland (Lua)** · **Noctalia Shell** · **Neovim** · **Zsh** · **Kitty / Ghostty**

</div>

---

## Overview

`Forge` houses a personal Wayland workstation setup alongside an interactive Python deployer (`deploy.py`) for packages, symlinks, services, and system tuning.

- **Hyprland (`payload/desktop/hypr/`)** — Pure Hyprland Lua configuration organized cleanly into `modules/`, separating shell-independent WM/app binds (`binds.lua`), floating workflow + `hyprbars` titlebars (`floating-de.lua`), and Noctalia IPC binds (`noctalia-binds.lua`).
- **Noctalia Shell (`payload/desktop/noctalia/`)** — Top-bar layout, custom Tokyo Night palettes, and live Matugen theme sync for Hyprland and Neovim.
- **Neovim (`payload/editors/nvim/`)** — Modular `lazy.nvim` setup with Treesitter, DAP, Neo-tree, Oil, Snacks, Lualine (`:LLStyle`), and automatic `matugen.lua` (`SIGUSR1` + `fs_event`) theme reloads.
- **Zsh (`payload/shell/zsh/`)** — Cached Antidote + `compinit` + `starship` setup (~18–23 ms warm startup) with `fzf-tab`, `zsh-autosuggestions`, and `zsh-syntax-highlighting` active before the first prompt.
- **System & Terminals (`payload/system/`, `payload/terminals/`)** — `keyd` (`CapsLock` tap → `Esc`, hold → `Ctrl`, `Shift + CapsLock` → `CapsLock`), `paru`, `libinput` quirks, `uwsm` session env, Kitty, Ghostty, and Zed.

---

## Quick Start

```bash
git clone https://github.com/white-wolf-err/Forge.git
cd Forge

# Preview all deployment steps without modifying the system
python3 deploy.py --dry-run --fast

# Run full deployment
python3 deploy.py
```

> **Dependencies:** `python >= 3.11` with `rich` and `httpx` (see `pyproject.toml`).  
> **Floating titlebars:** install `hyprland-plugin-hyprbars` from AUR (`paru -S hyprland-plugin-hyprbars`) for `hyprbars` support in `modules/floating-de.lua`.

---

## Repository Layout

```text
Forge/
├── deploy.py                  # Interactive Arch / CachyOS deployment script
├── pyproject.toml             # Python dependencies (rich, httpx)
└── payload/
    ├── apps/brave/            # Browser flags
    ├── desktop/
    │   ├── hypr/              # hyprland.lua, xdph.conf, modules/*
    │   ├── noctalia/          # config.toml & custom palettes
    │   ├── uwsm/              # Wayland session env & env.d/10-locale
    │   └── fastfetch/         # Fastfetch config & assets
    ├── editors/
    │   ├── nvim/              # Modular Neovim setup + docs/keybinds.md
    │   └── zed/               # Zed settings & keymap
    ├── shell/
    │   ├── zsh/               # zshrc, zsh_plugins.txt, completions/
    │   ├── fish/              # Fish config, functions & completions
    │   ├── bash/              # Bash fallback config
    │   └── starship.toml      # Prompt configuration
    ├── terminals/             # kitty, ghostty, kmscon
    ├── system/                # keyd, libinput, paru
    ├── scripts/               # Package, Flatpak, battery & image utilities
    └── pictures/              # Wallpapers & avatars
```

---

## Key Shortcuts (`SUPER` = Mod)

| Category | Keybind | Action |
| :--- | :--- | :--- |
| **Apps** | `SUPER + Return` / `SUPER + Alt + Return` | Kitty / Ghostty |
| | `SUPER + E` / `SUPER + Alt + E` | Luciole / Files (Nautilus) |
| | `SUPER + B` / `SUPER + C` / `SUPER + Z` | Browser / Zed / Zathura |
| **Layouts** | `SUPER + F1` | Dwindle tiling |
| | `SUPER + F2` | Toggle workspace Floating ↔ Tiling |
| | `SUPER + F3` / `SUPER + Alt + L` | Toggle workspace Scrolling ↔ Tiling |
| **Floating** | `SUPER + F` / `SUPER + Alt + F` | Monocle maximize / True fullscreen |
| | `SUPER + Shift + V` | Toggle active window floating |
| | `SUPER + Alt + Shift + Arrows` | Snap window to 50% screen half |
| | `SUPER + Alt + Shift + C` | Restore pre-snap size & center |
| | `SUPER + M` / `SUPER + Shift + M` | Minimize / toggle minimized workspace |
| **Noctalia** | `SUPER + Space` / `SUPER + V` | App launcher / Clipboard history |
| | `SUPER + W` / `SUPER + Shift + T` | Wallpaper Deck / Theme Switcher |
| | `SUPER + S` / `SUPER + Alt + S` | Screen Toolkit panel / Google Lens |
| | `SUPER + Shift + S` / `SUPER + Ctrl + Print` | Screen record (MP4) / OCR |
| | `Print` / `SUPER + Print` | Region screenshot / Color picker |

For editor shortcuts, see [payload/editors/nvim/docs/keybinds.md](payload/editors/nvim/docs/keybinds.md).
