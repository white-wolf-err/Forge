<div align="center">

# Forge

**Modular CachyOS / Arch / Omarchy Wayland Workstation & Automated Python Deployer**

Built around **Hyprland (Lua)** · **Noctalia Shell** · **Neovim** · **Zsh** · **Kitty / Ghostty**

![Platform](https://img.shields.io/badge/OS-CachyOS%20%7C%20Arch%20%7C%20Omarchy-7aa2f7?style=for-the-badge&logo=archlinux&logoColor=1a1b26&labelColor=1a1b26)
![Python](https://img.shields.io/badge/Python-%3E%3D%203.11-7dcfff?style=for-the-badge&logo=python&logoColor=1a1b26&labelColor=1a1b26)
![Hyprland](https://img.shields.io/badge/Hyprland-Lua%20API-bb9af7?style=for-the-badge&logo=lua&logoColor=1a1b26&labelColor=1a1b26)
![Neovim](https://img.shields.io/badge/Neovim-lazy.nvim-9ece6a?style=for-the-badge&logo=neovim&logoColor=1a1b26&labelColor=1a1b26)
![Zsh](https://img.shields.io/badge/Zsh-Antidote%20%2B%20Starship-e0af68?style=for-the-badge&logo=zsh&logoColor=1a1b26&labelColor=1a1b26)

[Overview](#overview) · [Quick Start](#quick-start) · [CLI & Pipeline](#cli-flags--deployment-pipeline) · [Shortcuts](#hyprland-shortcuts-super--mod) · [Layout](#repository-layout) · [Payload Map](#symlink--payload-map) · [Tuning & Scripts](#system-tuning--utility-scripts)

</div>

---

## Overview

`Forge` combines a personal Wayland workstation payload with an interactive Tokyo Night-themed Python deployer ([`deploy.py`](deploy.py)). On first run, `deploy.py` self-bootstraps an isolated virtualenv at `~/.cache/forge` (`rich` + `httpx`), detects distro (`cachyos`, `arch`, `omarchy`) and hardware capabilities (battery, ASUS `BAT0` charge threshold, Intel CPU/Raptor Lake model 186/GPU), and orchestrates packages, dotfiles, fonts, greeter, KVM/libvirt, and kernel/power tuning in 16 stages.

### Architecture Highlights

- **Hyprland (Lua)** — [`payload/desktop/hypr/`](payload/desktop/hypr/hyprland.lua)
  Pure Hyprland Lua configuration (`hl.*` API) split into `modules/`: `monitor`, `input` (`keyd` isolation + ELAN touchpad tuning + 3-finger horizontal workspace swipe), `looknfeel` (zero-rounding boxy tiling, 3px/6px gaps, Kawase blur, persistent workspaces 1–5), `misc`, `binds`, `floating-de` (`hyprbars` macOS traffic-light titlebars on floating windows, magnetic snapping, per-workspace `F2` floating cascade, 50% usable-area half-snapping), `noctalia-binds` (Noctalia CLI IPC), and `autostart`, plus [`xdph.conf`](payload/desktop/hypr/xdph.conf).
- **Noctalia Shell** — [`payload/desktop/noctalia/`](payload/desktop/noctalia/config.toml)
  Configured with a custom `Tokyo-Night-Dusk` dark palette (`source = "custom"`) and 9 JSON palettes in [`palettes/`](payload/desktop/noctalia/palettes/), syncing `[theme.templates]` across `hyprland` ([`noctalia.lua`](payload/desktop/hypr/noctalia.lua)), `kitty`, `ghostty`, `gtk4`, `qt`, `luciole`, `kcolorscheme`, `brave-origin`, and `chromium-based`. Includes a concave capsule top bar, auto-hide dock, `eDP-1` desktop/lockscreen widgets, and 7 enabled plugins.
- **Neovim** — [`payload/editors/nvim/`](payload/editors/nvim/init.lua)
  Modular `lazy.nvim` (`defaults.lazy = true`) configuration with **76** locked plugins in [`lazy-lock.json`](payload/editors/nvim/lazy-lock.json), **24** colorscheme specs + interactive picker, **5** `:LLStyle` Lualine themes, **14** native `vim.lsp.config` LSP servers + hardened `nvim-jdtls`, `blink.cmp` completion, `conform.nvim` + `nvim-lint`, Treesitter (with a Neovim 0.12+ compat shim), `nvim-dap` + `neotest`, `neo-tree` / `oil.nvim` / `snacks.nvim`, and an embedded Hugo + LotusDocs site under [`payload/editors/nvim/docs/`](payload/editors/nvim/docs/hugo.toml).
- **Shells & Prompt** — [`payload/shell/`](payload/shell/)
  Cached Zsh ([`zshrc`](payload/shell/zsh/zshrc)) with bytecode-compiled `_cache_eval` hooks (`dircolors`, `zoxide`, `direnv`, `pyenv`, `try`, `starship`), staged Antidote bundles (`zsh-completions`, `zsh-defer`, `fzf-tab` previews, `zsh-autosuggestions`, and synchronous `zsh-syntax-highlighting` loaded before prompt #1), `compinit` caching, and `rig` helpers; alongside Fish ([`config.fish`](payload/shell/fish/config.fish) + `fisher`), Bash ([`bashrc`](payload/shell/bash/bashrc)), and shared [`starship.toml`](payload/shell/starship.toml).
- **Terminals, Editor & Input** — [`payload/terminals/`](payload/terminals/), [`payload/editors/zed/`](payload/editors/zed/settings.json), [`payload/system/`](payload/system/)
  Kitty (socket remote control, slanted powerline tabs, `themes/noctalia.conf`), Ghostty (`theme = noctalia`, CSI-u binds, wallpaper overlay), `kmscon` TTY console, Zed (`vim_mode`, `basedpyright`/`ruff`/`rust-analyzer`/`gopls`/`clangd`/`jdtls`, `antigravity-acp`), `paru.conf`, `keyd` (`CapsLock` tap → `Esc`, hold → `Ctrl`, `Shift + CapsLock` → `CapsLock`), and `libinput` internal-keyboard quirks.
- **System Tuning, Scripts & Boot** — [`payload/system/tuning/`](payload/system/tuning/), [`payload/scripts/`](payload/scripts/), [`payload/cachyos-limine-omarchy-setup.md`](payload/cachyos-limine-omarchy-setup.md)
  Event-driven PWR-12 AC/battery power policy (`power-policy-apply` + udev/systemd/NetworkManager), BBR/FQ network & inotify sysctls, Arch zram/oomd/I/O scheduler parity drop-ins, 7 interactive TUI helper scripts, and a standalone CachyOS Limine Tokyo Night theming runbook.

---

## Quick Start

```bash
git clone https://github.com/white-wolf-err/Forge.git
cd Forge

# 1. Preview the entire deployment safely without modifying system state
python3 deploy.py --dry-run --fast

# 2. Run full workstation deployment (run as your normal user, NOT root)
python3 deploy.py

# 3. Verify services, sysctls, zram, power profile & I/O scheduler after reboot
python3 deploy.py --verify
```

> **Requirements:** `python >= 3.11` (see [`pyproject.toml`](pyproject.toml); `deploy.py` auto-provisions `~/.cache/forge` with `rich` and `httpx`).
> **Privilege model:** Do not invoke `deploy.py` with `sudo` or as `root`. It prompts once for `[sudo] password:`, creates a scoped global timestamp ticket at `/etc/sudoers.d/99-forge` (`0440`, validated with `visudo -cf`), and removes it automatically on exit.
> **Optional AUR plugin:** [`floating-de.lua`](payload/desktop/hypr/modules/floating-de.lua) activates macOS-style floating titlebars if `libhyprbars.so` is installed (e.g. `paru -S hyprland-plugin-hyprbars`); `deploy.py` does not install `hyprbars` or `noctalia` automatically.

---

## CLI Flags & Deployment Pipeline

### CLI Options (`deploy.py`)

| Flag | Choices / Default | Description |
| :--- | :--- | :--- |
| `-n`, `--dry-run` | `false` | Simulate deployment without modifying system state (allows read-only probes) |
| `--fast` | `false` | Speed up UI pauses (`min(0.05, s * 0.15)` — useful with `--dry-run`) |
| `--verify` | `false` | Run read-only post-install/post-reboot checks and exit immediately |
| `--ac-profile` | `balanced` \| `performance` (`balanced`) | Default AC power profile written to `/etc/power-policy.conf` |
| `--battery-profile` | `power-saver` \| `balanced` (`power-saver`) | Default unplugged battery profile written to `/etc/power-policy.conf` |
| `--battery-charge-limit` | `80` \| `100` (`100`) | Opt-in ASUS `BAT0` charge ceiling via `/etc/tmpfiles.d/asus-battery-charge-limit.conf` |
| `--wifi-battery-powersave` | `false` | Opt-in: enable Wi-Fi `power_save` when unplugged (`WIFI_BATTERY_POWERSAVE="3"`) |
| `--with-idle-lock` | `false` | Opt-in: configure Noctalia `[idle]` timeouts (`screen-off` / `lock`) or install `hypridle.conf` |
| `--with-storage-retention` | `false` | Opt-in: cap journald/coredump on Arch/Omarchy and enable `paccache.timer` |
| `--with-ufw` | `false` | Opt-in: configure default-deny incoming UFW firewall and enable `ufw.service` |
| `--experimental-scx` | `false` | Opt-in: install `scx-scheds` and configure `scx_lavd --autopilot` in `/etc/default/scx` |

<details>
<summary><strong>16-Stage Execution Order & Installed Software Stack</strong></summary>

1. **System Update (`step_system_update`)** — Checks active `omarchy-update` / `paru` / `yay` / `pacman` locks, clears stale `/var/lib/pacman/db.lck`, and runs `omarchy-update -y` (Omarchy) or `pacman -Syu --noconfirm`.
2. **Base Validation (`step_system_validation`)** — Ensures `git`, `curl`, `ripgrep`, `base-devel`, `gawk`, and `grep` are installed.
3. **Pacman Packages (`step_install_pacman_packages`)** — Installs 56 core packages (shells, `kitty`/`ghostty`/`kmscon`, `sddm`, `udisks2`/`udiskie`, power/audio utilities, CLI tools, `neovim`/`zed`/`rustup`/`mise`, AI CLIs, `keyd`, `matugen`, viewers) + conditional packages for CachyOS (`helium-browser-bin`, `yay`, `paru`), non-Omarchy (`power-profiles-daemon`, 14 Hyprland/Qt/Wayland/screenshot packages), Arch (`zram-generator`), Intel CPU/GPU (`thermald`, `intel-ucode`, `intel-media-driver`, `vpl-gpu-rt`, `vulkan-intel`), and opt-in flags (`ufw`, `hypridle`, `scx-scheds`).
4. **Flatpak (`step_install_flatpak_packages`)** — Ensures `flatpak`, registers Flathub, and installs `com.github.tchx84.Flatseal`.
5. **Rust Toolchain (`step_setup_rust`)** — Installs `rustup` and ensures the `stable` toolchain is active.
6. **AUR Packages (`step_install_aur_packages`)** — Uses `paru` or `yay` (bootstrapping if absent) to install `zsh-antidote`, `brave-origin-bin`, `visual-studio-code-bin`, `t3code-bin`, `localsend-bin`, `antigravity-ide`, `disktree-bin`, `freedownloadmanager-bin`, plus `helium-browser-bin` (non-CachyOS) or `flea` (Omarchy).
7. **External Tools (`step_install_external_tools`)** — Downloads latest [`rig`](https://github.com/white-wolf-err/rig) verified against `SHA256SUMS` to `~/.local/bin/rig` and generates zsh/bash/fish completions.
8. **Symlinks (`step_symlink`)** — Links user dotfiles, configs, scripts, pictures, `~/Drives`, `~/Trash`, and the systemd `/etc/systemd/system/autovt@.service` → `kmsconvt@.service` unit alias.
9. **File Copies (`step_copy_files`)** — Copies standalone user configs (`~/.config/brave-origin-flags.conf`) and installs root-owned `/etc` configs (`kmscon.conf`, `keyd/default.conf`, `libinput/local-overrides.quirks` as `0644 root:root`).
10. **System & Power Tuning (`step_system_tuning`)** — Removes conflicting `auto-cpufreq` & legacy Omarchy/udev rules, sets `ParallelDownloads = 5` in `/etc/pacman.conf` and `FastConnectable = false` in `/etc/bluetooth/main.conf`, syncs `payload/system/tuning/` drop-ins, and reloads affected services.
11. **Systemd Services (`step_systemd_services`)** — Enables user `hyprpolkitagent.service` (non-Omarchy) and system `keyd.service`, `udisks2.service`, `kmsconvt@tty3.service` (disabling `getty@tty3.service`).
12. **Default Shell (`step_setup_shell`)** — Verifies `zsh`/`fish`/`bash` and runs `chsh -s` to set `zsh` as login shell.
13. **Fonts (`step_install_fonts`)** — Installs **29** trimmed font families into `~/.local/share/fonts/` (7 Nerd Fonts, 4 standard monospace, 10 sans-serif incl. SF Pro, local [`Electroharmonix.otf`](payload/fonts/Electroharmonix.otf), 4 serif, 3 compatibility) and runs `fc-cache -fv`.
14. **SDDM Greeter (`step_setup_sddm`)** — Disables/masks competing greeters, enables `sddm.service`, clones `rd6260/sddm-themes` into `~/git-repos/sddm-themes`, and applies the `CBRPNK` theme.
15. **KVM / libvirt (`step_setup_vm`)** — Installs 11 VM/QEMU/libvirt packages, configures nested KVM + module autoload, applies `chattr +C` on Btrfs `/var/lib/libvirt/images`, adds user to `libvirt`, enables `libvirtd.socket`/`virtlogd.socket`, and starts the `default` NAT network.
16. **Post-Setup Notes (`step_post_setup_config`)** — Prints Noctalia `session.slice` reminder and run summary.

</details>

---

## Hyprland Shortcuts (`SUPER` = Mod)

All binds below are verified against [`binds.lua`](payload/desktop/hypr/modules/binds.lua), [`floating-de.lua`](payload/desktop/hypr/modules/floating-de.lua), and [`noctalia-binds.lua`](payload/desktop/hypr/modules/noctalia-binds.lua).

| Category | Keybind | Action |
| :--- | :--- | :--- |
| **Apps** | `SUPER + Return` / `SUPER + Alt + Return` | Terminal: Kitty / Ghostty |
| | `SUPER + T` / `SUPER + Alt + T` | Text editor: GNOME Text Editor / Zed |
| | `SUPER + C` / `SUPER + Alt + C` | Code editor: Zed / VS Code |
| | `SUPER + B` / `SUPER + Alt + B` | Browser: Helium / Google Chrome |
| | `SUPER + E` / `SUPER + Alt + E` | File manager: Luciole / Nautilus |
| | `SUPER + Z` | Document viewer: Zathura |
| **Window & WM** | `SUPER + Q` / `SUPER + P` / `SUPER + Shift + E` | Close window / Pseudo tile / Exit Hyprland |
| | `SUPER + BackSpace` / `SUPER + Shift + BackSpace` | Toggle opaque / Toggle gaps (`3/6` ↔ `0/0`) |
| | `SUPER + H/J/K/L` *(or Arrows)* | Focus left / down / up / right *(+ `Alt` move, + `Shift` swap)* |
| | `SUPER + -` / `=` *(+ `Shift`)* | Resize width *(or height with `Shift`)* by `±100px` |
| **Layouts** | `SUPER + F1` | Switch workspace to Dwindle tiling |
| | `SUPER + F2` | Toggle workspace Floating ↔ Tiling (`hyprbars` titlebars) |
| | `SUPER + F3` / `SUPER + Alt + L` | Toggle workspace Scrolling ribbon ↔ Dwindle |
| | `SUPER + R` / `SUPER + Shift + R` | Toggle split or cycle col width / Promote window to column |
| **Floating & Snap** | `SUPER + F` / `SUPER + Alt + F` | Monocle maximize (keep bar) / True fullscreen |
| | `SUPER + Shift + V` | Toggle active window floating |
| | `SUPER + Alt + Shift + Arrows` | Snap window to 50% usable screen half |
| | `SUPER + Alt + Shift + C` | Restore pre-snap window size & center |
| | `SUPER + M` / `SUPER + Shift + M` | Minimize to `special:minimized` / Toggle minimized workspace |
| | `SUPER + Alt + Left-Click` | Float, resize proportionally near cursor & drag |
| **Workspaces** | `SUPER + 1..9, 0` *(+ `Shift`)* | Switch to *(or move window to)* workspace `1..10` |
| | `SUPER + U` / `I` *(or `Page_Up` / `Page_Down`, + `Shift`)* | Previous / Next workspace *(or move window)* |
| **Noctalia Shell** | `SUPER + Space` / `SUPER + Alt + Space` | App launcher / Noctalia settings |
| | `SUPER + Escape` / `SUPER + Tab` | Session power menu / Window switcher |
| | `SUPER + V` / `SUPER + Ctrl + E` | Clipboard history / Emoji picker (`launcher /emo`) |
| | `SUPER + W` / `SUPER + Ctrl + Space` | Wallpaper Deck picker / Next wallpaper |
| | `SUPER + Shift + T` / `SUPER + Alt + Shift + T` | Theme Switcher carousel / Built-in wallpaper & theme picker |
| | `SUPER + Shift + Ctrl + T` | Toggle dark / light theme mode |
| **Capture & Toolkit** | `Print` / `SUPER + Shift + Print` | Screenshot: region / active window |
| | `SUPER + Shift + Ctrl + Print` / `SUPER + Alt + Print` | Screenshot: fullscreen / annotate |
| | `SUPER + Print` / `SUPER + Ctrl + Print` | Color picker / Screen Toolkit OCR |
| | `SUPER + S` / `SUPER + Alt + S` / `SUPER + Shift + S` | Screen Toolkit panel / Google Lens / Record MP4 |
| **Controls & Lock** | `SUPER + Shift + Space` / `SUPER + Ctrl + L` | Toggle top bar / Lock screen |
| | `SUPER + Ctrl + N` / `SUPER + Ctrl + I` | Toggle night light / Caffeine (idle inhibitor) |

<details>
<summary><strong>Additional Binds: Scrolling Ribbon, Control Center, Notifications & Hardware Keys</strong></summary>

- **Dwindle & Scrolling (`binds.lua`)**: `SUPER + [` / `]` preselect split left/right; `SUPER + Ctrl + Left/Right` move scrolling column left/right; `SUPER + Ctrl + Up/Down` cycle column width preset; `SUPER + Scroll` *(+ `Ctrl`)* switch/move workspace; `SUPER + Left/Right-Drag` (`floating-de.lua`) drag/resize.
- **Control Center (`noctalia-binds.lua`)**: `SUPER + Ctrl + C` Control Center, `P` Power, `A` Audio, `B` Bluetooth, `W` Network, `D` Display, `H` System Resources, `R` Calendar & Reminders.
- **Notifications (`noctalia-binds.lua`)**: `SUPER + ,` clear active, `SUPER + Alt + ,` invoke latest, `SUPER + Ctrl + ,` toggle DND, `SUPER + Shift + ,` clear history, `SUPER + Shift + Alt + ,` open notification panel.
- **Hardware / Media (`noctalia-binds.lua`, locked)**: `XF86Audio{Raise,Lower}Volume` *(+ `Alt` for `±1%`)*, `XF86Audio{Mute,MicMute}`, `XF86Audio{Play,Pause,Next,Prev}` *(+ `Alt`/`Alt+Shift` on Play)*, `XF86MonBrightness{Up,Down}` *(+ `Shift` for `100%`/`1%`)*, `XF86KbdBrightness{Up,Down}`, `XF86KbdLightOnOff`, `XF86PowerOff`.

</details>

---

## Repository Layout

```text
Forge/
├── deploy.py                              # 16-stage interactive CachyOS / Arch / Omarchy deployer
├── pyproject.toml                         # Project metadata (python >= 3.11, rich, httpx) & basedpyright config
├── README.md                              # Project documentation
└── payload/
    ├── cachyos-limine-omarchy-setup.md    # Standalone CachyOS Limine Tokyo Night theming runbook
    ├── apps/brave/
    │   └── brave-origin-flags.conf        # Wayland / Ozone / extension flags for Brave Origin
    ├── desktop/
    │   ├── fastfetch/                     # config.jsonc + 7 Pokemon/anime PNG logos in images/
    │   ├── hypr/                          # hyprland.lua, noctalia.lua, xdph.conf, .luarc.json, stylua.toml, modules/*
    │   ├── noctalia/                      # config.toml + 10 JSON files in palettes/
    │   └── uwsm/                          # Wayland session env & env.d/10-locale
    ├── editors/
    │   ├── nvim/                          # Modular lazy.nvim config (init.lua, lazy-lock.json, lua/{core,plugins}/, docs/)
    │   └── zed/                           # settings.json & keymap.json
    ├── fonts/
    │   └── Electroharmonix.otf            # Local CC0 display font deployed alongside 28 fetched families
    ├── pictures/
    │   ├── avatars/                       # 7 avatar images
    │   ├── icons/                         # cachyos-outline.svg & cachyos-symbolic.svg
    │   └── wallpapers/                    # 22 curated wallpapers
    ├── scripts/                           # Interactive fzf/gum TUI & utility scripts (aur, pacman, flatpak, pkg-remove, image-converter, battery-drainer)
    ├── shell/
    │   ├── bash/bashrc                    # Bash fallback config
    │   ├── fish/                          # config.fish, conf.d/, completions/, functions/fisher.fish, fish_variables
    │   ├── zsh/                           # zshrc, zsh_plugins.txt, completions/{_fd,_mise,_rg,omarchy.zsh}
    │   └── starship.toml                  # Shared Starship prompt config
    ├── system/
    │   ├── keyd/default.conf              # CapsLock -> Esc (tap) / Ctrl (hold); Shift+CapsLock -> CapsLock
    │   ├── libinput/local-overrides.quirks # Treats keyd virtual keyboard as internal for palm rejection
    │   ├── paru/paru.conf                 # Paru AUR helper defaults & bat PKGBUILD viewer
    │   └── tuning/                        # desktop/, makepkg/, power/, scx/, sleep/, sysctl/, systemd/, tmpfiles/, udev/
    ├── terminals/
    │   ├── ghostty/config.ghostty         # Ghostty config (Noctalia theme, wallpaper overlay, CSI-u binds)
    │   ├── kitty/kitty.conf               # Kitty config (remote control socket, slanted tabs, themes/noctalia.conf)
    │   └── kmscon/kmscon.conf             # TTY kmscon GPU console config
    └── backups/                           # Historical deploy.py snapshots, macos-app-icons/, and legacy omarchy/ configs
```

---

## Symlink & Payload Map

### User & System Symlinks / Copies (`deploy.py`)

| Source (`payload/...`) | Target | Mode |
| :--- | :--- | :--- |
| `shell/zsh/zshrc` | `~/.zshrc` | Symlink |
| `shell/zsh/zsh_plugins.txt` | `~/.zsh_plugins.txt` | Symlink |
| `shell/zsh/completions` | `~/.zsh/completions` | Symlink (dir) |
| `shell/bash/bashrc` | `~/.bashrc` | Symlink |
| `shell/fish` | `~/.config/fish` | Symlink (dir) |
| `shell/starship.toml` | `~/.config/starship.toml` | Symlink |
| `terminals/ghostty/config.ghostty` | `~/.config/ghostty/config.ghostty` | Symlink |
| `terminals/kitty/kitty.conf` | `~/.config/kitty/kitty.conf` | Symlink |
| `editors/nvim` | `~/.config/nvim` | Symlink (dir) |
| `editors/zed/keymap.json` | `~/.config/zed/keymap.json` | Symlink |
| `editors/zed/settings.json` | `~/.config/zed/settings.json` | Symlink |
| `desktop/hypr` | `~/.config/hypr` | Symlink (dir) |
| `desktop/uwsm/env` | `~/.config/uwsm/env` | Symlink |
| `desktop/fastfetch` | `~/.config/fastfetch` | Symlink (dir) |
| `desktop/noctalia` | `~/.config/noctalia` | Symlink (dir) |
| `scripts` | `~/.config/custom-scripts` | Symlink (dir) |
| `system/paru/paru.conf` | `~/.config/paru/paru.conf` | Symlink |
| `pictures/avatars` | `~/Pictures/avatars` | Symlink (dir) |
| `pictures/icons` | `~/Pictures/icons` | Symlink (dir) |
| `pictures/wallpapers` | `~/Pictures/wallpapers` | Symlink (dir) |
| `terminals/kmscon/kmscon.conf` | `/etc/kmscon/kmscon.conf` | Copy (`sudo`, `0644`) |
| `system/keyd/default.conf` | `/etc/keyd/default.conf` | Copy (`sudo`, `0644`) |
| `system/libinput/local-overrides.quirks` | `/etc/libinput/local-overrides.quirks` | Copy (`sudo`, `0644`) |
| `apps/brave/brave-origin-flags.conf` | `~/.config/brave-origin-flags.conf` | Copy |
| `fonts/Electroharmonix.otf` | `~/.local/share/fonts/Electroharmonix/Electroharmonix.otf` | Copy |

> `step_symlink()` also creates system/host convenience links: `/run/media/<user>` → `~/Drives` (if present), `~/.local/share/Trash/files` → `~/Trash`, and `/usr/lib/systemd/system/kmsconvt@.service` → `/etc/systemd/system/autovt@.service` (`sudo`).
> Standalone assets **not** auto-deployed: [`payload/cachyos-limine-omarchy-setup.md`](payload/cachyos-limine-omarchy-setup.md) (manual Limine guide), [`payload/desktop/uwsm/env.d/10-locale`](payload/desktop/uwsm/env.d/10-locale), and [`payload/backups/`](payload/backups/).

---

## System Tuning & Utility Scripts

<details>
<summary><strong>Root Drop-In Mappings (<code>payload/system/tuning/</code>)</strong></summary>

| Category | Payload Source | Target | Condition |
| :--- | :--- | :--- | :--- |
| **Power (PWR-12)** | `power/power-policy-apply` | `/usr/local/bin/power-policy-apply` (`0755`) | Battery present |
| | `power/85-power-policy.rules` | `/etc/udev/rules.d/85-power-policy.rules` | Battery present |
| | `power/power-policy-boot.service` | `/etc/systemd/system/power-policy-boot.service` | Battery present |
| | `power/10-wifi-powersave` | `/etc/NetworkManager/dispatcher.d/10-wifi-powersave` (`0755`) | Battery + `NetworkManager` |
| **Sysctl & Dev** | `sysctl/90-network-tuning.conf` | `/etc/sysctl.d/90-network-tuning.conf` | Always (BBR, FQ, MTU probing, ARP) |
| | `sysctl/90-file-watchers.conf` | `/etc/sysctl.d/90-file-watchers.conf` | Always (`524288` inotify watches) |
| | `systemd/10-disable-multicast.conf` | `/etc/systemd/resolved.conf.d/10-disable-multicast.conf` | `systemd-resolved.service` |
| | `makepkg/parallel.conf` | `/etc/makepkg.conf.d/parallel.conf` | No existing `MAKEFLAGS=` |
| | `systemd/plocate-ac-only.conf` | `/etc/systemd/system/plocate-updatedb.service.d/ac-only.conf` | `plocate-updatedb.service` |
| **Sleep & Desktop** | `sleep/unmount-fuse` | `/etc/systemd/system-sleep/unmount-fuse` (`0755`) | Non-Omarchy + `fusermount3` |
| | `desktop/mpv.conf` | `/etc/mpv/mpv.conf` | Intel GPU (`hwdec=auto-safe`) |
| | `desktop/10-omarchy-wayland` | `/etc/uwsm/env.d/10-omarchy-wayland` | `Hyprland` or non-Omarchy |
| **Arch Parity** | `systemd/90-zram-omarchy.conf` | `/etc/systemd/zram-generator.conf.d/90-omarchy.conf` | Arch + no native zram conf |
| | `tmpfiles/omarchy-zswap.conf` | `/etc/tmpfiles.d/omarchy-zswap.conf` | Arch + no `30-zram.rules` |
| | `sysctl/99-omarchy-vm.conf` | `/etc/sysctl.d/99-omarchy-vm.conf` | Arch + no CachyOS sysctl |
| | `systemd/10-omarchy-oomd.conf` | `/etc/systemd/oomd.conf.d/10-omarchy.conf` | Arch + PSI + no CachyOS oomd |
| | `systemd/10-oomd-app-slice.conf` | `/etc/systemd/user/app.slice.d/10-oomd.conf` | Arch + PSI + no CachyOS oomd |
| | `udev/60-io-scheduler.rules` | `/etc/udev/rules.d/60-io-scheduler.rules` | Arch + no `60-ioschedulers.rules` |
| | `systemd/10-faster-shutdown.conf` | `/etc/systemd/system.conf.d/10-faster-shutdown.conf` | Arch + no `00-timeout.conf` |
| | `systemd/20-nofile.conf` | `/etc/systemd/system.conf.d/20-nofile.conf` | Arch + no `10-limits.conf` |
| **Opt-In Flags** | `tmpfiles/asus-battery-charge-limit.conf` | `/etc/tmpfiles.d/asus-battery-charge-limit.conf` | `--battery-charge-limit 80` + ASUS `BAT0` |
| | `desktop/hypridle.conf` | `/etc/xdg/hypr/hypridle.conf` | `--with-idle-lock` (if no Noctalia) |
| | `systemd/10-journal-size.conf` | `/etc/systemd/journald.conf.d/10-size-limit.conf` | `--with-storage-retention` (non-CachyOS) |
| | `systemd/10-coredump-size.conf` | `/etc/systemd/coredump.conf.d/10-size-limit.conf` | `--with-storage-retention` (non-CachyOS) |
| | `scx/default-scx` | `/etc/default/scx` | `--experimental-scx` + `sched_ext` |

</details>

### Interactive Utility Scripts (`payload/scripts/`)

Symlinked to `~/.config/custom-scripts`:

| Script | Purpose | Key Dependencies |
| :--- | :--- | :--- |
| [`pacman.sh`](payload/scripts/pacman.sh) | Official-repo package search & installer (`cachyos`/`core`/`extra` weighted) | `pacman`, `fzf`, `bat`, `gum`, `awk` |
| [`aur.sh`](payload/scripts/aur.sh) | Interactive AUR package browser & installer (`-bin`/normal/`-git` weighted) | `yay`, `fzf`, `bat`, `gum`, `awk` |
| [`pkg-remove.sh`](payload/scripts/pkg-remove.sh) | Interactive explicit-package uninstaller (`pacman -Rns`) | `yay`, `pacman`, `fzf`, `bat`, `gum` |
| [`quick-pkg-remover.sh`](payload/scripts/quick-pkg-remover.sh) | Minimal explicit-package `fzf` → `pacman -Rns` one-liner | `yay`, `pacman`, `fzf` |
| [`flatpak.sh`](payload/scripts/flatpak.sh) | Cached 24h Flathub remote browser & installer | `flatpak`, `fzf`, `bat`, `gum`, `awk` |
| [`image-converter.sh`](payload/scripts/image-converter.sh) | Batch lossless PNG converter with filename sanitization & collision handling | `magick`, `identify`, `gum` |
| [`battery-drainer.sh`](payload/scripts/battery-drainer.sh) | CPU load generator for battery discharge testing | `yes` |

For reproducing the Tokyo Night Limine bootloader splash and bitmap console fonts on CachyOS, see [`payload/cachyos-limine-omarchy-setup.md`](payload/cachyos-limine-omarchy-setup.md).
