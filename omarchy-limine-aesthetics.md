# Omarchy Limine Bootloader Aesthetics & Configuration Guide

A complete, unambiguous technical specification of Omarchy's Limine bootloader visual design, layout mechanics, color system, wallpaper integration, and boot-chain handoff—captured directly from this system (`limine 12.9.6-1`, `limine-mkinitcpio-hook 1.40.0-3`, `limine-snapper-sync 1.32.1-2`, and Omarchy runtime configs).

Designed so both humans and AI agents can reproduce, customize, or automate Omarchy's signature centered minimalist aesthetic with zero guesswork.

---

## 1. Visual Design Philosophy

Omarchy's Limine boot screen achieves its signature **minimalist, centered, low-noise aesthetic** through deliberate restraint rather than heavy graphical skins:

1. **Unified Matte Canvas (`#1a1b26`)**: Both `term_background` and `backdrop` are set to Tokyo Night's deep navy-slate (`1a1b26`), with `term_margin` and `term_margin_gradient` left at `0` (their no-wallpaper defaults). Because the terminal box and screen backdrop share the exact same color, there is **no visible window border or seam**—the entire display becomes one seamless dark surface.
2. **Monochrome Sage-Green Chrome (`#9ece6a`)**: The top branding title (`Omarchy Bootloader`), keyboard help bar, and auto-boot countdown digit are all pinned to a single muted Tokyo Night green (`9ece6a`), avoiding bright cyan/neon defaults or jarring multi-color headers.
3. **Crisp Cool-White Entry Typography (`#c0caf5`)**: Both normal and bright foreground text are pinned to `#c0caf5`, with subtle `#24283b` (`term_background_bright`) selection contrast.
4. **Centered Built-In Layout**: Limine centers its top branding string, keybinding help line, and countdown timer horizontally, while framing the boot entry tree symmetrically with clean 2-space indentation (`/+Omarchy` expanded by default, `/Snapshots` collapsed).
5. **Silent Visual Continuity into Plymouth**: Kernel parameters suppress text console noise and cursor blink, handing off from Limine's `#1a1b26` screen straight into Omarchy's Plymouth theme (`ConsoleLogBackgroundColor=0x1a1b26`, centered logo/prompt).

> [!IMPORTANT]
> **Static Boot Palette**: `omarchy-theme-set` (desktop theme switching) updates terminals, Hyprland, icons, and optionally Plymouth (`omarchy-plymouth-set-by-theme`), but **never modifies `limine.conf`**. Limine always uses Omarchy's canonical **Tokyo Night Dark** palette unless you manually customize `limine.conf` or reset it with `omarchy-refresh-limine`.

---

## 2. System Inventory & Exact Captured Configs

### 2.1 Installed Boot Stack (Observed on This Machine)

| Component | Package / Version | Role |
| :--- | :--- | :--- |
| Bootloader | `limine` `12.9.6-1` | EFI bootloader (`/usr/share/limine/BOOTX64.EFI` → `/efi/EFI/limine/limine_x64.efi`) |
| Entry & UKI Generator | `limine-mkinitcpio-hook` `1.40.0-3` | Provides `limine-entry-tool`, `limine-mkinitcpio`, `limine-update` |
| Snapshot Integration | `limine-snapper-sync` `1.32.1-2` | Maintains `/Snapshots` entries + `/efi/<machine-id>/limine_history/` |
| Boot Spec Docs | `/usr/share/doc/limine/CONFIG.md` | Authoritative Limine `12.9.6` config specification |
| Omarchy Limine Template | `/usr/share/omarchy/default/limine/limine.conf` | Canonical upstream Omarchy `limine.conf` header |
| Live Boot Config | `/efi/limine.conf` | Active ESP config on this computer (`ESP_PATH="/efi"`) |

### 2.2 Canonical Omarchy Template (`/usr/share/omarchy/default/limine/limine.conf`)

```ini
### Read more at config document: https://github.com/limine-bootloader/limine/blob/trunk/CONFIG.md
timeout: 5
quiet: yes
default_entry: 2
interface_branding: Omarchy Bootloader
interface_branding_color: 9ece6a
interface_help_color: 9ece6a
interface_help_color_bright: 9ece6a
hash_mismatch_panic: no

term_background: 1a1b26
backdrop: 1a1b26

# Terminal colors (Tokyo Night palette)
term_palette: 15161e;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;a9b1d6
term_palette_bright: 414868;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;c0caf5

# Text colors
term_foreground: c0caf5
term_foreground_bright: c0caf5
term_background_bright: 24283b
```

### 2.3 Live System Config (`/efi/limine.conf`) vs. Canonical Template

On this computer, every single aesthetic, color, branding, and palette option in `/efi/limine.conf` is **byte-for-byte identical** to `/usr/share/omarchy/default/limine/limine.conf`. Only the boot-behavior lines differ:

| Option | Canonical Template | Live `/efi/limine.conf` | Effect |
| :--- | :--- | :--- | :--- |
| `timeout` | `5` | `10` | Wait 10s before auto-booting `default_entry` |
| `quiet` | `yes` | `no` | Always display the graphical Limine boot menu without needing a keypress |

> [!NOTE]
> Omarchy migration `/usr/share/omarchy/migrations/1791898365.sh` sets `timeout: 1` and `quiet: yes` on machines that had no active `timeout:` line, so a freshly migrated Omarchy machine may have `timeout: 1` and `quiet: yes` (pressing any key during the 1s window—or rebooting via `systemctl reboot --boot-loader-menu=`—reveals the menu). On this machine, `timeout: 10` and `quiet: no` keep the menu visible on every boot.

### 2.4 Related System Drop-Ins on This Machine

- **`/etc/default/limine`**:
  ```ini
  ESP_PATH="/efi"

  KERNEL_CMDLINE[default]+="root=UUID=b7a0a3c8-809e-4f65-9b22-d0240fff3a08 zswap.enabled=0 rootflags=subvol=@ rw rootfstype=btrfs"
  ENABLE_LIMINE_FALLBACK=no
  ```
  *(Note: `/usr/share/omarchy/default/limine/default.conf` uses `ESP_PATH="/boot"` for single-ESP `/boot` layouts; this machine uses `/efi`.)*
- **`/etc/limine-entry-tool.d/omarchy-defaults.conf`**:
  - `TARGET_OS_NAME="Omarchy"`
  - `CUSTOM_UKI_NAME="omarchy"`
  - `ENABLE_LIMINE_FALLBACK=yes` *(overridden to `no` by `/etc/default/limine`)*
  - `FIND_BOOTLOADERS=yes`
  - `BOOT_ORDER="linux-t2, linux-omarchy, linux-omarchy-*, *, *fallback, Snapshots"`
  - `MAX_SNAPSHOT_ENTRIES=6`
  - `SNAPSHOT_FORMAT_CHOICE=5` *(overridden to `2` in `/etc/limine-snapper-sync.conf`)*
  - `KERNEL_CMDLINE[default]+=" quiet splash loglevel=0 systemd.show_status=false rd.udev.log_level=0 vt.global_cursor_default=0"`
  - `KERNEL_CMDLINE[default]+=" initramfs_async=0"`
  - `KERNEL_CMDLINE[default]+=" systemd.tty.term.console=dumb"`
- **`/etc/limine-entry-tool.d/omarchy-uki.conf`**: `ENABLE_UKI=yes`
- **`/etc/limine-entry-tool.d/99-custom.conf`**: `BOOT_ORDER="linux-omarchy, linux-omarchy-*, *Windows*, *, *fallback, Snapshots"`
- **`/etc/limine-snapper-sync.conf`**: `RESTORE_METHOD=replace`, `LIMIT_USAGE_PERCENT=85`, `EXCLUDE_SNAPSHOT_ENTRIES="Windows*, windows*"`, `SNAPSHOT_FORMAT_CHOICE=2` (renders entries as `111 │ 2026-10-03 11:19:13`), default `SPACE_NUMBER=5`.
- **Custom Path/Service on This Machine**: `/etc/systemd/system/limine-reorder.path` watches `/efi/limine.conf` and triggers `/usr/local/bin/limine-reorder`, which promotes `//Snapshots` to top-level `/Snapshots` and moves it below `/Windows` (after `/Windows Boot Manager`).

---

## 3. Exact Color Scheme Specification (Tokyo Night Dark)

Limine accepts raw hex strings **without a leading `#`**.
- Most color keys use **`RRGGBB`** (6 hex digits).
- `term_background` uses **`TTRRGGBB`** (8 hex digits), where `TT` is **transparency** (`00` = 0% transparent / solid opaque, `80` = ~50% transparent, `ff` = 100% transparent). Providing 6 digits (`1a1b26`) parses as `001a1b26` (**fully opaque**).

### 3.1 Interface & Terminal Surface Colors

| Limine Key | Configured Value | Format | Visual Role in Boot Menu | Source in Tokyo Night (`colors.toml`) |
| :--- | :--- | :--- | :--- | :--- |
| `term_background` | `1a1b26` (`001a1b26`) | `TTRRGGBB` | Main terminal/menu canvas background (opaque) | `background = "#1a1b26"` |
| `backdrop` | `1a1b26` | `RRGGBB` | Outer screen/letterbox color behind margins or `centered` wallpaper | `background = "#1a1b26"` |
| `term_background_bright` | `24283b` | `RRGGBB` | Highlighted/selected entry row background & bright BG | `lighter_background = "#24283b"` |
| `term_foreground` | `c0caf5` | `RRGGBB` | Primary entry text & menu labels | `bright_foreground = "#c0caf5"` |
| `term_foreground_bright` | `c0caf5` | `RRGGBB` | Bright/selected text foreground | `bright_foreground = "#c0caf5"` |
| `interface_branding_color` | `9ece6a` | `RRGGBB` | Top centered `interface_branding` header text | `green = "#9ece6a"` |
| `interface_help_color` | `9ece6a` | `RRGGBB` | Centered keybinding help bar (`ARROWS`, `ENTER`, `E`, ...) | `green = "#9ece6a"` |
| `interface_help_color_bright` | `9ece6a` | `RRGGBB` | Auto-boot countdown seconds digit (`Booting automatically in N...`) | `green = "#9ece6a"` |

> [!TIP]
> **Why `interface_help_color_bright` is explicitly set**: Per `/usr/share/doc/limine/CONFIG.md`, if `interface_help_color_bright` is omitted, Limine automatically derives it by adding `0x55` to every RGB channel of `interface_help_color` (turning `9ece6a` into `f3ffbf`, a washed-out neon lime). Pinning `interface_help_color_bright: 9ece6a` keeps the branding, help text, and countdown digit visually uniform.

> [!NOTE]
> Limine accepts both American (`*_color`) and British (`*_colour`) spellings (`interface_branding_colour`, `interface_help_colour`, `interface_help_colour_bright`). Omarchy uses `*_color`.

### 3.2 ANSI 16-Color Terminal Palette (`term_palette` & `term_palette_bright`)

`term_palette` (colors 0–7) and `term_palette_bright` (colors 8–15) are semicolon-separated lists of 8 `RRGGBB` values with no spaces:

```ini
term_palette: 15161e;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;a9b1d6
term_palette_bright: 414868;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;c0caf5
```

| Index | ANSI Slot | `term_palette` (Normal 0–7) | `term_palette_bright` (Bright 8–15) | Aesthetic Note |
| :--- | :--- | :--- | :--- | :--- |
| 0 / 8 | Black / Dark Gray | `#15161e` (Deep Void) | `#414868` (Tokyo Night `muted`) | Used for dark UI accents & muted comments/borders |
| 1 / 9 | Red | `#f7768e` | `#f7768e` | Identical normal/bright saturation (errors/warnings) |
| 2 / 10 | Green | `#9ece6a` | `#9ece6a` | Signature Omarchy accent green |
| 3 / 11 | Yellow / Brown | `#e0af68` | `#e0af68` | Warm amber |
| 4 / 12 | Blue | `#7aa2f7` | `#7aa2f7` | Tokyo Night accent blue |
| 5 / 13 | Magenta | `#bb9af7` | `#bb9af7` | Tokyo Night bright magenta |
| 6 / 14 | Cyan | `#7dcfff` | `#7dcfff` | Soft sky cyan |
| 7 / 15 | Gray / White | `#a9b1d6` (`foreground`) | `#c0caf5` (`bright_foreground`) | Subtle contrast step for secondary vs primary text |

*(Notice that Omarchy deliberately keeps slots 1–6 and 9–14 identical so Limine's built-in config editor and status messages never shift hue abruptly.)*

---

## 4. Alignment, Layout, Margins, Typography & Menu Structure

### 4.1 Does `limine.conf` Have an `alignment` Option?

**No.** Per `/usr/share/doc/limine/CONFIG.md` (Limine `12.9.6`), there is **no `align` or `alignment` configuration key** in `limine.conf`.

Instead, Omarchy's centered, balanced layout comes from **how Limine's graphical renderer (`gterm` + `menu`) works by default** combined with Omarchy's specific config omissions and tree structure:

1. **Automatic Horizontal Centering of Chrome**:
   - `interface_branding` (`Omarchy Bootloader`) is automatically **horizontally centered** at the top of the screen.
   - The keybinding help hint (`Arrow Keys`, `Enter`, `E` to edit, etc.) and the `Booting automatically in N...` prompt are also **horizontally centered** below the branding header.
   - To keep the header clean without disabling navigation, Omarchy leaves `interface_help_hidden` unset (default visible). If you want an *ultra*-minimalist header showing only `Omarchy Bootloader` (or nothing at all), set `interface_help_hidden: yes` (or `interface_branding: ` with an empty value).
2. **Seamless Marginless Canvas (No Wallpaper Mode)**:
   - `term_margin` defaults to **`0` px** when no `wallpaper` is set (vs. `64` px when a wallpaper is active).
   - `term_margin_gradient` defaults to **`0` px** when no `wallpaper` is set (vs. `4` px when a wallpaper is active).
   - Because `term_background` (`1a1b26`) equals `backdrop` (`1a1b26`), the terminal region blends invisibly into the full display.
3. **Automatic HiDPI Font & Glyph Scaling**:
   - Omarchy intentionally omits `term_font`, `term_font_size`, `term_font_scale`, and `term_font_spacing` so Limine uses its crisp built-in **8×16 Code Page 437** bitmap font with automatic resolution-aware scaling:
     - Display `< 2560×1440` → `1x1`
     - Display `>= 2560×1440` and `< 5120×2880` → `2x2`
     - Display `>= 5120×2880` → `4x4`
   - `term_font_spacing` defaults to `1` px horizontal spacing between glyphs (valid range `0`–`8`).
   - If you ever want custom scaling (e.g., larger text on a 1080p panel or slightly smaller text on 1440p), set `term_font_scale: 2x2` or `1x1` explicitly. Each factor must be `1`–`8`.
   - If you supply a custom `term_font`, it **must** be a raw 256-glyph CP437 bitmap font with width `8` (e.g., `8x16` = 4096 bytes); Limine rejects any width other than `8`.
4. **Menu Tree Hierarchy, Expansion & Indentation**:
   - `/+Omarchy`: The `+` prefix tells Limine to render the `Omarchy` directory **expanded by default**, showing `linux-omarchy` and `linux` immediately on boot without needing an extra keypress.
   - `default_entry: 2`: Limine counts entries **1-based** in top-to-bottom display order (`1` = `/+Omarchy` directory header, `2` = `//linux-omarchy`), so index `2` highlights and auto-boots the primary Omarchy kernel.
   - Entry formatting indentation in `/efi/limine.conf` (purely cosmetic in source, ignored visually by Limine's tree renderer): `SPACE_NUMBER=2` (default) for OS/kernel entries (`limine-entry-tool`), `SPACE_NUMBER=5` for `/Snapshots` (`limine-snapper-sync`).
   - `SNAPSHOT_FORMAT_CHOICE=2` in `/etc/limine-snapper-sync.conf` formats snapshot titles cleanly with a box-drawing separator (`//7 │ 2026-10-03 11:19:13`) rather than verbose `ID=7` labels.

### 4.2 Relevant Layout & Quietness Options Reference (`CONFIG.md` v12.9.6)

| Option | Omarchy Default | Live Machine | Behavior |
| :--- | :--- | :--- | :--- |
| `timeout` | `5` | `10` | Seconds before auto-boot (`0` = instant, `no` = disable auto-boot) |
| `quiet` | `yes` | `no` | `yes` suppresses screen output during `timeout` until a key is pressed |
| `terse` | unset (`no`) | unset (`no`) | Set `terse: yes` to also suppress `"Loading kernel"` / `"Loading module"` text after selecting an entry |
| `interface_resolution` | unset (auto) | unset (auto) | Force menu resolution as `<width>x<height>` (e.g., `1920x1080` or `2560x1440`); does not affect OS |
| `interface_rotation` | unset (`0`) | unset (`0`) | Screen rotation: `0`, `90`, `180`, or `270` |
| `interface_help_hidden` | unset (`no`) | unset (`no`) | Set `yes` to hide the top keybindings line |
| `mouse` | unset (`yes`) | unset (`yes`) | Pointer support (`no` disables mouse cursor/hover in boot menu) |
| `hash_mismatch_panic` | `no` | `no` | Wait for `Y`/keypress instead of panicking on hash mismatch (forced `yes` if Secure Boot + enrolled hash) |

---

## 5. How to Add Wallpapers (While Preserving Omarchy Aesthetics)

### 5.1 Image Format & File Placement Rules

1. **Supported Formats ONLY**: **`BMP`, `PNG`, `JPEG`, `QOI`**.
   - **CRITICAL**: Limine does **NOT** support `.webp`! Many Omarchy desktop themes store wallpapers as `.webp` (e.g., `/usr/share/omarchy/themes/tokyo-night/backgrounds/*.webp`). You **must convert** `.webp` (or `.avif`) to `.png` or `.jpg` first:
     ```bash
     magick input.webp -resize 2560x1440^ -gravity center -extent 2560x1440 wallpaper.png
     ```
2. **Where to Store the Wallpaper**:
   - Limine can only read filesystems it has built-in drivers for (**FAT12/16/32** and **ISO9660**—it cannot read Btrfs `/` or `/home`).
   - Always place wallpapers on your **ESP** (`$ESP_PATH`, which is `/efi` on this machine, or `/boot` on standard `/boot` ESP layouts), e.g.:
     - `/efi/wallpaper.png` (referenced as `boot():/wallpaper.png`)
     - or `/efi/EFI/limine/wallpaper.png` (referenced as `boot():/EFI/limine/wallpaper.png`)
   - **8.3 Filename Tip**: Per `CONFIG.md`, on FAT volumes names fitting 8.3 short form are matched case-insensitively, while longer filenames are matched **case-sensitively**. Using short lowercase names like `boot():/wall.png` or `boot():/bg.jpg` avoids any case-mismatch surprises.
3. **Random Wallpaper Rotation**:
   - You may specify **multiple** `wallpaper:` lines in the global section; Limine randomly picks one on each boot:
     ```ini
     wallpaper: boot():/bg1.png
     wallpaper: boot():/bg2.png
     ```

### 5.2 Critical Interaction: `wallpaper`, `term_background`, `term_margin`, and `backdrop`

This is the single biggest trap when adding a wallpaper to an Omarchy `limine.conf`:

1. **Why Opaque `term_background: 1a1b26` Hides Most of Your Wallpaper**:
   - In Omarchy's default config, `term_background: 1a1b26` has **no `TT` prefix**, which means `TT = 00` (**0% transparency = fully solid `#1a1b26`**).
   - The moment you add `wallpaper: ...`, Limine automatically changes two defaults:
     - `term_margin` switches from `0` → **`64` px**
     - `term_margin_gradient` switches from `0` → **`4` px**
   - Because `term_background` is still `001a1b26` (solid), you will see a **solid `#1a1b26` box** covering the entire center of your screen with only a 64px strip of wallpaper peeking around the edges!

2. **How to Fix It (`TTRRGGBB` Transparency)**:
   - Prepend a two-hex-digit transparency value `TT` to `1a1b26`:
     - `term_background: 601a1b26` → ~38% transparent (dark, high-contrast Tokyo Night glass card; best for bright wallpapers)
     - `term_background: 801a1b26` → **50% transparent** (matches Limine's native wallpaper-mode `80000000` balance, tinted with Tokyo Night `#1a1b26`)
     - `term_background: b01a1b26` → ~69% transparent (light Tokyo Night haze; best for dark/moody wallpapers)
     - `term_background: ff1a1b26` → **100% transparent** (no card fill at all—text floats directly over the wallpaper)

3. **How `wallpaper_style` + `backdrop` Work Together**:
   - `wallpaper_style: stretched` *(Limine default)*: Stretches the image to fill the entire display. Pre-crop the image to your screen's aspect ratio so it doesn't distort.
   - `wallpaper_style: centered`: Draws the image centered at its native pixel dimensions; any uncovered border/letterbox area is filled with `backdrop: 1a1b26` (already present in Omarchy's template!). Ideal for centered logos, artwork, or 16:9 images on ultrawide monitors.
   - `wallpaper_style: tiled`: Tiles the image across the screen (good for subtle dark grid/noise textures).

4. **Framing the Centered Menu Card (`term_margin` & `term_margin_gradient`)**:
   - `term_margin: 64` + `term_margin_gradient: 4` *(default whenever `wallpaper` is set)*: Creates a centered terminal pane inset 64px from every edge with a soft 4px alpha fade at the card boundary.
   - `term_margin: 120` + `term_margin_gradient: 16`: More breathing room for the wallpaper around a compact centered card with a smooth 16px vignette fade.
   - `term_margin: 0` + `term_margin_gradient: 0`: Full-screen uniform Tokyo Night wash (`term_background: 801a1b26`) over the entire wallpaper with zero frame edge. *(Note: `term_margin_gradient` is clamped to `term_margin`.)*

---

## 6. Ready-to-Use Configuration Presets

All presets below belong **at the top of `$ESP_PATH/limine.conf` (before the first `/...` entry)**. Do not delete or alter the `/+Omarchy`, `/Windows`, or `/Snapshots` entries below them.

### Preset A: Pure Omarchy Default (Matte Centered Minimalism, No Wallpaper)

```ini
### Read more at config document: https://github.com/limine-bootloader/limine/blob/trunk/CONFIG.md
timeout: 10
quiet: no
default_entry: 2
interface_branding: Omarchy Bootloader
interface_branding_color: 9ece6a
interface_help_color: 9ece6a
interface_help_color_bright: 9ece6a
hash_mismatch_panic: no

term_background: 1a1b26
backdrop: 1a1b26

# Terminal colors (Tokyo Night palette)
term_palette: 15161e;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;a9b1d6
term_palette_bright: 414868;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;c0caf5

# Text colors
term_foreground: c0caf5
term_foreground_bright: c0caf5
term_background_bright: 24283b
```
*(Set `timeout: 5` and `quiet: yes` for Omarchy's stock silent-until-keypress behavior.)*

### Preset B: Omarchy Tokyo Night Translucent Card Over Wallpaper (Recommended)

Gives you a crisp, centered 64px-inset translucent Tokyo Night surface (`801a1b26`) with a subtle 8px edge fade over your wallpaper:

```ini
timeout: 10
quiet: no
default_entry: 2
interface_branding: Omarchy Bootloader
interface_branding_color: 9ece6a
interface_help_color: 9ece6a
interface_help_color_bright: 9ece6a
hash_mismatch_panic: no

wallpaper: boot():/wallpaper.png
wallpaper_style: stretched
backdrop: 1a1b26
term_margin: 64
term_margin_gradient: 8

term_background: 801a1b26

# Terminal colors (Tokyo Night palette)
term_palette: 15161e;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;a9b1d6
term_palette_bright: 414868;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;c0caf5

# Text colors
term_foreground: c0caf5
term_foreground_bright: c0caf5
term_background_bright: 24283b
```

### Preset C: Centered Emblem / Artwork Wallpaper on Matte `#1a1b26`

Best when you want a centered logo or smaller artwork surrounded by Omarchy's `#1a1b26` canvas, with floating borderless text (`ff1a1b26`):

```ini
timeout: 10
quiet: no
default_entry: 2
interface_branding: Omarchy Bootloader
interface_branding_color: 9ece6a
interface_help_color: 9ece6a
interface_help_color_bright: 9ece6a
hash_mismatch_panic: no

wallpaper: boot():/logo-bg.png
wallpaper_style: centered
backdrop: 1a1b26
term_margin: 64
term_margin_gradient: 0

term_background: ff1a1b26

# Terminal colors (Tokyo Night palette)
term_palette: 15161e;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;a9b1d6
term_palette_bright: 414868;f7768e;9ece6a;e0af68;7aa2f7;bb9af7;7dcfff;c0caf5

# Text colors
term_foreground: c0caf5
term_foreground_bright: c0caf5
term_background_bright: 24283b
```

### Preset D: Full-Bleed Darkened Wallpaper (Zero Frame, Subtle Scrim)

Covers the whole screen with a uniform ~45% Tokyo Night dark tint over the wallpaper, keeping high text contrast with zero card border:

```ini
wallpaper: boot():/wallpaper.jpg
wallpaper_style: stretched
backdrop: 1a1b26
term_margin: 0
term_margin_gradient: 0
term_background: 701a1b26
```

---

## 7. Boot-Chain Continuity (Limine → Kernel → Plymouth)

Omarchy's minimalist aesthetic doesn't stop at Limine—the next stage seamlessly matches `#1a1b26` and centered geometry:

1. **Kernel Command Line (`/etc/limine-entry-tool.d/omarchy-defaults.conf`)**:
   ```text
   quiet splash loglevel=0 systemd.show_status=false rd.udev.log_level=0 vt.global_cursor_default=0
   ```
   - Suppresses kernel/systemd/udev boot logs and hides the blinking VT cursor (`vt.global_cursor_default=0`), preventing text flashes between Limine and Plymouth.
2. **Plymouth Theme (`/usr/share/omarchy/default/plymouth/omarchy.plymouth` & `omarchy.script`)**:
   - `ConsoleLogBackgroundColor=0x1a1b26`
   - `Window.SetBackgroundTopColor(0.101, 0.105, 0.149)` and `Window.SetBackgroundBottomColor(0.101, 0.105, 0.149)` (exact floating-point equivalent of `#1a1b26`: `26/255 = 0.102`, `27/255 = 0.106`, `38/255 = 0.149`)
   - `layout()` dynamically centers `logo.sprite`, LUKS password `entry.sprite` + `lock.sprite`, and `progress_box`/`progress_bar` using `Window.GetWidth() / 2` and `Window.GetHeight() / 2`.

---

## 8. Agent & Maintainer Guardrails (Critical Pitfalls)

When writing scripts or instructions that modify Limine configs on Omarchy systems, enforce every rule below:

1. **Detect `ESP_PATH` Dynamically—Never Hardcode `/boot`**:
   - Read `ESP_PATH` from `/etc/default/limine` (defaulting to `/boot` only if unset). On this machine `ESP_PATH="/efi"`.
   - **Warning**: `/usr/share/omarchy/bin/omarchy-refresh-limine` hardcodes `/boot/limine.conf`—do **not** run it blindly on systems with `ESP_PATH="/efi"`.
2. **Global Options MUST Come Before the First `/Entry`**:
   - Any global option (`timeout`, `quiet`, `wallpaper`, `term_*`, `interface_*`, `backdrop`) placed after the first `/...` menu entry is parsed as a local option and **ignored**.
3. **Preserve `limine-entry-tool` & `limine-snapper-sync` Markers**:
   - Never strip `comment: machine-id=<id>`, `comment: kernel-id=<id>`, `comment: order-priority=...`, or `/Snapshots` blocks. Both `limine-entry-tool` and `limine-snapper-sync` preserve global options above the first `/` entry during `limine-update` and snapshot syncs, and rely on `machine-id` comments to update entries in-place.
   - Do not use `KERNEL_CMDLINE[default]=...` in `/etc/default/limine`; always use `+=` so `/etc/limine-entry-tool.d/omarchy-defaults.conf` is preserved.
4. **Watch Out for `limine-reorder.path` (Present on This Machine)**:
   - `/etc/systemd/system/limine-reorder.path` watches `/efi/limine.conf` and triggers `/usr/local/bin/limine-reorder`, which promotes `//Snapshots` to `/Snapshots` after `/Windows`. Editing global options above `/+Omarchy` is safe and does not conflict with `limine-reorder`.
5. **ESP Permissions (`fmask=0077,dmask=0077`)**:
   - `/efi` is FAT32 mounted with `0077` permissions owned by `root:root`. Both reading and writing `/efi/limine.conf` or copying wallpapers into `/efi/` requires `sudo` / root privileges. Always create a backup (`cp /efi/limine.conf /efi/limine.conf.manual.bak`) before editing.
6. **Secure Boot & Config Hash Enrollment**:
   - Currently on this machine: Secure Boot is `disabled (setup)` and `ENABLE_ENROLL_LIMINE_CONFIG` is unset (`no`).
   - However, `/etc/boot/hooks/pre.d/10-limine-reset-enroll` and `/etc/boot/hooks/post.d/90-limine-enroll-config` are installed by `limine-mkinitcpio-hook`. If a target machine has Secure Boot active **and** `ENABLE_ENROLL_LIMINE_CONFIG=yes`:
     - Modifying `limine.conf` without re-enrolling (`sudo limine-enroll-config`) **will panic at boot**.
     - Wallpapers/fonts without a `#<blake2b>` hash suffix are silently skipped under enrolled Secure Boot (`USAGE.md`), though `hash_mismatch_panic` is forced to `yes` for kernels/modules. To hash a wallpaper explicitly:
       ```bash
       b2sum /efi/wallpaper.png
       # wallpaper: boot():/wallpaper.png#<128-char-blake2b-hex>
       ```
7. **Always Verify `limine.conf` Config Discovery Order**:
   - On UEFI, Limine searches `<EFI app dir>/limine.conf` (e.g., `/efi/EFI/limine/limine.conf`) **before** `/efi/limine.conf`. Ensure no stale duplicate `limine.conf` exists inside `/efi/EFI/limine/` or `/efi/EFI/BOOT/` that would shadow `/efi/limine.conf`.

---

## 9. Post-Edit Verification Checklist

Run these read-only checks after updating `limine.conf` or adding a wallpaper:

```bash
# 1. Confirm ESP path and verify no shadowing config exists in /efi/EFI/limine/
grep -E '^ESP_PATH=' /etc/default/limine
sudo find /efi -maxdepth 3 -iname 'limine.conf*'

# 2. Verify wallpaper file exists on ESP and is BMP/PNG/JPEG/QOI (NOT WebP)
file /efi/wallpaper.png  # via sudo if ESP is 0700

# 3. Verify all global aesthetic keys appear BEFORE the first menu entry (/+Omarchy)
sudo awk '/^\//{exit} {print}' /efi/limine.conf

# 4. If Secure Boot config enrollment is enabled on the target machine, re-enroll:
# sudo limine-enroll-config
```
