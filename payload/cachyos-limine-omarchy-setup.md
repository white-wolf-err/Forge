# CachyOS Limine → Omarchy Aesthetics & Atomic ASCII Art Setup Guide

A complete, self-contained technical runbook for reproducing this exact CachyOS Limine bootloader setup on a fresh machine. Designed so an AI agent or human can read this single file, understand **why** each decision was made, and apply the exact commands safely without breaking boot flags, kernel command lines, or snapshot entries.

---

## 1. Final Visual Design & Architecture

This setup adapts Omarchy's **Tokyo Night Dark** Limine aesthetic (Preset C: centered emblem on a `#1a1b26` canvas) to **CachyOS** (`limine 12.11.3-1`, `limine-mkinitcpio-hook 1.41.0-1`, `limine-snapper-sync 1.33.1-1`, `ESP_PATH="/boot"`):

| Element | Setting / Asset | Visual Result |
| :--- | :--- | :--- |
| **Canvas / Backdrop** | `backdrop: 1a1b26` + `term_background: ff1a1b26` | Seamless Tokyo Night `#1a1b26` surface (`ff` = 100% transparent terminal overlay so the centered emblem shows through with zero box border) |
| **Chrome & Branding** | `interface_branding: CachyOS Bootloader`, `*_color: 9ece6a` | Centered sage-green header, keybinding help bar, and countdown digit (setting `interface_help_color_bright: 9ece6a` prevents Limine from brightening it to neon lime) |
| **Typography** | `term_font: boot():/jbmono.fnt`, `term_font_size: 8x16` | Custom `8×16` CP437 bitmap (`4096` bytes) rasterized from `JetBrainsMonoNerdFontMono-Medium.ttf` (with `firacode.fnt` also generated as a drop-in alternative) |
| **Highlight & Text** | `term_foreground: c0caf5`, `term_background_bright: 24283b` | Cool white entry text + subtle `#24283b` Tokyo Night palette |
| **ASCII Emblem** | `wallpaper: boot():/atomic.png`, `wallpaper_style: centered` | `"Atomic"` (`Delta Corps Priest 1`, `561×112`) recolored to `#9ece6a` on `#1a1b26`, placed at `y = 258` on a `1920×1080` `PNG24` canvas so it sits **above** the centered boot menu |
| **Boot Behavior** | `timeout: 5`, `default_entry: 2`, `remember_last_entry: yes` | Preserved verbatim from CachyOS (`quiet` left unset so the menu always displays) |

---

## 2. Why Every Key Choice Was Made (Design Rationale & Gotchas)

Read this before modifying any step on a new machine:

1. **Why `atomic.png` is `1920×1080` instead of a tight `561×112` image**:
   - Limine 12.x centers the **entire boot menu tree** (`[-] CachyOS` … `EFI fallback`) both horizontally and vertically in the middle of the screen (`y ≈ 455–600` on `1920×1080`).
   - Using a cropped `561×112` image with `wallpaper_style: centered` places the `"Atomic"` art directly **behind/over** the boot menu entries, making text unreadable.
   - Compositing the `561×112` emblem onto a full-screen `1920×1080` `#1a1b26` canvas with `-gravity North -geometry +0+258` (`y = 258..370`) centers it cleanly in the empty vertical gap between the keybinding help bar (`y ≈ 64–175`) and the menu block (`y ≈ 455–600`).
2. **Why `PNG24:` TrueColor (`8-bit/color RGB`) is required**:
   - ImageMagick's `-colorspace Gray +level-colors` can produce an indexed 8-bit `Palette` (`colormap`) PNG by default. Always export with `PNG24:` (`8-bit/color RGB, non-interlaced`), matching CachyOS's stock `limine-splash.png`.
   - Also flatten alpha onto `#1a1b26` (`-alpha remove -alpha off`) so anti-aliased edges blend cleanly with `backdrop: 1a1b26`.
3. **Why `jbmono.fnt` / `firacode.fnt` are `8×16` CP437 bitmaps rasterized with `FT_LOAD_TARGET_LIGHT`**:
   - Per `/usr/share/doc/limine/CONFIG.md`, Limine **cannot** load `.ttf`/`.otf` fonts and **cannot** render grayscale anti-aliasing. `term_font` only accepts a raw 256-glyph **Code Page 437** 1-bit bitmap font of exact width **`8` pixels** (any other width is rejected and falls back to the built-in VGA font).
   - Testing `IosevkaTerm` at `8×20` (`FT_LOAD_TARGET_MONO`) produced overly tall/skinny `2.5:1` letters with uneven mono-hinting drops.
   - Rasterizing `JetBrainsMonoNerdFontMono-Medium.ttf` (or `FiraCodeNerdFontMono-Retina.ttf`) at `13×14` inside a standard `8×16` (`2:1`) cell using FreeType `FT_LOAD_TARGET_LIGHT` grayscale thresholding (`>= 110`) yields uniform `2px` vertical stems and crisp proportions, while synthesizing exact CP437 box-drawing (`─│┌┐└┘├┤┬┴┼`) and triangle (`►◄`) glyphs keeps tree connectors cleanly aligned.
   - Missing non-ASCII/card-suit control symbols in JetBrains Mono / Fira Code fall back automatically to `IosevkaTermNerdFontMono-Regular.ttf` during generation so all 256 CP437 slots remain valid.
4. **Why `8.3` lowercase filenames (`atomic.png`, `jbmono.fnt`, `firacode.fnt`)**:
   - On FAT32 ESPs, Limine matches 8.3 filenames case-insensitively while longer names are case-sensitive. Short lowercase names eliminate path surprises.
5. **Why `term_background: ff1a1b26` is mandatory with a wallpaper**:
   - Omitting the `TT` alpha prefix (e.g. `1a1b26`) defaults to `001a1b26` (100% opaque), which draws a solid `#1a1b26` box over the center of the display and hides `atomic.png`. Setting `ff1a1b26` makes the terminal background 100% transparent.
6. **Why no boot flags or entries are modified**:
   - Only global aesthetic lines **above** `comment: machine-id=<id>` (and before the first `/...` menu entry) are replaced. `limine-entry-tool` (`limine-update`) and `limine-snapper-sync` preserve global options above the first `/` entry and rely on `comment: machine-id=...` to update entries in-place.

---

## 3. Pre-Flight Checks (Always Run First)

Run these read-only checks on the target machine before making any changes:

```bash
# 1. Detect ESP mount path dynamically (CachyOS uses /boot; Omarchy reference uses /efi)
ESP_PATH=$(grep -E '^ESP_PATH=' /etc/default/limine | cut -d'"' -f2)
ESP_PATH="${ESP_PATH:-/boot}"
echo "ESP_PATH=$ESP_PATH"

# 2. Confirm no shadowing limine.conf exists inside EFI/limine/ or EFI/BOOT/
sudo find "$ESP_PATH" -maxdepth 3 -iname 'limine.conf*' -ls

# 3. Check Secure Boot & config hash enrollment status
bootctl status | grep -iE 'Secure Boot|Product'
grep -rnE 'ENABLE_ENROLL_LIMINE_CONFIG' /etc/default/limine /etc/limine* 2>/dev/null || true

# 4. Check primary display resolution (used to size wallpaper canvas)
head -n 2 /sys/class/drm/card*-*/modes 2>/dev/null
```

> [!CAUTION]
> **If `Secure Boot` is active AND `ENABLE_ENROLL_LIMINE_CONFIG=yes`**:
> 1. You **must** append `#<128-char-blake2b>` hashes (`b2sum`) to `wallpaper:` and `term_font:` paths or Limine will skip them.
> 2. You **must** run `sudo limine-enroll-config` after editing `limine.conf` or the system will panic on boot.
> On this reference CachyOS machine, Secure Boot was `disabled (setup)` and `#ENABLE_ENROLL_LIMINE_CONFIG=no` was commented out.

### Required Dependencies on Target Machine
- `imagemagick` (`magick`)
- `python3` (stdlib `ctypes` + `libfreetype.so.6` — no `Pillow` required)
- Fonts (check with `fc-list`):
  - `JetBrainsMonoNerdFontMono-Medium.ttf` (optional package e.g. `ttf-jetbrains-mono-nerd`)
  - `FiraCodeNerdFontMono-Retina.ttf` (optional package e.g. `ttf-firacode-nerd`)
  - `IosevkaTermNerdFontMono-Regular.ttf` (optional fallback for unused CP437 symbols)

---

## 4. Step 1 — Back Up Existing Config

```bash
ESP_PATH=$(grep -E '^ESP_PATH=' /etc/default/limine | cut -d'"' -f2)
ESP_PATH="${ESP_PATH:-/boot}"
sudo cp -p "$ESP_PATH/limine.conf" "$ESP_PATH/limine.conf.manual.bak"
```

---

## 5. Step 2 — Recreate the `"Atomic"` ASCII Art Wallpaper (`$ESP_PATH/atomic.png`)

The `"Atomic"` emblem (`Delta Corps Priest 1` style, `561×112` `PNG24`, already colored `#9ece6a` on `#1a1b26`) is embedded below as base64 so any agent can restore it without external files.

### 5.1 Decode the `561×112` `#9ece6a`-on-`#1a1b26` Emblem

```bash
cat <<'EOF' | base64 -d > /tmp/atomic-561x112.png
iVBORw0KGgoAAAANSUhEUgAAAjEAAABwCAIAAABglrZDAAAQ+0lEQVR42u2d328c1RXHZ9e7Wa9/
rH87jpPYuA5pYkWEHxVUqYTyQKtWaol4QDwQFVqqirzAE2+8ABIRqmjzAFX5B6gitRFUFRLqAz9S
pYqgiCYNQQqO6yTe2PGPjb2/f/cBAnHmnPHeu3fm3pn5fl4s3fWdM+fMuffcnbnz3cj4zr2Wyxx+
YuqRo9P29vWVUt9wJ9nl4tnl/Q+N2Nvz65Xuvm1klysX1yf299nbF+eyY1O9Sqyvr5R+96t/uh0u
jqkDA88cf0DI968+X9tz7yDZ5cSzZ1YWCrp80es7h0TW+SuMEniRdRHLaur2UxEO4fIgVRysczjM
ddz0eONqfnR3t71d1YiLuhojAADYgqAUJKCElmtSRPeZAmAOmEYBcIeWaxIGIQDfgiWaxyDgocGd
e3dIIADCgwcLVqyJQ4M7NQkJBEB4wBoUqCOm8Fg7704le+L29t6BbTKHA+FjcEdycKzL3j5C7fMx
ge139fSPJu3tuZuVxbms29a5EVer1GPbOsgusW3RWqVhb6+W6/EE0UVt5Cdn+slwcdZj8Wit2iAP
Vas2YnFiSa038n3DCbdNa7fuNipr0o9/uYfcC+hBioBgcM/DY+RrA/n1iu5To/nRkUlyP/TnH1z/
y+8vuG2dG3Fq98ErPOHHnpsRtS767of2yLttWrt1t8FecCAL7tgAAFSDmgRkwVNDAAKP58McNQkA
AACD57dD9NUkrLKB70DSAuAy+moSnkYA34GkBcBlhPfdje9JPXpsH/lR/wit2TewPUm2d6e82CPe
1UtbcbA+NtUj2mXm0GhqiNiIOTSW3L2v395eyFa7euPkodKzG+PTKXt7PMEuIIbG6Qhvn2A38j75
4sFyod669Ua9Ge2gp+STr53P3ChaIjz7+oNke4SZ9Du749yhYnHXC0U0yprgIj+xr5/zUTRcEiNu
eGeXJUjfEL2NeFtnB9dFIutErZMbxJ2t6428g++poU5RDVbOkcEdyiKvkM7kbRer2dICjpxphWtS
orNj194U+VEpXyPbo7Eo0+7FspObSR2sx8RP+MGf7eL2wYuqkmczZTLCxVyVPeFvX0bZnAodcbaM
jeyi05ez7rArt0O8KnAptHw1T7ZH2anJikTdzyLeAvcaUDwR3bWD9lE0XBIjblMhaW126B2kq0Js
G5tCnO8OWSdq3WEdZmbkHXxXOEwqpTrZLhF5hWwaia35Ss60Kt9PWlssjk8T8+/NpSL55l1urXLi
2BnyUJVSnVygNZvsUrrRaJLr2UNHJshXXnJrlRTzitm1Sxvk2xK5NZ1vyTTq7NOMpfncxL4+y5YK
6dms6Hsqerm5XCJTpZSrJZmvlX/9w4W1RWLxy6WQA1yXyZn+p166j+yymi6QOb+2WOTmWYVwI25l
ofBNPrQ8OyxfK5An7BD577JuMxJZx1rP18iXQy3LWrte2PE94yK/fDU/OdNPdsksit1LcCCXqZBf
lRysv/n82dU08S3tjpz/doKVmGl37kmJ/lIGOdOqrEnk++GWZdVrdHvTanIF32EtoIqm+ANriS4e
Yep5icK9tN9oNB26cKkikUJkFy6xHT6q8l1UhouxIuF4uUgv/B0irzDrWOv8OqxaNjHyHlmvCVuv
lusKh4mrYC84AAAAU0BNAkAFQfmqCoBeQl+TMJUAJWCbOAAqUPk8yZcomkoqxRqpVlmvBb/o6dXG
DgwKNdGbjSannRqNRshHRLVqg+xSLta7+yxVFLNVMeuFumXRjkg83OVUyZev5tdXSsqcBM5stRE0
9DVJEW+/eo5sP/zE1M67U8KH8xV6tbEDg0JN9Px65fjRj5Wc1V0HBn4juJnKgbde+ET0HR2Op1+5
X7QLp0r+zhsXP31/QZWPYAu2+hoQ+nt3AAAe3JIEHoOaBNQR/PuUAAQRk5YeqElAHSZlNgCgVUxa
Tfq2JmH6AwCAwOHbmmRSYQcAAKAE4X13Q7zkMKfUq1cXnNv2plYXXCHJbvqi6FVolrBOypE5w0Xe
QRdcQm5ZFImcl9CH5hLVwXeFkdfruwSjjIiwRM6TynXKfb9dif/UiQs3GLnhVvBGlVyUIXE1+kSS
mOuEa1JcXCdYry44N5mq1QVXCCe/rVehWcK6qASqU+T5I0nILYsikfMS+tBsovK+K4y8Xt8liDGS
4RI5z4VLre+3K/HHEm1dIO63DryJPIdDuDiSPSpq0uJcjvuI0wleXciTv9fgjcz23PnM9EFCpdgb
XfAPT86defeKvd1BdpcTMi9sVLlypVChmfOdsH7r3TdOG9shVRRYv4VCuWUOiZx3iDx3wumvsmSi
Sihzz39x01++S3D9Mh0uiZy/fpl+s1ut7wrJLBXJ35rxJvIcEuP97HvXzn20eEej0ndmBZ/x6JXZ
9kwX3AvZXS2BvFVTOY1kTuw5UHigje2JMrde32WMq4y8+AgNiu/asU+Pvt3jAAAAIHCgJgEAADAF
1CQAAACmAA1W46gbpdAciXx991qtdRBwttJ+BqGCm20a1M8moCYpIqLssefpU/OnT83b26cODIj+
3L0DogrNaq2DgIOCBG5DaLbxyb0781M8QDth/IoHSYKrDIByNo9cn9QkzAVgSzxIEvPXRkAUzC3a
2XwJfFKTAADADbDOMAzUJAAAAJZlRoVGTQIAAGBZZtzJFK5J0AXXhXKFZlUn1pWi1dhSjMS4A3K6
4Koc4fAm8iHRBVd1Yr7TBb+dwbFkK//GIacL3o5FLxGuSdAF14WxCs09/XSp5tYiDmjQBW+hN3TB
3fZdAt/pgm/qLn6St2OmLrgqoAtOoFAXXCF6FZrn/pt5+fEPyI+efPEgGWEJdWrXdcHtr5G1cLPC
m8hziSqhBw9dcKFD/e8CHS73dMHb+fEkY3XBHaYIIR1q6IL75oSdz8wDuMTyk0qx8lMNsTJ3qLWx
w+w7j5LfQMAeBwAAAKaAmiSFb+7NAgCAn9hckzDVtoip352BPEh+aTAcgDo2P09CbgFxKsUaKWRe
LTdkDqcLJL80KOdAHdAFB+3y9qvndJ8CACAgBOh5EhZrJoOrA4BpyI1Kl8dygGoS7r2YDK4OAKYh
NypdHssBqkkAAAB8DmoSAAAAU0BNkgJPRwAAwAViP/zFbvKDrt743geG7e3xBFvGJHTBn339QfKj
9OzG+DQhk9yoNzn9wdV0YWic0PHt7Kb3FralC67j6YhyheaVhYIGNxyR0wV32xFvIh8SXXBVF8vv
uuDprzakfZfTBTdwvJPEfv7b75MfXDy7vGsvMUiKuSp7LHFdcNKEZVnZTJn8KL9e4fQoG/Um2SWX
oYVToQvu4rlGJMu2Bl3wFoAuuNu+SwBdcCHrPtIFFw5No85ONkvztIzu6gItguuNzHbuZlnMetO6
dmlDrIsnOKsUk+3p2SzXxV2dYNnvkVzkCxvsSsgDwWNvIj93PiPqO2fdM11wVb5LcP0ybcXBOoec
Lng71tvXBRe17sEwUYXS50nB0AWPiHfRjqnnFXxCrE4dam3sMPvuMtjjAAAAwB3EbxmiJgEAAHAH
8a90qEkAhBXfPPYGISJGKjpbltWsB/qeJQAAQ/x2ZDeLArXEjh/9mPzg8BNTM4dGdZ8eAAB4AgqS
GeDeHQAAAFNATQIhAA9OAPAJqEkgBOC2DAAeoGLxh5pkBljIAwCcMX9ppeIMUZPMwPxsA2BLkMau
Eo6Va0y0QzTKBkZCF9wDD7t6aStt6YLrQEKleNRvOsHQBRfy3Thd8Iik7xL4Whe8TczUBR/fk3r0
2D7yo5Ovnc/caFVwT7gmOdRqCV1wV2P0jRVGQzcMuuAxv+kEQxdcyHfoggtZ5/BeF7xNzNQFT3R2
cL/z0BGPtP76F1uTPjw5d+bdK/b2yZn+p166j+yyNJ+b2Ndnb19dyI9NESuR3FrlxLEz5KEqpbro
uGo0muR3uENHJh45Ok1aTw0nyENdu7Sx/6ERssvW5+Ham3fOKsVk5NOz2T33DpJdzNQJ5iJf2Khy
v1GiXRdcVeTnzmemDxJdHHznrHumC64x665fzpLhcrDOIacLLur7m8+fXVkoRCLW1/NbO75nlooj
1NdEo8d7K7NixLKajt+TyMDVKo22rG7696bDtWnzsrVi3ZUu9n/x4P1w3MfXRYjVqUOtjS1uvVqu
V8tq5rTA6oI3Lexx8ISgJhAAAKgGNQkAAIApoCYBAAAwBfF9d0GlGZbt/wAA4CWTM/39o8Tu+eWr
+fWV0h2NqEm3QEECQIzmd38xfADPY8/NkO3vvHHx0/cX7mjEvTsA3CH4e1sid/wFoH1QkwBwB8zU
AIiDmgQAAMAUUJMAAACYAmoS8ATcyAIAtIDwvjsJrVy9uuCc3HIYdMH16gRvorUH/tAFF/LdOF1w
Wd8l8J0uuELfXdQFb0MIzSFcHAcPj/3gJzvvaBSuSRJauXp1wVm55RDoguvVCZbAUF3wBGseuuBK
fJfAd7rgCn13URe8jc2iDuHi6OyK2ddPwkf5TivXdvZL87SM7upCnmxvSWa7bebOZ0StX7u0ofGE
OZxVisn29GyW66JfJ5iCi3xho6rRkcXLbBhbivzmkeKgCy7qO2fdM13wrX3fjFpdcFHrHHK64Bp9
zyzRh9I73h3CxZHLEDNqG8+T7HVXXBfcpei4ZF3vCTufGZCkzcVriwr8LuE3bWyVxuG7/6nViF+Z
wB4HEG6CMrwBCAbu1CSMcwAAAOLgexLQBBYuAAAb7tQkE7d0AcOQSxJUMgAMwZ153uXvSZhBgFqw
3AHAENyZ3l2uSZhBAAAAtAyeJxkP6joAIDSgJhlPs4UWAIIE1mEhBjXJh2DEgmCDVVeIQU0CAIBw
Y9IyF7rgBImkcFg8QK1K8ZMvHiwX6vb2L/51o1Im2qul+r//kXbbx2Q3HXkHUdGf/vrunv6EvX1p
Prd9klYZj8UjtSqxFE/PboxPE9kST7BLt55+Oou6elkxb1EiEXbCgC64nWFxdWoJ35Vddykdbgld
cG68czlfyFY5X0r5KqlVX9gQlgMlZ1roghMke0ysSWpVikeYIZ3NlPc/NGJvX18peVCTuvvooR7j
fU8NdZK/NVAq1HbtTVkiZDNlsksxx6qgdjNzU++AsvVWhL+XAV1wXb4ru+5SdykldMEdxjuZ8+sr
pb5huvLduJIfpYrfAiOg7AA50wpPvs5auRP7+uztqwv5sSli1vBMF3z64CBpPTWcILucfe/auY8W
7e16pQ8lIp+eze65d9Ayj5cf/4BsP3Rk4pGj0/b2wkaVK1e1SsNymUadvfBc5Gf/s/a3P35JdqmU
6mT7hyfnzrx7xd4+OdP/1Ev3CVn3TBdcNOvU6oJ/M66bm249OVh/8/mzq2niWxp3RSR8l7juEmSW
imSN8Wi8M+uKYr4meiRyplX6hSBAuuAKE8gTZ3z2UNhn4XWAD7yEj2QXp6ILbWyRZyHVcl1Z4im9
7vK++x97uLDHIRiY9IwSAABkQU0CINBguQJ8BWoSAIEmQPd5QBgwcYOZZ+TX6U0WjZrOcTy4Izk4
RmxCHdndLXM4QRr1JhmWUk74AaYE9WqDtF4u1rv7ZA7oNpVynTzhalnZzgvuimh/ImsmzQYfLnXR
8uC6B4littpoENEnZ9pQ16TjRz/WfQoE9zw8Ru4940aaWi59tvrn4+d0+X761PzpU/P29qkDA88c
f0DXWTnw9z99qeqFG475ize5RH36lft1B8A48usVD8a1B9c9SLz1wiethwv37gAAAJgCahIPHg4D
M/EgM5H8QBOoSTy4Vw/MxIPMRPIDTaAmAQAAMAXUJABAaMA9SeNBTQJAHNza8im4cMbzfzknosmq
AYciAAAAAElFTkSuQmCC
EOF
```

### 5.2 Composite onto a Full-Screen `#1a1b26` `PNG24` Canvas

For `1920×1080` (used on this machine):

```bash
magick -size 1920x1080 xc:'#1a1b26' \
  /tmp/atomic-561x112.png \
  -gravity North -geometry +0+258 -composite \
  -strip PNG24:/tmp/atomic.png

sudo cp /tmp/atomic.png "$ESP_PATH/atomic.png"
```

- **Adapting to other resolutions** (e.g., `2560×1440`): replace `1920x1080` with `<W>x<H>` and adjust the vertical offset `Y ≈ round(H * 0.24)` (for `1440p`, `+0+345`; if `>= 2560×1440` where Limine scales text `2×2`, you can also upscale `/tmp/atomic-561x112.png` with `-filter Point -resize 150%` if desired).
- **Converting a new black-on-white ASCII PNG instead**:
  ```bash
  magick -size 1920x1080 xc:'#1a1b26' \
    \( input.png -alpha remove -alpha off -colorspace Gray +level-colors '#9ece6a,#1a1b26' \) \
    -gravity North -geometry +0+258 -composite -strip PNG24:/tmp/atomic.png
  ```

---

## 6. Step 3 — Generate the `8×16` CP437 Bitmap Fonts (`jbmono.fnt` & `firacode.fnt`)

Run this self-contained Python script (uses `libfreetype.so.6` via `ctypes`) to build both `4096`-byte (`256 × 16`) CP437 fonts:

```bash
python3 - <<'PY'
import ctypes, os
from pathlib import Path

ft = ctypes.CDLL("libfreetype.so.6")

class FT_Vector(ctypes.Structure):
    _fields_ = [("x", ctypes.c_long), ("y", ctypes.c_long)]

class FT_Bitmap(ctypes.Structure):
    _fields_ = [
        ("rows", ctypes.c_uint), ("width", ctypes.c_uint), ("pitch", ctypes.c_int),
        ("buffer", ctypes.POINTER(ctypes.c_ubyte)), ("num_grays", ctypes.c_ushort),
        ("pixel_mode", ctypes.c_ubyte), ("palette_mode", ctypes.c_ubyte), ("palette", ctypes.c_void_p),
    ]

class FT_Glyph_Metrics(ctypes.Structure):
    _fields_ = [
        ("width", ctypes.c_long), ("height", ctypes.c_long),
        ("horiBearingX", ctypes.c_long), ("horiBearingY", ctypes.c_long), ("horiAdvance", ctypes.c_long),
        ("vertBearingX", ctypes.c_long), ("vertBearingY", ctypes.c_long), ("vertAdvance", ctypes.c_long),
    ]

class FT_Size_Metrics(ctypes.Structure):
    _fields_ = [
        ("x_ppem", ctypes.c_ushort), ("y_ppem", ctypes.c_ushort),
        ("x_scale", ctypes.c_long), ("y_scale", ctypes.c_long),
        ("ascender", ctypes.c_long), ("descender", ctypes.c_long),
        ("height", ctypes.c_long), ("max_advance", ctypes.c_long),
    ]

class FT_SizeRec(ctypes.Structure):
    _fields_ = [("face", ctypes.c_void_p), ("generic_data", ctypes.c_void_p), ("generic_fin", ctypes.c_void_p), ("metrics", FT_Size_Metrics)]

class FT_GlyphSlotRec(ctypes.Structure):
    _fields_ = [
        ("library", ctypes.c_void_p), ("face", ctypes.c_void_p), ("next", ctypes.c_void_p),
        ("glyph_index", ctypes.c_uint), ("generic_data", ctypes.c_void_p), ("generic_fin", ctypes.c_void_p),
        ("metrics", FT_Glyph_Metrics), ("linearHoriAdvance", ctypes.c_long), ("linearVertAdvance", ctypes.c_long),
        ("advance", FT_Vector), ("format", ctypes.c_uint),
        ("bitmap", FT_Bitmap), ("bitmap_left", ctypes.c_int), ("bitmap_top", ctypes.c_int),
    ]

class FT_FaceRec(ctypes.Structure):
    _fields_ = [
        ("num_faces", ctypes.c_long), ("face_index", ctypes.c_long), ("face_flags", ctypes.c_long),
        ("style_flags", ctypes.c_long), ("num_glyphs", ctypes.c_long),
        ("family_name", ctypes.c_char_p), ("style_name", ctypes.c_char_p),
        ("num_fixed_sizes", ctypes.c_int), ("available_sizes", ctypes.c_void_p),
        ("num_charmaps", ctypes.c_int), ("charmaps", ctypes.c_void_p),
        ("generic_data", ctypes.c_void_p), ("generic_fin", ctypes.c_void_p),
        ("bbox", ctypes.c_long * 4), ("units_per_EM", ctypes.c_ushort),
        ("ascender", ctypes.c_short), ("descender", ctypes.c_short), ("height", ctypes.c_short),
        ("max_advance_width", ctypes.c_short), ("max_advance_height", ctypes.c_short),
        ("underline_position", ctypes.c_short), ("underline_thickness", ctypes.c_short),
        ("glyph", ctypes.POINTER(FT_GlyphSlotRec)), ("size", ctypes.POINTER(FT_SizeRec)),
    ]

lib = ctypes.c_void_p()
assert ft.FT_Init_FreeType(ctypes.byref(lib)) == 0
FT_LOAD_RENDER = 1 << 2
FT_LOAD_TARGET_LIGHT = 1 << 16
CELL_H, BASELINE = 16, 12

cp437_ctrl = [
    0x0000, 0x263A, 0x263B, 0x2665, 0x2666, 0x2663, 0x2660, 0x2022,
    0x25D8, 0x25CB, 0x25D9, 0x2642, 0x2640, 0x266A, 0x266B, 0x263C,
    0x25BA, 0x25C4, 0x2195, 0x203C, 0x00B6, 0x00A7, 0x25AC, 0x21A8,
    0x2191, 0x2193, 0x2192, 0x2190, 0x221F, 0x2194, 0x25B2, 0x25BC,
]

def box_glyph(cp):
    rows = [0] * CELL_H
    v_x, h_y = 0x10, 7
    def v_top():
        for y in range(0, h_y + 1): rows[y] |= v_x
    def v_bot():
        for y in range(h_y, CELL_H): rows[y] |= v_x
    def h_left(): rows[h_y] |= 0xF0
    def h_right(): rows[h_y] |= 0x1F
    table = {
        0x2500: lambda: (h_left(), h_right()),
        0x2502: lambda: (v_top(), v_bot()),
        0x250C: lambda: (h_right(), v_bot()),
        0x2510: lambda: (h_left(), v_bot()),
        0x2514: lambda: (v_top(), h_right()),
        0x2518: lambda: (v_top(), h_left()),
        0x251C: lambda: (v_top(), v_bot(), h_right()),
        0x2524: lambda: (v_top(), v_bot(), h_left()),
        0x252C: lambda: (h_left(), h_right(), v_bot()),
        0x2534: lambda: (h_left(), h_right(), v_top()),
        0x253C: lambda: (h_left(), h_right(), v_top(), v_bot()),
        0x25BA: lambda: (rows.__setitem__(4, 0x40), rows.__setitem__(5, 0x60), rows.__setitem__(6, 0x78), rows.__setitem__(7, 0x7E), rows.__setitem__(8, 0x78), rows.__setitem__(9, 0x60), rows.__setitem__(10, 0x40)),
        0x25C4: lambda: (rows.__setitem__(4, 0x04), rows.__setitem__(5, 0x0C), rows.__setitem__(6, 0x3C), rows.__setitem__(7, 0xFC), rows.__setitem__(8, 0x3C), rows.__setitem__(9, 0x0C), rows.__setitem__(10, 0x04)),
    }
    if cp in table:
        table[cp]()
        return rows
    return None

def build_font(primary_path, fallback_path, px_w=13, px_h=14, thresh=110):
    f1 = ctypes.POINTER(FT_FaceRec)()
    f2 = ctypes.POINTER(FT_FaceRec)()
    assert ft.FT_New_Face(lib, primary_path.encode(), 0, ctypes.byref(f1)) == 0
    assert ft.FT_New_Face(lib, fallback_path.encode(), 0, ctypes.byref(f2)) == 0
    ft.FT_Set_Pixel_Sizes(f1, px_w, px_h)
    ft.FT_Set_Pixel_Sizes(f2, 13, 14)
    out = bytearray()
    for b in range(256):
        if b == 0:
            out.extend(bytes(CELL_H))
            continue
        cp = cp437_ctrl[b] if b < 32 else (0x2302 if b == 0x7F else ord(bytes([b]).decode("cp437")))
        bx = box_glyph(cp)
        if bx is not None:
            out.extend(bx)
            continue
        face = f1
        idx = ft.FT_Get_Char_Index(f1, cp)
        if idx == 0:
            face = f2
            idx = ft.FT_Get_Char_Index(f2, cp)
        ft.FT_Load_Glyph(face, idx, FT_LOAD_RENDER | FT_LOAD_TARGET_LIGHT)
        slot = face.contents.glyph.contents
        bm = slot.bitmap
        rows = [0] * CELL_H
        for r in range(bm.rows):
            y = BASELINE - slot.bitmap_top + r
            if 0 <= y < CELL_H:
                for c in range(bm.width):
                    x = slot.bitmap_left + c
                    if 0 <= x < 8 and bm.buffer[r * bm.pitch + c] >= thresh:
                        rows[y] |= (0x80 >> x)
        out.extend(rows)
    ft.FT_Done_Face(f1)
    ft.FT_Done_Face(f2)
    assert len(out) == 4096
    return bytes(out)

home = Path.home()
jb_ttf = next(home.glob(".local/share/fonts/**/JetBrainsMonoNerdFontMono-Medium.ttf"), None) or "/usr/share/fonts/TTF/JetBrainsMonoNerdFontMono-Medium.ttf"
fira_ttf = next(home.glob(".local/share/fonts/**/FiraCodeNerdFontMono-Retina.ttf"), None) or "/usr/share/fonts/TTF/FiraCodeNerdFontMono-Retina.ttf"
fallback_ttf = next(home.glob(".local/share/fonts/**/IosevkaTermNerdFontMono-Regular.ttf"), None) or jb_ttf

Path("/tmp/jbmono.fnt").write_bytes(build_font(str(jb_ttf), str(fallback_ttf), 13, 14, 110))
Path("/tmp/firacode.fnt").write_bytes(build_font(str(fira_ttf), str(fallback_ttf), 13, 14, 115))
print("Built /tmp/jbmono.fnt and /tmp/firacode.fnt (4096 bytes each)")
PY

sudo cp /tmp/jbmono.fnt /tmp/firacode.fnt "$ESP_PATH/"
```

*(If the target machine does not have `JetBrainsMonoNerdFontMono-Medium.ttf` or `FiraCodeNerdFontMono-Retina.ttf`, either install `ttf-jetbrains-mono-nerd` / `ttf-firacode-nerd` or omit `term_font` and `term_font_size` to use Limine's built-in `8×16` VGA font.)*

---

## 7. Step 4 — Update `$ESP_PATH/limine.conf` Safely

This replaces **only** the global aesthetic header above `comment: machine-id=...` (keeping `timeout`, `default_entry`, `remember_last_entry`, kernel `cmdline:`, hashes, `/+CachyOS`, `/Snapshots`, `/+Other systems and bootloaders`, and `/EFI fallback` untouched):

```bash
sudo ESP_PATH="$ESP_PATH" python3 - <<'PY'
import os, re
from pathlib import Path

esp = os.environ["ESP_PATH"]
conf_path = Path(esp) / "limine.conf"
raw = conf_path.read_text(encoding="utf-8")

# Find the first menu entry or machine-id comment boundary
m = re.search(r"^(?:comment:\s*machine-id=|/)", raw, re.MULTILINE)
assert m, "Could not locate entry boundary in limine.conf"
head, tail = raw[:m.start()], raw[m.start():]

# Preserve boot-behavior lines from the existing header
kept = []
for key in ("timeout", "quiet", "default_entry", "remember_last_entry"):
    km = re.search(rf"^{key}:.*$", head, re.MULTILINE)
    if km:
        kept.append(km.group(0))

new_header = "\n".join(kept) + """

# Omarchy-style Limine aesthetics (Tokyo Night Dark + centered ASCII emblem)
interface_branding: CachyOS Bootloader
interface_branding_color: 9ece6a
interface_help_color: 9ece6a
interface_help_color_bright: 9ece6a

wallpaper: boot():/atomic.png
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

# Custom CP437 8x16 bitmap font (JetBrains Mono Medium; alternative: boot():/firacode.fnt)
term_font: boot():/jbmono.fnt
term_font_size: 8x16

"""

conf_path.write_text(new_header + tail, encoding="utf-8")
PY
```

### Exact Final Global Header (`/boot/limine.conf` on This Machine)

```ini
timeout: 5
default_entry: 2
remember_last_entry: yes

# Omarchy-style Limine aesthetics (Tokyo Night Dark + centered ASCII emblem)
interface_branding: CachyOS Bootloader
interface_branding_color: 9ece6a
interface_help_color: 9ece6a
interface_help_color_bright: 9ece6a

wallpaper: boot():/atomic.png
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

# Custom CP437 8x16 bitmap font (JetBrains Mono Medium; alternative: boot():/firacode.fnt)
term_font: boot():/jbmono.fnt
term_font_size: 8x16
```

---

## 8. Step 5 — Post-Edit Verification Checklist

```bash
# 1. Confirm no shadowing limine.conf exists inside EFI subdirectories
sudo find "$ESP_PATH" -maxdepth 3 -iname 'limine.conf*' -ls

# 2. Verify PNG is 24-bit TrueColor RGB and fonts are exact 4096-byte 8x16 files
sudo file "$ESP_PATH/atomic.png" "$ESP_PATH/jbmono.fnt" "$ESP_PATH/firacode.fnt"
sudo ls -la "$ESP_PATH/jbmono.fnt" "$ESP_PATH/firacode.fnt"

# 3. Verify all global options appear BEFORE the first '/' entry
sudo awk '/^\//{exit} {print}' "$ESP_PATH/limine.conf"

# 4. Confirm everything from comment: machine-id= onward is unchanged vs backup
diff -u <(sudo sed -n '/^comment: machine-id=/,$p' "$ESP_PATH/limine.conf.manual.bak") \
        <(sudo sed -n '/^comment: machine-id=/,$p' "$ESP_PATH/limine.conf")

# 5. Clean up temporary build files in /tmp
rm -f /tmp/atomic-561x112.png /tmp/atomic.png /tmp/jbmono.fnt /tmp/firacode.fnt
```

*(If Secure Boot config hash enrollment is enabled on the new machine, run `sudo limine-enroll-config` as the final step.)*

---

## 9. Quick Customization & Rollback Reference

- **Switch to Fira Code**: change `term_font: boot():/jbmono.fnt` → `term_font: boot():/firacode.fnt`.
- **Use Limine's built-in VGA font**: remove/comment out `term_font:` and `term_font_size:`.
- **Force native 1080p GOP / 2× larger text**: add `interface_resolution: 1920x1080` and/or `term_font_scale: 2x2`.
- **Change top header text**: edit `interface_branding: CachyOS Bootloader` (e.g., to `Omarchy Bootloader` or leave blank).
- **Revert to stock CachyOS Limine splash**:
  ```bash
  sudo cp -p "$ESP_PATH/limine.conf.manual.bak" "$ESP_PATH/limine.conf"
  ```
