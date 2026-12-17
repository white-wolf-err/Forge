#!/usr/bin/env python3
import importlib.util
import os
import platform
import shutil
import subprocess
import sys
import threading
import time
from datetime import UTC, datetime
from pathlib import Path

# =====================================================================
# 1. BOOTSTRAP PHASE (INSTALLING SCRIPT DEPENDENCIES)
# =====================================================================
BOLD = "\033[1m"
GREEN = "\033[1;32m"
BLUE = "\033[1;34m"
CYAN = "\033[1;36m"
YELLOW = "\033[1;33m"
RED = "\033[1;31m"
RESET = "\033[0m"


def print_focal(msg: str) -> None:
    """Primary focal point: ==> in bold blue."""
    print(f"\n{BLUE}==>{RESET} {BOLD}{msg}{RESET}")


def print_sub(msg: str) -> None:
    """Secondary action: -> indented."""
    print(f"  {CYAN}->{RESET} {msg}")


def print_ok(msg: str) -> None:
    """Success status: ✔ indented."""
    print(f"  {GREEN}✔ {msg}{RESET}")


def print_err(msg: str) -> None:
    """Error status: ✘ indented."""
    print(f"  {RED}✘ Error: {msg}{RESET}")


def print_warn(msg: str) -> None:
    """Warning / Interruption:  symbol."""
    print(f"\n{YELLOW} {msg}{RESET}")


VENV_DIR = Path.home() / ".cache" / "forge"
VENV_PY = VENV_DIR / "bin" / "python"
REQUIREMENTS = ["rich", "httpx"]


def bootstrap_script() -> None:
    if os.getuid() == 0:
        print_err("Do not run this script directly as root.")
        print_sub("Sudo elevation will be requested automatically when needed.")
        sys.exit(1)

    if Path(sys.prefix).resolve() == VENV_DIR.resolve():
        return
    if all(importlib.util.find_spec(pkg) is not None for pkg in REQUIREMENTS):
        return

    if not VENV_PY.exists():
        print_focal("Bootstrapping Python Virtual Environment")
        try:
            print_sub(f"Creating isolated environment at: {VENV_DIR}")
            subprocess.run([sys.executable, "-m", "venv", str(VENV_DIR)], check=True, capture_output=True)
            print_ok("Virtual environment created.")

            print_sub(f"Installing dependencies: {', '.join(REQUIREMENTS)}")
            proc = subprocess.run(
                [str(VENV_PY), "-m", "pip", "install", "-q", *REQUIREMENTS],
                capture_output=True,
                text=True,
                check=False,
            )
            if proc.returncode != 0:
                print_err(f"Dependency installation failed:\n{proc.stderr.strip()}")
                shutil.rmtree(VENV_DIR, ignore_errors=True)
                sys.exit(1)

            print_ok("Dependencies installed successfully.")
            time.sleep(0.5)
        except KeyboardInterrupt:
            print_warn("Bootstrap cancelled by user. Cleaning up...")
            shutil.rmtree(VENV_DIR, ignore_errors=True)
            sys.exit(130)
        except subprocess.CalledProcessError as e:
            print_err(f"Failed to create virtual environment: {e}")
            shutil.rmtree(VENV_DIR, ignore_errors=True)
            sys.exit(1)

    try:
        os.execv(str(VENV_PY), [str(VENV_PY), *sys.argv])
    except OSError as e:
        print_err(f"Failed to execute into virtual environment: {e}")
        sys.exit(1)


bootstrap_script()


# =====================================================================
# 2. CONFIGURATION & IMPORTS (Rich Enabled)
# =====================================================================
import argparse
import atexit
import getpass
import hashlib
import re
import signal
import stat
import tarfile
import tempfile
import zipfile
from collections.abc import Callable
from dataclasses import dataclass, field
from typing import Literal
from urllib.parse import quote, unquote

import httpx
from rich.console import Console, Group, RenderableType
from rich.live import Live
from rich.padding import Padding
from rich.panel import Panel
from rich.progress import (
    BarColumn,
    DownloadColumn,
    Progress,
    TaskID,
    TaskProgressColumn,
    TextColumn,
    TransferSpeedColumn,
)
from rich.prompt import Confirm
from rich.spinner import Spinner
from rich.table import Table
from rich.text import Text
from rich.theme import Theme

CUSTOM_THEME = Theme(
    {
        # Global styles (summary, banners, status prompts)
        "focal": "bold #7aa2f7",
        "sub": "bold cyan",
        "success": "bold green",
        "warning": "bold yellow",
        "error": "bold red",
        "accent": "italic magenta underline",
        "header": "bold cyan",
        "pkg": "bold magenta",
        "spinner_text": "italic yellow",
        # Tokyo Night styles for package, file, service, font, tuning, and VM UIs
        "ui.focal": "bold #7aa2f7",
        "ui.accent": "#7dcfff",
        "ui.success": "bold #9ece6a",
        "ui.warning": "bold #e0af68",
        "ui.error": "bold #f7768e",
        "ui.pkg": "bold #c0caf5",
        "ui.muted": "#565f89",
        "ui.border": "#3b4261",
        "ui.dim": "#545c7e",
        "bar.back": "#24283b",
        "bar.fill": "#7aa2f7",
        "bar.done": "#9ece6a",
        "ui.label": "bold #bb9af7",
        "path.dir": "#787c99",
        "path.leaf": "bold #c0caf5",
        "path.src": "#787c99",
        "ui.arrow": "bold #7aa2f7",
        "tag.sudo": "bold #e0af68",
        "tag.user": "#7dcfff",
        "tag.dir": "#787c99",
    }
)

DistroKind = Literal["cachyos", "arch", "omarchy"]
FontSourceKind = Literal["direct_archive", "github_latest_regex", "raw_files", "apple_dmg", "local_file"]


@dataclass(slots=True)
class _RuntimeConfig:
    dry_run: bool = False
    fast: bool = False
    verify: bool = False
    ac_profile: Literal["balanced", "performance"] = "balanced"
    battery_profile: Literal["power-saver", "balanced"] = "power-saver"
    battery_charge_limit: int = 100
    wifi_battery_powersave: bool = False
    with_idle_lock: bool = False
    with_storage_retention: bool = False
    with_ufw: bool = False
    experimental_scx: bool = False


@dataclass(frozen=True, slots=True)
class ExternalTool:
    """Declarative GitHub latest-release binary installer."""

    name: str
    repo: str
    assets: dict[str, str]
    dest: Path
    checksum_asset: str | None = "SHA256SUMS"
    verify_args: tuple[str, ...] = ("--version",)
    post_install_hook: str | None = None


@dataclass(frozen=True, slots=True)
class FontSpec:
    """Declarative font source installed into ~/.local/share/fonts/<name>."""

    name: str
    category: str
    kind: FontSourceKind
    url: str = ""
    urls: tuple[str, ...] = ()
    asset_regex: str = ""
    member_regex: str = r"\.(ttf|otf)$"
    local_rel: str = ""


def _parse_cli_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Forge Arch/CachyOS/Omarchy desktop deployment script.")
    parser.add_argument("-n", "--dry-run", action="store_true", help="Simulate deployment without modifying system state.")
    parser.add_argument("--fast", action="store_true", help="Speed up UI pauses (useful with --dry-run).")
    parser.add_argument("--verify", action="store_true", help="Run read-only post-install/post-reboot verification checks and exit.")
    parser.add_argument(
        "--ac-profile",
        choices=("balanced", "performance"),
        default="balanced",
        help="Default AC power profile for PWR-12 (default: balanced).",
    )
    parser.add_argument(
        "--battery-profile",
        choices=("power-saver", "balanced"),
        default="power-saver",
        help="Default unplugged battery profile for PWR-12 (default: power-saver).",
    )
    parser.add_argument(
        "--battery-charge-limit",
        type=int,
        choices=(80, 100),
        default=100,
        help="Optional ASUS BAT0 charge ceiling via tmpfiles.d (default: 100; opt-in 80).",
    )
    parser.add_argument(
        "--wifi-battery-powersave",
        action="store_true",
        help="Opt-in: enable Wi-Fi power_save when unplugged (WIFI_BATTERY_POWERSAVE=3).",
    )
    parser.add_argument(
        "--with-idle-lock",
        action="store_true",
        help="Opt-in: enable Noctalia [idle] screen-off/lock or install hypridle.conf.",
    )
    parser.add_argument(
        "--with-storage-retention",
        action="store_true",
        help="Opt-in: cap journald/coredump on Arch/Omarchy (preserves CachyOS natives) and enable paccache.timer.",
    )
    parser.add_argument("--with-ufw", action="store_true", help="Opt-in: configure default-deny incoming UFW firewall.")
    parser.add_argument(
        "--experimental-scx",
        action="store_true",
        help="Opt-in: install scx-scheds and configure scx_lavd (--autopilot) in /etc/default/scx.",
    )
    return parser.parse_args(argv)


_CLI_ARGS = _parse_cli_args() if __name__ == "__main__" else _parse_cli_args([])
RUNTIME = _RuntimeConfig(
    dry_run=bool(_CLI_ARGS.dry_run),
    fast=bool(_CLI_ARGS.fast),
    verify=bool(_CLI_ARGS.verify),
    ac_profile=_CLI_ARGS.ac_profile,
    battery_profile=_CLI_ARGS.battery_profile,
    battery_charge_limit=int(_CLI_ARGS.battery_charge_limit),
    wifi_battery_powersave=bool(_CLI_ARGS.wifi_battery_powersave),
    with_idle_lock=bool(_CLI_ARGS.with_idle_lock),
    with_storage_retention=bool(_CLI_ARGS.with_storage_retention),
    with_ufw=bool(_CLI_ARGS.with_ufw),
    experimental_scx=bool(_CLI_ARGS.experimental_scx),
)


def _detect_distro() -> DistroKind:
    try:
        os_rel = platform.freedesktop_os_release()
    except OSError:
        os_rel = {}
    name = os_rel.get("NAME", "").lower()
    os_id = os_rel.get("ID", "").lower()
    id_like = os_rel.get("ID_LIKE", "").lower().split()
    if Path("/usr/share/omarchy").is_dir() or name == "omarchy" or os_id == "omarchy":
        return "omarchy"
    if os_id == "cachyos" or "cachyos" in id_like or Path("/usr/lib/sysctl.d/70-cachyos-settings.conf").exists():
        return "cachyos"
    return "arch"


def _read_text_safe(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return ""


def _detect_hardware() -> dict[str, bool]:
    cpuinfo = _read_text_safe(Path("/proc/cpuinfo"))
    is_intel_cpu = "GenuineIntel" in cpuinfo
    is_rpl_m186 = bool(is_intel_cpu and re.search(r"^cpu family\s*:\s*6\b", cpuinfo, re.MULTILINE) and re.search(r"^model\s*:\s*186\b", cpuinfo, re.MULTILINE))
    has_intel_gpu = any(re.search(r"intel|iris|raptor|i915", _read_text_safe(p), re.IGNORECASE) for p in Path("/sys/class/drm").glob("card*/device/uevent"))
    has_battery = any(Path("/sys/class/power_supply").glob("BAT*"))
    sys_vendor = _read_text_safe(Path("/sys/class/dmi/id/sys_vendor")).strip()
    bat_thresh = Path("/sys/class/power_supply/BAT0/charge_control_end_threshold")
    has_asus_threshold = "asustek" in sys_vendor.lower() and bat_thresh.exists()
    return {
        "has_battery": has_battery,
        "has_asus_threshold": has_asus_threshold,
        "is_intel_cpu": is_intel_cpu,
        "is_rpl_m186": is_rpl_m186,
        "has_intel_gpu": has_intel_gpu,
    }


REPO_DIR = Path(__file__).resolve().parent
TUNING_PAYLOAD_DIR = REPO_DIR / "payload" / "system" / "tuning"
DISTRO: DistroKind = _detect_distro()
IS_OMARCHY = DISTRO == "omarchy"
IS_CACHYOS = DISTRO == "cachyos"
HW = _detect_hardware()

UI_MAX_WIDTH = 80
console = Console(theme=CUSTOM_THEME)
_LOG_PREFIX = "forge-deploy-dryrun" if RUNTIME.dry_run else "forge-deploy"
LOG_PATH = Path(f"/tmp/{_LOG_PREFIX}-{datetime.now(tz=UTC):%d-%m-%y_%H-%M-%S}.log")
STEP_COUNTER = 0

SYSTEM_DEPS = ["git", "curl", "ripgrep", "base-devel", "gawk", "grep"]

PACMAN_PACKAGES = [
    # Base & Shells
    "git",
    "curl",
    "base-devel",
    "ripgrep",
    "zsh",
    "fish",
    "nushell",
    "fisher",
    "starship",
    # Terminals & Console
    "kitty",
    "ghostty",
    "kmscon",
    # Display Manager & Xwayland
    "sddm",
    "xorg-xhost",
    # Storage & USB Automounting
    "ntfs-3g",
    "udisks2",
    "udiskie",
    "pacman-contrib",
    # Hardware, Power & Audio Tuning Core
    "cpupower",
    "iw",
    "libnotify",
    "sof-firmware",
    "wireless-regdb",
    "rtkit",
    "lm_sensors",
    "nvme-cli",
    # CLI Utilities
    "fzf",
    "fd",
    "bat",
    "eza",
    "zoxide",
    "direnv",
    "expac",
    "fastfetch",
    "btop",
    "ncdu",
    "gum",
    "unzip",
    "7zip",
    "jq",
    # Git, Dev & Editors
    "github-cli",
    "lazygit",
    "tmux",
    "neovim",
    "zed",
    "micro",
    "rustup",
    "mise",
    # AI & Agents
    "github-copilot-cli",
    "antigravity-cli",
    # System Utilities, Ricing & Viewers
    "keyd",
    "tesseract-data-eng",
    "matugen",
    "imv",
    "mpv",
    "zathura",
]

AUR_PACKAGES = [
    "zsh-antidote",
    "brave-origin-bin",
    "visual-studio-code-bin",
    "t3code-bin",
    "localsend-bin",
    "antigravity-ide",
    "disktree-bin",
    "freedownloadmanager-bin",
]

if IS_CACHYOS:
    PACMAN_PACKAGES.append("helium-browser-bin")
    PACMAN_PACKAGES.append("yay")
    PACMAN_PACKAGES.append("paru")
else:
    AUR_PACKAGES.append("helium-browser-bin")

if not IS_OMARCHY:
    PACMAN_PACKAGES.append("power-profiles-daemon")
if DISTRO == "arch":
    PACMAN_PACKAGES.append("zram-generator")
if HW["is_intel_cpu"]:
    PACMAN_PACKAGES.extend(["thermald", "intel-ucode"])
if HW["has_intel_gpu"]:
    PACMAN_PACKAGES.extend(["intel-media-driver", "vpl-gpu-rt", "vulkan-intel"])
if RUNTIME.with_ufw:
    PACMAN_PACKAGES.append("ufw")
if RUNTIME.with_idle_lock and not shutil.which("noctalia"):
    PACMAN_PACKAGES.append("hypridle")
if RUNTIME.experimental_scx:
    PACMAN_PACKAGES.append("scx-scheds")

OMARCHY_SPECIFIC_PACKAGES: list[str] = []
OMARCHY_AUR_PACKAGES: list[str] = ["flea"]

CACHYOS_SPECIFIC_PACKAGES: list[str] = [
    "hyprland",
    "uwsm",
    "xdg-desktop-portal-hyprland",
    "hyprpolkitagent",
    "brightnessctl",
    "qt5-wayland",
    "qt6-wayland",
    "qt5ct",
    "qt6ct",
    "wl-clipboard",
    "cliphist",
    "grim",
    "slurp",
    "swappy",
]
CACHYOS_AUR_PACKAGES: list[str] = []

if IS_OMARCHY:
    PACMAN_PACKAGES.extend(OMARCHY_SPECIFIC_PACKAGES)
    AUR_PACKAGES.extend(OMARCHY_AUR_PACKAGES)
else:
    PACMAN_PACKAGES.extend(CACHYOS_SPECIFIC_PACKAGES)
    AUR_PACKAGES.extend(CACHYOS_AUR_PACKAGES)

# Flatpak/Flathub requires full reverse-DNS app IDs (e.g. org.mozilla.firefox)
FLATPAK_PACKAGES = ["com.github.tchx84.Flatseal"]

VM_PACKAGES: list[str] = [
    "qemu-desktop",
    "libvirt",
    "virt-manager",
    "edk2-ovmf",
    "swtpm",
    "dnsmasq",
    "iptables-nft",
    "spice-gtk",
    "usbredir",
    "virtiofsd",
    "dmidecode",
]

# Declarative external GitHub tools (latest release + SHA256SUMS verification)
EXTERNAL_TOOLS: list[ExternalTool] = [
    ExternalTool(
        name="rig",
        repo="white-wolf-err/rig",
        assets={"x86_64": "rig", "amd64": "rig", "aarch64": "rig-arm64", "arm64": "rig-arm64"},
        dest=Path.home() / ".local" / "bin" / "rig",
        checksum_asset="SHA256SUMS",
        post_install_hook="rig_completions",
    ),
]

# Declarative trimmed font families (zero GitHub API calls, single format per family)
_GF = "https://raw.githubusercontent.com/google/fonts/main/ofl"
_PLEX_WEIGHTS = ("Thin", "ExtraLight", "Light", "Regular", "Medium", "SemiBold", "Bold")


def _plex_static(directory: str, family: str) -> tuple[str, ...]:
    files: list[str] = []
    for weight in _PLEX_WEIGHTS:
        italic = "Italic" if weight == "Regular" else f"{weight}Italic"
        files.extend((f"{family}-{weight}.ttf", f"{family}-{italic}.ttf"))
    return tuple(f"{_GF}/{directory}/{name}" for name in files)


FONT_SPECS: list[FontSpec] = [
    # A. Monospace — Nerd Fonts (.tar.xz, excluding Propo & JetBrainsMonoNL)
    FontSpec(
        "JetBrainsMono-NF",
        "A",
        "direct_archive",
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz",
        member_regex=r"^(?!.*(Propo|JetBrainsMonoNL)).*\.(ttf|otf)$",
    ),
    FontSpec(
        "FiraCode-NF",
        "A",
        "direct_archive",
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.tar.xz",
        member_regex=r"^(?!.*Propo).*\.(ttf|otf)$",
    ),
    FontSpec(
        "IosevkaTerm-NF",
        "A",
        "direct_archive",
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/IosevkaTerm.tar.xz",
        member_regex=r"^(?!.*Propo).*\.(ttf|otf)$",
    ),
    FontSpec(
        "Monaspace-NF",
        "A",
        "direct_archive",
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Monaspace.tar.xz",
        member_regex=r"^(?!.*Propo).*\.(ttf|otf)$",
    ),
    FontSpec(
        "SourceCodePro-NF",
        "A",
        "direct_archive",
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/SourceCodePro.tar.xz",
        member_regex=r"^(?!.*Propo).*\.(ttf|otf)$",
    ),
    FontSpec(
        "ZedMono-NF",
        "A",
        "direct_archive",
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/ZedMono.tar.xz",
        member_regex=r"^(?!.*Propo).*\.(ttf|otf)$",
    ),
    FontSpec(
        "Symbols-NF-Mono",
        "A",
        "direct_archive",
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz",
        member_regex=r"(?:^|/)SymbolsNerdFontMono-Regular\.ttf$",
    ),
    # B. Monospace — Standard (single format per family)
    FontSpec(
        "CascadiaCode",
        "B",
        "github_latest_regex",
        "microsoft/cascadia-code",
        asset_regex=r"^CascadiaCode-.*\.zip$",
        member_regex=r"(?:^|/)ttf/Cascadia(Code|Mono)(Italic)?\.ttf$",
    ),
    FontSpec(
        "Hack",
        "B",
        "github_latest_regex",
        "source-foundry/Hack",
        asset_regex=r"^Hack-v.*-ttf\.zip$",
        member_regex=r"\.ttf$",
    ),
    FontSpec(
        "CommitMono",
        "B",
        "github_latest_regex",
        "eigilnikolajsen/commit-mono",
        asset_regex=r"^CommitMono-.*\.zip$",
        member_regex=r"\.ttf$",
    ),
    FontSpec(
        "MapleMono-NF",
        "B",
        "direct_archive",
        "https://github.com/subframe7536/maple-font/releases/latest/download/MapleMono-NF-unhinted.zip",
        member_regex=r"\.ttf$",
    ),
    # C. Sans-Serif
    FontSpec(
        "Inter",
        "C",
        "raw_files",
        urls=(f"{_GF}/inter/Inter%5Bopsz%2Cwght%5D.ttf", f"{_GF}/inter/Inter-Italic%5Bopsz%2Cwght%5D.ttf"),
    ),
    FontSpec(
        "Geist",
        "C",
        "github_latest_regex",
        "vercel/geist-font",
        asset_regex=r"^geist-font-v.*\.zip$",
        member_regex=r"(?:^|/)Geist(Mono)?(-Italic)?\[wght\]\.ttf$",
    ),
    FontSpec(
        "IBM-Plex-Sans",
        "C",
        "raw_files",
        urls=(f"{_GF}/ibmplexsans/IBMPlexSans%5Bwdth%2Cwght%5D.ttf", f"{_GF}/ibmplexsans/IBMPlexSans-Italic%5Bwdth%2Cwght%5D.ttf"),
    ),
    FontSpec("IBM-Plex-Serif", "C", "raw_files", urls=_plex_static("ibmplexserif", "IBMPlexSerif")),
    FontSpec("IBM-Plex-Mono", "C", "raw_files", urls=_plex_static("ibmplexmono", "IBMPlexMono")),
    FontSpec("Manrope", "C", "raw_files", urls=(f"{_GF}/manrope/Manrope%5Bwght%5D.ttf",)),
    FontSpec(
        "PlusJakartaSans",
        "C",
        "raw_files",
        urls=(f"{_GF}/plusjakartasans/PlusJakartaSans%5Bwght%5D.ttf", f"{_GF}/plusjakartasans/PlusJakartaSans-Italic%5Bwght%5D.ttf"),
    ),
    FontSpec("Lexend", "C", "raw_files", urls=(f"{_GF}/lexend/Lexend%5Bwght%5D.ttf",)),
    FontSpec("SpaceGrotesk", "C", "raw_files", urls=(f"{_GF}/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf",)),
    FontSpec(
        "SF-Pro",
        "C",
        "apple_dmg",
        "https://devimages-cdn.apple.com/design/resources/download/SF-Pro.dmg",
        member_regex=r"(?:^|/)SF-Pro-(Display|Text)-(Light|Regular|Medium|Semibold|Bold)(Italic)?\.otf$",
    ),
    # D. Display (local CC0 v4.001 asset)
    FontSpec("Electroharmonix", "D", "local_file", local_rel="payload/fonts/Electroharmonix.otf"),
    # E. Serif
    FontSpec(
        "SourceSerif4",
        "E",
        "raw_files",
        urls=(f"{_GF}/sourceserif4/SourceSerif4%5Bopsz%2Cwght%5D.ttf", f"{_GF}/sourceserif4/SourceSerif4-Italic%5Bopsz%2Cwght%5D.ttf"),
    ),
    FontSpec(
        "Literata",
        "E",
        "raw_files",
        urls=(f"{_GF}/literata/Literata%5Bopsz%2Cwght%5D.ttf", f"{_GF}/literata/Literata-Italic%5Bopsz%2Cwght%5D.ttf"),
    ),
    FontSpec(
        "Newsreader",
        "E",
        "raw_files",
        urls=(f"{_GF}/newsreader/Newsreader%5Bopsz%2Cwght%5D.ttf", f"{_GF}/newsreader/Newsreader-Italic%5Bopsz%2Cwght%5D.ttf"),
    ),
    FontSpec(
        "Lora",
        "E",
        "raw_files",
        urls=(f"{_GF}/lora/Lora%5Bwght%5D.ttf", f"{_GF}/lora/Lora-Italic%5Bwght%5D.ttf"),
    ),
    # F. Compatibility / Fallback
    FontSpec("Carlito", "F", "raw_files", urls=tuple(f"{_GF}/carlito/Carlito-{s}.ttf" for s in ("Regular", "Bold", "Italic", "BoldItalic"))),
    FontSpec("Caladea", "F", "raw_files", urls=tuple(f"{_GF}/caladea/Caladea-{s}.ttf" for s in ("Regular", "Bold", "Italic", "BoldItalic"))),
    FontSpec(
        "DejaVu",
        "F",
        "github_latest_regex",
        "dejavu-fonts/dejavu-fonts",
        asset_regex=r"^dejavu-fonts-ttf-.*\.zip$",
        member_regex=r"(?:^|/)DejaVu(Sans|Serif|SansMono)(-(Bold|Oblique|BoldOblique))?\.ttf$",
    ),
]

GLOBAL_SUDO_TICKET_PATH = "/etc/sudoers.d/99-forge"
STEP_DELAY = 1.0
OP_DELAY = 0.3
PASSWORD = ""
_SUDO_TICKET_INSTALLED = False
_SUDO_TICKET_ATEXIT_REGISTERED = False
_SUDO_CLEANUP_WARNED = False
_SUDO_KEEPALIVE_STOP = threading.Event()


# =====================================================================
# 3. LOW-LEVEL HELPERS (Subprocess, File I/O, Sudo, Printing Summary)
# =====================================================================
CURRENT_STAGE = "General"
FAILED_ITEMS: list[tuple[str, str, str]] = []
WARNINGS: list[tuple[str, str]] = []
USER_NOTES: list[str] = []

ANSI_ESCAPE_RE = re.compile(r"\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)|\x1b\[[0-?]*[ -/]*[@-~]|\x1b[\(\)][0-9A-Za-z]|\x1b[@-Z\\-_]")
HTTP_HEADERS = {"User-Agent": "forge-deploy/2.0 (+https://github.com/white-wolf-err)"}
_EXPANDED_HREF = re.compile(r'href="(/[^"]+/releases/download/[^"]+)"')
_FONT_MAGIC = (b"\x00\x01\x00\x00", b"OTTO", b"true", b"ttcf")
_REGIONAL_SCRIPT_RE = re.compile(
    r"(?:^|[-_/])(devanagari|arabic|hebrew|thai|korean|japanese|chinese|cjk|indonesian|vietnamese|bengali|tamil|telugu|kannada|malayalam|gujarati|gurmukhi|oriya|sinhala|myanmar|khmer|lao|tibetan|armenian|georgian|ethiopic|cherokee)(?:[-_/.]|$)",
    re.IGNORECASE,
)


def get_sudo_password() -> str:
    try:
        password = getpass.getpass("[sudo] password: ")
    except (KeyboardInterrupt, EOFError):
        print()
        print_err("Sudo password prompt cancelled.")
        sys.exit(130)
    except Exception as e:  # noqa: BLE001
        print_err(f"Failed to read sudo password: {e}")
        sys.exit(1)

    if password:
        return password
    print_err("A non-empty sudo password is required.")
    sys.exit(1)


def record_fail(item: str, reason: str = "Failed", details: str = "") -> None:
    FAILED_ITEMS.append((CURRENT_STAGE, item, reason))
    log(f"[FAIL] [{CURRENT_STAGE}] {item} -> {reason}{f' : {details}' if details else ''}")


def record_warn(message: str) -> None:
    WARNINGS.append((CURRENT_STAGE, message))
    log(f"[WARN] [{CURRENT_STAGE}] {message}")


def record_note(message: str) -> None:
    if message not in USER_NOTES:
        USER_NOTES.append(message)


def print_summary() -> None:
    sections: list[RenderableType] = []

    if FAILED_ITEMS:
        sections.append("[error]✘ Failed[/error]")
        fail_table = Table(box=None, show_header=False, pad_edge=False, padding=(0, 2, 0, 0))
        fail_table.add_column("stage", style="dim")
        fail_table.add_column("item", style="pkg")
        fail_table.add_column("reason", style="error")
        for stage, item, reason in FAILED_ITEMS:
            fail_table.add_row(f"  ({stage})", item, reason)
        sections.append(fail_table)
    else:
        sections.append("[success]✔ All steps completed with zero failures.[/success]")

    if WARNINGS:
        sections.extend(["", "[warning] Warnings[/warning]"])
        sections.extend(f"  [dim]({stage})[/dim] {msg}" for stage, msg in WARNINGS)

    if USER_NOTES:
        sections.extend(["", "[focal]Notes[/focal]"])
        sections.extend(f"  [sub]->[/sub] {msg}" for msg in USER_NOTES)

    sections.extend(["", f"[dim]Target:[/dim] {DISTRO}  [dim]Log:[/dim] [accent]{LOG_PATH}[/accent]"])

    summary_title = "[header]Summary (Dry Run)[/header]" if RUNTIME.dry_run else "[header]Summary[/header]"
    console.print()
    console.print(
        Panel.fit(
            Group(*sections),
            title=summary_title,
            title_align="left",
            border_style="error" if FAILED_ITEMS else "dim",
            padding=(1, 2),
        )
    )


def clean_log_text(raw: str) -> str:
    text = ANSI_ESCAPE_RE.sub("", raw)
    cleaned_lines: list[str] = []
    for line in text.splitlines():
        if "\r" in line:
            parts = [p for p in line.split("\r") if p.strip()]
            line = parts[-1] if parts else ""
        cleaned_lines.append(line.rstrip())
    return "\n".join(cleaned_lines)


def log(content: str) -> None:
    if not content:
        return
    with open(LOG_PATH, "a", encoding="utf-8") as f:
        f.write(f"{clean_log_text(content).rstrip()}\n")


def _wait(seconds: float) -> None:
    if seconds > 0:
        time.sleep(min(0.05, seconds * 0.15) if RUNTIME.fast else seconds)


def _is_readonly_cmd(cmd: list[str]) -> bool:
    """Commands safe to run during --dry-run to inspect actual host state."""
    return (
        len(cmd) >= 2
        and cmd[:2]
        in (
            ["pacman", "-Q"],
            ["flatpak", "info"],
            ["systemctl", "is-enabled"],
            ["systemctl", "is-active"],
            ["systemctl", "list-unit-files"],
            ["sysctl", "-n"],
        )
    ) or cmd == ["rustup", "run", "stable", "rustc", "--version"]


def run_cmd(cmd: list[str], cwd: Path | None = None, timeout_limit: int | None = None) -> bool:
    """Executes a command silently, captures combined output to log, and returns success."""
    if RUNTIME.dry_run and not _is_readonly_cmd(cmd):
        log(f"[DRY-RUN] Would run: {' '.join(cmd)}")
        _wait(0.15)
        return True

    log(f"$ {' '.join(cmd)}")
    clean_env = {**os.environ, "NO_COLOR": "1", "TERM": "dumb"}

    try:
        proc = subprocess.run(
            cmd,
            cwd=cwd,
            env=clean_env,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            check=False,
            timeout=timeout_limit,
        )
        if proc.stdout:
            log(proc.stdout)
        return proc.returncode == 0
    except FileNotFoundError:
        log(f"Command not found: {cmd[0]}")
        return False
    except subprocess.TimeoutExpired:
        log(f"Command timed out after {timeout_limit}s: {' '.join(cmd)}")
        return False


def is_installed(package_name: str, pkg_mgr: str = "pacman") -> bool:
    """Queries pacman or flatpak local database to check if a package is installed."""
    if pkg_mgr.lower() == "flatpak":
        return run_cmd(["flatpak", "info", "--user", package_name])
    return run_cmd(["pacman", "-Q", package_name])


def cleanup_dir(target_dir: Path) -> None:
    """Removes a build directory, escalating to non-interactive sudo if needed."""
    if RUNTIME.dry_run:
        log(f"[DRY-RUN] Would remove directory: {target_dir}")
        return
    if not target_dir.exists():
        return
    try:
        shutil.rmtree(target_dir)
        log(f"Removed directory: {target_dir}")
    except PermissionError:
        log(f"Permission denied removing {target_dir}; escalating to sudo.")
        if not run_cmd(["sudo", "-n", "rm", "-rf", str(target_dir)]):
            record_warn(f"Could not remove temporary directory: {target_dir}")


def _sudo_n(args: list[str]) -> bool:
    proc = subprocess.run(["sudo", "-n", *args], text=True, capture_output=True, check=False)
    log(f"$ sudo -n {' '.join(args)}\n{proc.stdout}{proc.stderr}")
    return proc.returncode == 0


def setup_sudo_ticket_file() -> None:
    global _SUDO_TICKET_INSTALLED, _SUDO_TICKET_ATEXIT_REGISTERED, _SUDO_CLEANUP_WARNED
    with tempfile.NamedTemporaryFile(
        mode="w",
        encoding="utf-8",
        prefix="99-forge-",
        dir="/tmp",
        delete=False,
    ) as tf:
        tf.write(f"Defaults:{getpass.getuser()} timestamp_type=global\n")
        tmp = Path(tf.name)

    try:
        if not _sudo_n(["visudo", "-cf", str(tmp)]):
            print_err("Generated sudoers drop-in failed visudo validation.")
            record_warn("Failed visudo check for global sudo ticket; long builds may prompt for sudo.")
            return

        if not _SUDO_TICKET_ATEXIT_REGISTERED:
            atexit.register(cleanup_sudo_ticket_file)
            _SUDO_TICKET_ATEXIT_REGISTERED = True

        _SUDO_CLEANUP_WARNED = False
        _SUDO_TICKET_INSTALLED = True
        if not _sudo_n(["install", "-m", "0440", "-o", "root", "-g", "root", str(tmp), GLOBAL_SUDO_TICKET_PATH]):
            _SUDO_TICKET_INSTALLED = False
            print_err("Failed to install global sudo ticket drop-in.")
            record_warn("Failed to install global sudo ticket; long builds may prompt for sudo.")
    finally:
        tmp.unlink(missing_ok=True)

    if subprocess.run(["sudo", "-v", "-S", "-p", ""], check=False, text=True, input=PASSWORD + "\n").returncode != 0:
        print_err("Sudo re-authentication failed.")
        sys.exit(1)


def cleanup_sudo_ticket_file() -> None:
    global _SUDO_TICKET_INSTALLED, _SUDO_CLEANUP_WARNED
    _SUDO_KEEPALIVE_STOP.set()
    if RUNTIME.dry_run or not _SUDO_TICKET_INSTALLED:
        return

    proc = subprocess.run(
        ["sudo", "-n", "rm", "-f", GLOBAL_SUDO_TICKET_PATH],
        check=False,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        start_new_session=True,
    )
    if proc.stdout:
        log(proc.stdout)

    if proc.returncode != 0 and PASSWORD:
        proc = subprocess.run(
            ["sudo", "-S", "-p", "", "rm", "-f", GLOBAL_SUDO_TICKET_PATH],
            input=PASSWORD + "\n",
            check=False,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            start_new_session=True,
        )
        if proc.stdout:
            log(proc.stdout)

    if proc.returncode == 0:
        _SUDO_TICKET_INSTALLED = False
        _SUDO_CLEANUP_WARNED = False
        log(f"Removed global sudo ticket: {GLOBAL_SUDO_TICKET_PATH}")
    elif not _SUDO_CLEANUP_WARNED:
        _SUDO_CLEANUP_WARNED = True
        print_err(f"Failed to remove {GLOBAL_SUDO_TICKET_PATH}")
        record_warn(f"Leftover sudoers ticket at {GLOBAL_SUDO_TICKET_PATH} — remove manually.")


def setup_sudo() -> None:
    """Validates sudo upfront and runs a background thread to keep tickets refreshed."""
    global PASSWORD
    if RUNTIME.dry_run:
        print_focal("Authenticating sudo credentials... (dry-run)")
        print_ok("Sudo authentication skipped in dry-run mode.")
        log("[DRY-RUN] Sudo authentication skipped.")
        return

    if not shutil.which("sudo"):
        print_err("sudo command not found.")
        sys.exit(1)

    PASSWORD = get_sudo_password()
    print_focal("Authenticating sudo credentials...")
    if subprocess.run(["sudo", "-v", "-S", "-p", ""], check=False, text=True, input=PASSWORD + "\n").returncode != 0:
        print_err("Sudo authentication failed.")
        sys.exit(1)

    _SUDO_KEEPALIVE_STOP.clear()

    def _keep_alive() -> None:
        while not _SUDO_KEEPALIVE_STOP.wait(60):
            if subprocess.run(["sudo", "-n", "-v"], capture_output=True, check=False).returncode != 0:
                log("Sudo ticket keep-alive failed; terminating script cleanly.")
                os.kill(os.getpid(), signal.SIGTERM)
                return

    threading.Thread(target=_keep_alive, daemon=True).start()
    print_ok("Sudo credentials cached.")
    print_sub("Configuring global sudo timestamp ticket...")
    setup_sudo_ticket_file()
    time.sleep(0.8)
    console.clear()


def is_process_running(proc_name: str) -> bool:
    return subprocess.run(["pgrep", "-x", proc_name], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0


# =====================================================================
# 4. UI FORMATTING HELPERS
# =====================================================================
def print_stage_header(text: str, icon: str = "") -> None:
    """Major step boundary styling with padding."""
    global STEP_COUNTER, CURRENT_STAGE
    if STEP_COUNTER >= 1:
        _wait(STEP_DELAY)
    STEP_COUNTER += 1
    CURRENT_STAGE = text
    prefix = f"{icon} " if icon else ""
    log(f"============================== {text.upper()} ==============================")
    console.print()
    console.print(f"[bold black on #ff757f] {prefix}STEP-{STEP_COUNTER}: {text.upper()} ")
    console.print()


def print_banner() -> None:
    ascii_text = """
    ▄████████     ███      ▄██████▄    ▄▄▄▄███▄▄▄▄    ▄█   ▄████████
  ███    ███ ▀█████████▄ ███    ███ ▄██▀▀▀███▀▀▀██▄ ███  ███    ███
  ███    ███    ▀███▀▀██ ███    ███ ███   ███   ███ ███▌ ███    █▀ 
  ███    ███     ███   ▀ ███    ███ ███   ███   ███ ███▌ ███       
▀███████████     ███     ███    ███ ███   ███   ███ ███▌ ███       
  ███    ███     ███     ███    ███ ███   ███   ███ ███  ███    █▄ 
  ███    ███     ███     ███    ███ ███   ███   ███ ███  ███    ███
  ███    █▀     ▄████▀    ▀██████▀   ▀█   ███   █▀  █▀   ████████▀        
    """
    console.print(Text(ascii_text, style="#a0cc6a"))
    console.print(f" [bold]Initializing Forge deployment[/bold] [dim]({DISTRO})[/dim]...")
    if RUNTIME.dry_run:
        console.print(" [ui.warning]==> DRY RUN MODE:[/ui.warning] No changes will be applied to your system.")
    console.print(f" [dim]==> Log file created at: [accent]{LOG_PATH}[/accent][/dim]")


# =====================================================================
# 5. AUR & FLATPAK ENGINES
# =====================================================================
def find_existing_aur_helper() -> str | None:
    return next((h for h in ("paru", "yay") if shutil.which(h)), None)


def bootstrap_aur_helper(helper: str = "yay") -> bool:
    """Clones, compiles via makepkg, and installs an AUR helper."""
    url = f"https://aur.archlinux.org/{helper}.git"
    clone_dir = Path(f"/tmp/{helper}")

    if RUNTIME.dry_run:
        log(f"[DRY-RUN] Would bootstrap {helper} from {url}")
        print_ok(f"[dry-run] Would bootstrap {helper} from {url}.")
        return True

    cleanup_dir(clone_dir)
    try:
        with console.status(f"[focal]==>[/focal] Bootstrapping {helper} from [accent]{url}[/accent] [1/3]") as status:
            if not run_cmd(["git", "clone", url, str(clone_dir)]):
                print_err(f"Failed to clone {helper} repository.")
                record_fail(helper, "git clone failed", details=url)
                return False

            status.update(f"[focal]==>[/focal] Building {helper} with makepkg... [2/3]")
            if not run_cmd(["makepkg", "-f", "-s", "--noconfirm"], cwd=clone_dir):
                print_err(f"makepkg compilation failed for {helper}.")
                record_fail(helper, "makepkg failed", details=f"cwd={clone_dir}")
                return False

            status.update(f"[focal]==>[/focal] Installing built {helper} package... [3/3]")
            matches = list(clone_dir.glob(f"{helper}-[!d]*.zst"))
            if not matches:
                print_err(f"Built .zst package artifact not found for {helper}.")
                record_fail(helper, "missing .zst artifact", details=f"dir={clone_dir}")
                return False

            built_pkg = str(matches[0])
            if not run_cmd(["sudo", "-n", "pacman", "-U", "--noconfirm", built_pkg]):
                print_err(f"pacman -U failed to install {helper}.")
                record_fail(helper, "pacman -U failed", details=built_pkg)
                return False

        print_ok(f"{helper} bootstrapped and installed successfully.")
        return True
    finally:
        cleanup_dir(clone_dir)


def get_aur_install_command(helper: str, package: str) -> list[str]:
    if helper == "yay":
        return ["yay", "-S", "--needed", "--noconfirm", "--answerdiff", "None", "--answerclean", "None", package]
    return ["paru", "-S", "--needed", "--noconfirm", "--skipreview", package]


def install_flatpak() -> bool:
    return run_cmd(["sudo", "-n", "pacman", "-S", "flatpak", "--noconfirm", "--needed"])


def add_flatpak_repo(name: str, url: str) -> bool:
    return run_cmd(["flatpak", "remote-add", "--user", "--if-not-exists", name, url])


# =====================================================================
# 6. SHARED CALM STREAM UI, TRANSFER & FILE HELPERS
# =====================================================================
OpKind = Literal["symlink", "copy"]


@dataclass(frozen=True, slots=True)
class FileOp:
    source: Path
    dest: Path
    user: bool = True
    kind: OpKind = "symlink"

    @property
    def sudo(self) -> bool:
        return not self.user


@dataclass(frozen=True, slots=True)
class _TaskResult:
    status: Literal["configured", "ready", "warn", "fail"]
    verb: str = ""
    note: str = ""
    fatal: bool = False


def _ui_width() -> int:
    return min(UI_MAX_WIDTH, console.width)


def _make_grid(width: int) -> Table:
    return Table(
        box=None,
        show_header=False,
        show_edge=False,
        pad_edge=False,
        collapse_padding=True,
        padding=0,
        expand=False,
        width=width,
    )


def _fmt_dur(seconds: float) -> str:
    return f"{seconds:.1f}s"


def _fit_left_ellipsis(path: str, max_len: int) -> str:
    if max_len <= 4:
        return "…"
    if len(path) <= max_len:
        return path
    kept: list[str] = []
    for part in reversed(path.split("/")):
        if len("…/" + "/".join([part, *kept])) > max_len:
            break
        kept.insert(0, part)
    return "…/" + "/".join(kept) if kept else "…" + path[-(max_len - 1) :]


def _make_short_progress(label: str, total: int) -> tuple[Progress, TaskID]:
    progress = Progress(
        TextColumn(f"[ui.label]{label}[/ui.label]"),
        BarColumn(bar_width=20, style="bar.back", complete_style="bar.fill", finished_style="bar.done"),
        TaskProgressColumn(),
        TextColumn("[ui.dim]{task.completed}/{task.total}[/ui.dim]"),
        TextColumn("[ui.dim]{task.elapsed:.1f}s[/ui.dim]"),
        console=console,
        expand=False,
    )
    return progress, progress.add_task("", total=total)


def _make_byte_progress(label: str) -> Progress:
    return Progress(
        TextColumn(f"[ui.label]{label}[/ui.label]"),
        BarColumn(bar_width=20, style="bar.back", complete_style="bar.fill", finished_style="bar.done"),
        DownloadColumn(),
        TransferSpeedColumn(),
        console=console,
        expand=False,
    )


def _make_live_bar_layout(spinner: Spinner, status: Text | None, right_counts: Text, bar_renderable: RenderableType) -> RenderableType:
    info_row = _make_grid(max(24, _ui_width() - 6))
    info_row.add_column(width=2, no_wrap=True)
    info_row.add_column(ratio=1)
    info_row.add_column(justify="right", no_wrap=True)
    info_row.add_row(
        Text("") if status is None else spinner,
        Text("Preparing…", style="ui.muted") if status is None else status,
        right_counts,
    )
    return Group(Padding(info_row, (0, 2, 0, 4)), Padding(bar_renderable, (1, 3, 0, 4)))


def _counts_pill(
    ok_count: int,
    ok_word: str = "",
    *,
    cached_count: int | None = None,
    cached_word: str = "",
    warn_count: int = 0,
    fail_count: int = 0,
    fail_word: str = "failed",
) -> Text:
    out = Text()
    out.append(f"✔ {ok_count} {ok_word}".rstrip(), style="ui.success")
    if cached_count is not None:
        out.append(" · ", style="ui.muted")
        out.append(f"— {cached_count} {cached_word}".rstrip(), style="ui.muted")
    if warn_count:
        out.append(" · ", style="ui.muted")
        out.append(f"⚠ {warn_count}", style="ui.warning")
    if fail_count:
        out.append(" · ", style="ui.muted")
        out.append(f"✘ {fail_count} {fail_word}".rstrip(), style="ui.error")
    return out


def _event_row(
    glyph: str,
    glyph_style: str,
    body: Text,
    right: Text | None = None,
    *,
    verb: tuple[str, str] | None = None,
) -> Table:
    """Compact single-line event row used across package, tool, font, tuning, and VM runners."""
    row = _make_grid(_ui_width())
    row.add_column(width=4, no_wrap=True)
    if verb is not None:
        row.add_column(width=13, no_wrap=True)
    row.add_column(ratio=1, no_wrap=verb is not None)
    if right is not None:
        row.add_column(width=8, justify="right", no_wrap=True)

    cells: list[RenderableType] = [Text(f"  {glyph}", style=glyph_style)]
    if verb is not None:
        cells.append(Text(verb[0], style=verb[1]))
    cells.append(body)
    if right is not None:
        cells.append(right)
    row.add_row(*cells)
    return row


def _build_cached_line(names: list[str], verb: str = "up to date", preview_limit: int = 3) -> Text | None:
    if not names:
        return None
    count = len(names)
    max_preview = max(16, _ui_width() - len(f"  — {count} {verb}  ") - 2)
    selected: list[str] = []
    for name in names[:preview_limit]:
        rem = count - (len(selected) + 1)
        suffix = f", +{rem} more" if rem > 0 else ""
        if selected and len(", ".join([*selected, name])) + len(suffix) > max_preview:
            break
        selected.append(name)

    rem = count - len(selected)
    preview = ", ".join(selected) + (f", +{rem} more" if rem > 0 else "")
    if len(preview) > max_preview:
        preview = _fit_left_ellipsis(preview, max_preview)
    return Text.assemble(("  — ", "ui.muted"), (f"{count} {verb}", "ui.muted"), (f"  ({preview})", "ui.dim"))


def _print_done_footer(label: str, elapsed: float, counts: Text) -> None:
    console.print()
    done_row = _make_grid(max(20, _ui_width() - 2))
    done_row.add_column(ratio=1)
    done_row.add_column(justify="right", no_wrap=True)
    done_row.add_row(
        Text.assemble(("  → ", "ui.accent"), (f"{label} ", "ui.label"), ("done in ", "ui.muted"), (_fmt_dur(elapsed), "bold")),
        counts,
    )
    console.print(Padding(done_row, (0, 2, 0, 0)))


def _render_live_table_with_status(rows_table: Table, spinner: Spinner, status: Text | None) -> RenderableType:
    if status is None:
        return rows_table
    status_row = _make_grid(max(20, _ui_width() - 4))
    status_row.add_column(width=2, no_wrap=True)
    status_row.add_column(ratio=1)
    status_row.add_row(spinner, status)
    elements: list[RenderableType] = [rows_table]
    if rows_table.row_count > 0:
        elements.append(Text(""))
    elements.append(Padding(status_row, (0, 2, 0, 2)))
    return Group(*elements)


def _run_task_stream(
    bar_label: str,
    footer_label: str,
    tasks: list[tuple[str, Callable[[], _TaskResult]]],
) -> bool:
    """Shared Calm Stream foldable task runner for system tuning and VM setup."""
    total_tasks = len(tasks)
    if total_tasks == 0:
        return True

    t0 = time.monotonic()
    done = ok_count = ready_count = 0
    ready_streak: list[str] = []
    warns: list[tuple[str, str]] = []
    fails: list[tuple[str, str]] = []
    aborted = False

    spinner = Spinner("dots", style="ui.accent")
    active_task = ""
    active_start = 0.0
    bar, task_id = _make_short_progress(bar_label, total_tasks)

    def render_ticker() -> RenderableType:
        st = (
            Text.assemble(
                f"[{done + 1:02d}/{total_tasks:02d}]  ",
                (active_task, "ui.pkg"),
                ("  configuring  ", "ui.accent"),
                (f"{time.monotonic() - active_start:.1f}s", "ui.accent"),
            )
            if active_task
            else None
        )
        counts = _counts_pill(ok_count, cached_count=ready_count or None, warn_count=len(warns), fail_count=len(fails))
        return _make_live_bar_layout(spinner, st, counts, bar)

    def flush_ready(live: Live) -> None:
        if (line := _build_cached_line(ready_streak, verb="already ready", preview_limit=2)) is not None:
            live.console.print(line)
            ready_streak.clear()

    with Live(get_renderable=render_ticker, console=console, refresh_per_second=12, transient=True) as live:
        for label, task_fn in tasks:
            active_task, active_start = label, time.monotonic()
            _wait(0.08)
            res = task_fn()
            dur = Text(_fmt_dur(time.monotonic() - active_start), style="ui.dim")

            if res.status == "ready":
                ready_count += 1
                ready_streak.append(label)
                done += 1
                bar.advance(task_id, 1)
                continue

            flush_ready(live)
            if res.status == "configured":
                ok_count += 1
                row = _event_row("✔", "ui.success", Text(label, style="ui.pkg"), dur, verb=(res.verb or "Configured", "ui.success"))
            elif res.status == "warn":
                warns.append((label, res.note))
                row = _event_row("⚠", "ui.warning", Text(label, style="ui.warning"), dur, verb=(res.verb or "Warning", "ui.warning"))
            else:
                fails.append((label, res.note))
                row = _event_row("✘", "ui.error", Text(label, style="ui.error"), dur, verb=(res.verb or "Failed", "ui.error"))

            live.console.print(row)
            done += 1
            bar.advance(task_id, 1)
            _wait(OP_DELAY * 0.4)

            if res.fatal:
                aborted = True
                break

        flush_ready(live)

    elapsed = time.monotonic() - t0
    log(f"[{footer_label}] Completed in {elapsed:.1f}s: configured={ok_count}, ready={ready_count}, warnings={len(warns)}, failed={len(fails)}")
    _print_done_footer(
        footer_label,
        elapsed,
        _counts_pill(ok_count, "configured", cached_count=ready_count, cached_word="ready", warn_count=len(warns), fail_count=len(fails)),
    )

    for w_label, w_note in warns:
        console.print(Text.assemble(("    ⚠ ", "ui.warning"), (w_label, "ui.pkg"), (f": {w_note}", "ui.dim")))
    for f_label, f_note in fails:
        console.print(Text.assemble(("    ✘ ", "ui.error"), (f_label, "ui.pkg"), (f": {f_note}", "ui.dim")))
    if fails:
        console.print(Text.assemble(("    Log: ", "ui.muted"), (str(LOG_PATH), "ui.accent")))
    return not aborted and not fails


# -- GitHub / HTTP transfer & archive helpers --------------------------
def _sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest().lower()


def _parse_sha256sums(raw: str, asset_name: str) -> str | None:
    for line in raw.splitlines():
        parts = line.strip().split()
        if len(parts) == 2 and Path(parts[1].lstrip("*")).name == asset_name:
            return parts[0].lower()
    return None


def _resolve_latest_release(client: httpx.Client, repo: str, asset_regex: str) -> tuple[str, str, str]:
    """Resolve (tag, download_url, asset_name) via /releases/latest redirect + expanded_assets (zero GitHub API calls)."""
    resp = client.head(f"https://github.com/{repo}/releases/latest", follow_redirects=False)
    location = resp.headers.get("location", "")
    if resp.status_code not in (301, 302, 303, 307, 308) or "/tag/" not in location:
        raise ValueError(f"cannot resolve latest tag for {repo} (HTTP {resp.status_code})")
    tag = unquote(location.rsplit("/tag/", 1)[1])
    page = client.get(f"https://github.com/{repo}/releases/expanded_assets/{quote(tag, safe='')}")
    page.raise_for_status()
    rx = re.compile(asset_regex)
    for href in _EXPANDED_HREF.findall(page.text):
        name = unquote(href.rsplit("/", 1)[-1])
        if rx.search(name):
            return tag, f"https://github.com{href}", name
    raise ValueError(f"no asset in {repo}@{tag} matched {asset_regex}")


def _stream_to_tempfile(
    client: httpx.Client,
    url: str,
    *,
    byte_progress: Progress,
    on_state: Callable[[str, bool], None],
) -> tuple[Path, int, str]:
    """Stream URL to a temporary file on disk, activating the byte progress bar only after 200 OK."""
    tmp = tempfile.NamedTemporaryFile(prefix="forge-dl-", delete=False)
    tmp_path = Path(tmp.name)
    size = 0
    dl_task: TaskID | None = None
    on_state("connecting", False)
    try:
        with tmp, client.stream("GET", url) as resp:
            resp.raise_for_status()
            ctype = resp.headers.get("content-type", "").lower()
            if "text/html" in ctype:
                raise ValueError(f"unexpected HTML response ({ctype})")
            total = int(resp.headers.get("content-length", 0)) or None
            dl_task = byte_progress.add_task("", total=total)
            on_state("downloading", True)
            for chunk in resp.iter_bytes(chunk_size=65536):
                tmp.write(chunk)
                size += len(chunk)
                byte_progress.update(dl_task, completed=resp.num_bytes_downloaded)
            return tmp_path, size, str(resp.url)
    except Exception:
        tmp_path.unlink(missing_ok=True)
        raise
    finally:
        if dl_task is not None:
            byte_progress.remove_task(dl_task)
        on_state("processing", False)


def _is_valid_font_bytes(data: bytes) -> bool:
    return len(data) >= 12 and data[:4] in _FONT_MAGIC


def _is_valid_font_file(path: Path) -> bool:
    try:
        with path.open("rb") as fh:
            return fh.read(4) in _FONT_MAGIC
    except OSError:
        return False


def _extract_font_archive(archive_path: Path, filename_hint: str, dest_dir: Path, member_regex: str) -> int:
    pattern = re.compile(member_regex, re.IGNORECASE)
    dest_dir.mkdir(parents=True, exist_ok=True)
    written: set[Path] = set()

    if zipfile.is_zipfile(archive_path) or filename_hint.lower().endswith(".zip"):
        with zipfile.ZipFile(archive_path) as zf:
            for member in zf.namelist():
                if member.endswith("/") or member.startswith("__MACOSX/"):
                    continue
                if _REGIONAL_SCRIPT_RE.search(member) or not pattern.search(member):
                    continue
                raw = zf.read(member)
                if not _is_valid_font_bytes(raw):
                    continue
                out_file = dest_dir / Path(member).name
                out_file.write_bytes(raw)
                written.add(out_file)
        return len(written)

    with tarfile.open(archive_path, mode="r:*") as tf:
        for info in tf.getmembers():
            if not info.isfile():
                continue
            if _REGIONAL_SCRIPT_RE.search(info.name) or not pattern.search(info.name):
                continue
            fh = tf.extractfile(info)
            if fh is None:
                continue
            raw = fh.read()
            if not _is_valid_font_bytes(raw):
                continue
            out_file = dest_dir / Path(info.name).name
            out_file.write_bytes(raw)
            written.add(out_file)
    return len(written)


def _extract_apple_dmg(dmg_path: Path, dest_dir: Path, member_regex: str) -> int:
    """Extract selected OTF/TTF fonts from Apple's SF-Pro.dmg using 7z + bsdtar."""
    if not shutil.which("7z"):
        raise RuntimeError("7z binary required to extract SF-Pro.dmg")
    pattern = re.compile(member_regex, re.IGNORECASE)
    dest_dir.mkdir(parents=True, exist_ok=True)
    written: set[Path] = set()

    with tempfile.TemporaryDirectory(prefix="forge-dmg-") as work:
        work_dir = Path(work)
        stage_pkg, stage_payload, stage_fonts = work_dir / "pkg", work_dir / "payload", work_dir / "fonts"
        for d in (stage_pkg, stage_payload, stage_fonts):
            d.mkdir()

        subprocess.run(["7z", "e", "-y", f"-o{stage_pkg}", str(dmg_path), "*.pkg"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        pkgs = list(stage_pkg.glob("*.pkg"))
        if not pkgs:
            raise ValueError("no .pkg installer found inside SF-Pro.dmg")

        subprocess.run(["7z", "x", "-y", f"-o{stage_payload}", str(pkgs[0])], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        payloads = [p for p in stage_payload.rglob("Payload") if p.is_file()]
        if not payloads:
            raise ValueError("no Payload archive found inside SFProFonts.pkg")

        if shutil.which("bsdtar"):
            subprocess.run(["bsdtar", "-xf", str(payloads[0]), "-C", str(stage_fonts)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        else:
            subprocess.run(["7z", "x", "-y", f"-o{stage_fonts}", str(payloads[0])], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        for font_file in stage_fonts.rglob("*"):
            if not font_file.is_file():
                continue
            rel = str(font_file.relative_to(stage_fonts))
            if _REGIONAL_SCRIPT_RE.search(rel) or not pattern.search(rel):
                continue
            if not _is_valid_font_file(font_file):
                continue
            out_file = dest_dir / font_file.name
            shutil.copy2(font_file, out_file)
            written.add(out_file)

    return len(written)


def _install_rig_completions(bin_path: Path, *, force: bool) -> tuple[int, list[str]]:
    """Generate shell completions for rig and refresh zsh zcompdump when _rig changes."""
    targets = [
        ("zsh", Path.home() / ".local" / "share" / "zsh" / "site-functions" / "_rig"),
        ("bash", Path.home() / ".local" / "share" / "bash-completion" / "completions" / "rig"),
        ("fish", Path.home() / ".local" / "share" / "fish" / "vendor_completions.d" / "rig.fish"),
    ]
    if not force and all(dest.is_file() and dest.stat().st_size > 0 for _, dest in targets):
        return 0, []
    if RUNTIME.dry_run:
        for shell_name, dest in targets:
            log(f"[rig] [DRY-RUN] Would generate {shell_name} completion -> {dest}")
        return len(targets), []

    written = 0
    errors: list[str] = []
    zsh_updated = False
    for shell_name, dest in targets:
        try:
            proc = subprocess.run([str(bin_path), "completion", shell_name], capture_output=True, text=True, timeout=10, check=False)
            if proc.returncode != 0 or not proc.stdout.strip():
                errors.append(f"{shell_name}: exit {proc.returncode}")
                continue
            if dest.is_file() and dest.read_text(encoding="utf-8", errors="ignore") == proc.stdout:
                continue
            dest.parent.mkdir(parents=True, exist_ok=True)
            tmp = dest.with_name(f".{dest.name}.tmp.{os.getpid()}")
            tmp.write_text(proc.stdout, encoding="utf-8")
            os.replace(tmp, dest)
            written += 1
            if shell_name == "zsh":
                zsh_updated = True
            log(f"[rig] Installed {shell_name} completion -> {dest}")
        except (OSError, subprocess.SubprocessError) as exc:
            errors.append(f"{shell_name}: {exc}")

    if zsh_updated:
        zsh_cache = Path.home() / ".cache" / "zsh"
        for dump in zsh_cache.glob("zcompdump*"):
            dump.unlink(missing_ok=True)
        log("[rig] Invalidated ~/.cache/zsh/zcompdump* so zsh reloads _rig.")
    return written, errors


# -- package install table runner --------------------------------------
def install_packages_with_table(packages: list[str], manager_type: str, aur_helper: str = "") -> bool:
    """Calm event-driven loop for Pacman, AUR, and Flatpak package installations."""
    if not packages:
        log(f"[{manager_type}] No packages to install; skipping.")
        return True

    total = len(packages)
    done_count = installed_count = cached_count = 0
    failed_names: list[str] = []
    cached_streak: list[str] = []
    t0 = time.monotonic()

    tool = (aur_helper or "paru") if manager_type == "aur" else manager_type
    spinner = Spinner("dots", style="ui.accent")
    active_pkg = ""
    active_start = 0.0
    is_installing = False
    progress, task_id = _make_short_progress(tool, total)

    console.print()

    def render_ticker() -> RenderableType:
        if not active_pkg:
            status: Text | None = None
        else:
            status = Text.assemble(f"[{done_count + 1:02d}/{total:02d}]  ", (active_pkg, "ui.pkg"))
            if is_installing:
                status.append(f"  installing  {time.monotonic() - active_start:.1f}s", style="ui.accent")
            else:
                status.append("  checking", style="ui.muted")
        counts = _counts_pill(installed_count, cached_count=cached_count, fail_count=len(failed_names), fail_word="")
        return _make_live_bar_layout(spinner, status, counts, progress)

    def flush_cached(live: Live) -> None:
        if (line := _build_cached_line(cached_streak)) is not None:
            live.console.print(line)
            cached_streak.clear()

    with Live(get_renderable=render_ticker, console=console, refresh_per_second=12, transient=True) as live:
        for pkg in packages:
            active_pkg, active_start, is_installing = pkg, time.monotonic(), False
            _wait(0.03)

            if is_installed(pkg, manager_type):
                cached_count += 1
                cached_streak.append(pkg)
                done_count += 1
                progress.advance(task_id, 1)
                continue

            flush_cached(live)
            is_installing = True
            if manager_type == "pacman":
                cmd = ["sudo", "-n", "pacman", "-S", "--noconfirm", "--needed", pkg]
            elif manager_type == "flatpak":
                cmd = ["flatpak", "install", "--user", "--noninteractive", "--assumeyes", pkg]
            else:
                cmd = get_aur_install_command(tool, pkg)

            pkg_start = time.monotonic()
            success = run_cmd(cmd)
            pkg_elapsed = time.monotonic() - pkg_start

            if success:
                installed_count += 1
                live.console.print(_event_row("✔", "ui.success", Text.assemble(("Installed  ", "ui.success"), (pkg, "ui.pkg")), Text(_fmt_dur(pkg_elapsed), style="ui.dim")))
            else:
                failed_names.append(pkg)
                record_fail(pkg, f"{manager_type} install failed", details=" ".join(cmd))
                live.console.print(_event_row("✘", "ui.error", Text.assemble(("Failed     ", "ui.error"), (pkg, "ui.error"), (f"  ({tool} failed)", "ui.dim"))))

            done_count += 1
            progress.advance(task_id, 1)
            _wait(OP_DELAY)

        flush_cached(live)

    total_elapsed = time.monotonic() - t0
    failed_count = len(failed_names)
    log(f"[{tool}] Completed in {total_elapsed:.1f}s: installed={installed_count}, cached={cached_count}, failed={failed_count}")
    if failed_names:
        log(f"[{tool}] Failed packages: {', '.join(failed_names)}")

    console.print()
    done_line = Text.assemble(("  → ", "ui.accent"), (f"{tool} ", "ui.label"), (_fmt_dur(total_elapsed), "bold"), ("  ", ""))
    done_line.append_text(_counts_pill(installed_count, cached_count=cached_count, fail_count=failed_count, fail_word=""))

    if failed_names:
        if manager_type == "pacman":
            retry_cmd = f"sudo pacman -S --needed {' '.join(failed_names)}"
        elif manager_type == "flatpak":
            retry_cmd = f"flatpak install --user {' '.join(failed_names)}"
        else:
            retry_cmd = f"{tool} -S --needed {' '.join(failed_names)}"
        done_line.append(f"  ↻ {retry_cmd}", style="ui.warning")

    console.print(done_line)
    if failed_names:
        console.print(Text.assemble(("    Log: ", "ui.muted"), (str(LOG_PATH), "ui.accent")))
    return failed_count == 0


# -- root config & file operation helpers ------------------------------
def _write_root_conf(dest: Path, content: str, mode: str = "0644") -> bool:
    """Safely installs a root-owned file via /tmp + install -D."""
    if RUNTIME.dry_run:
        log(f"[DRY-RUN] Would write root file ({mode}): {dest}")
        return True
    tmp = Path(f"/tmp/forge-{dest.name}-{os.getpid()}")
    tmp.write_text(content, encoding="utf-8")
    try:
        return run_cmd(["sudo", "-n", "install", "-D", "-m", mode, "-o", "root", "-g", "root", str(tmp), str(dest)])
    finally:
        tmp.unlink(missing_ok=True)


def _sync_root_file(dest: Path, content: str, mode: str = "0644") -> _TaskResult:
    """Idempotently writes a root-owned drop-in, returning 'ready' when content & mode match."""
    desired_mode = int(mode, 8)
    try:
        if dest.is_file() and dest.read_text(encoding="utf-8") == content and stat.S_IMODE(dest.stat().st_mode) == desired_mode:
            return _TaskResult("ready")
    except OSError:
        pass
    if _write_root_conf(dest, content, mode=mode):
        return _TaskResult("configured")
    record_fail(str(dest), "failed to write root config")
    return _TaskResult("fail", verb="Failed", note=f"failed to write {dest}")


def _resolve_src(repo_dir: Path, raw: str) -> Path:
    p = Path(raw).expanduser()
    return p if p.is_absolute() else repo_dir / p


def _probe_path(path: Path, sudo: bool, *, follow: bool, flags: tuple[str, ...]) -> bool:
    """Checks path presence (following symlinks only when requested), escalating to sudo on restricted root dirs."""
    try:
        path.stat() if follow else path.lstat()
        return True
    except FileNotFoundError:
        return False
    except PermissionError:
        return sudo and any(run_cmd(["sudo", "-n", "test", flag, str(path)]) for flag in flags)


def _prepare_dest(source: Path, dest: Path, sudo: bool, op_name: str) -> bool:
    if not source.exists():
        record_fail(source.name, "missing source", details=f"{source} -> {dest}")
        return False

    if _probe_path(dest, sudo, follow=False, flags=("-L", "-e")):
        log(f"Target {dest} already exists; removing before {op_name}.")
        if sudo:
            if not run_cmd(["sudo", "-n", "rm", "-rf", str(dest)]):
                record_fail(dest.name, "failed to replace target", details=str(dest))
                return False
        else:
            try:
                if dest.is_dir() and not dest.is_symlink():
                    shutil.rmtree(dest)
                else:
                    dest.unlink()
            except Exception as e:  # noqa: BLE001
                record_fail(dest.name, "failed to remove existing target", details=f"{dest}: {e}")
                return False

    if sudo:
        if not _probe_path(dest.parent, True, follow=True, flags=("-d",)) and not run_cmd(["sudo", "-n", "mkdir", "-p", str(dest.parent)]):
            record_fail(dest.name, "mkdir failed", details=str(dest.parent))
            return False
    else:
        dest.parent.mkdir(parents=True, exist_ok=True)
    return True


def _dry_run_file_op(op_name: str, source: Path, dest: Path, sudo: bool) -> bool:
    if source.is_relative_to(REPO_DIR) and (REPO_DIR / "payload").is_dir() and not source.exists():
        record_fail(source.name, "missing source", details=f"{source} -> {dest}")
        return False
    log(f"[DRY-RUN] Would {op_name}{' (sudo)' if sudo else ''}: {source} -> {dest}")
    return True


def make_link(source: Path, dest: Path, sudo: bool = False) -> bool:
    if RUNTIME.dry_run:
        return _dry_run_file_op("symlink", source, dest, sudo)
    if not _prepare_dest(source, dest, sudo, "symlinking"):
        return False
    cmd = ["ln", "-sfnT", str(source), str(dest)]
    if sudo:
        cmd = ["sudo", "-n", *cmd]
    if not run_cmd(cmd):
        record_fail(dest.name, "symlink failed", details=f"{source} -> {dest}")
        return False
    return True


def copy_file(source: Path, dest: Path, sudo: bool = False) -> bool:
    if RUNTIME.dry_run:
        return _dry_run_file_op("copy", source, dest, sudo)
    if not _prepare_dest(source, dest, sudo, "copying"):
        return False
    if sudo:
        if source.is_file():
            mode = "0755" if (source.stat().st_mode & 0o111) else "0644"
            if not run_cmd(["sudo", "-n", "install", "-D", "-m", mode, "-o", "root", "-g", "root", str(source), str(dest)]):
                record_fail(dest.name, "sudo install failed", details=f"{source} -> {dest}")
                return False
            return True
        if not (
            run_cmd(["sudo", "-n", "cp", "-rT", "--no-preserve=ownership", str(source), str(dest)])
            and run_cmd(["sudo", "-n", "chown", "-R", "root:root", str(dest)])
        ):
            record_fail(dest.name, "sudo copy failed", details=f"{source} -> {dest}")
            return False
        return True
    try:
        if source.is_dir():
            shutil.copytree(source, dest, dirs_exist_ok=True)
        elif source.is_file():
            shutil.copy2(source, dest)
        return True
    except (shutil.Error, PermissionError, FileNotFoundError, OSError) as e:
        record_fail(dest.name, "dir copy failed" if source.is_dir() else "file copy failed", details=f"{source} -> {dest}: {e}")
        return False


DEST_SCOPES: tuple[tuple[Path, str], ...] = (
    (Path.home(), "~/"),
    (Path.home() / ".config", "~/.config"),
    (Path.home() / ".local" / "share", "~/.local/share"),
    (Path.home() / ".local" / "bin", "~/.local/bin"),
    (Path("/etc"), "/etc"),
    (Path("/usr/share"), "/usr/share"),
    (Path("/usr/local"), "/usr/local"),
    (Path("/usr"), "/usr"),
)
_DEST_SCOPES_BY_DEPTH = tuple(sorted(DEST_SCOPES, key=lambda pair: len(pair[0].parts), reverse=True))


def _tilde_path(path: Path) -> str:
    home = Path.home()
    return str("~" / path.relative_to(home)) if path.is_relative_to(home) else str(path)


def _group_by_dest_scope(items: list[FileOp]) -> list[tuple[str, list[FileOp]]]:
    buckets: dict[str, list[FileOp]] = {}
    for item in items:
        expanded = item.dest.expanduser()
        scope = next((lbl for root, lbl in _DEST_SCOPES_BY_DEPTH if expanded == root or expanded.is_relative_to(root)), "other")
        buckets.setdefault(scope, []).append(item)

    ordered = [(lbl, buckets.pop(lbl)) for _, lbl in DEST_SCOPES if lbl in buckets]
    ordered.extend(buckets.items())
    return ordered


def _style_path(path: str, *, failed: bool = False) -> Text:
    if failed:
        return Text(path, style="ui.error")
    if "/" not in path:
        return Text(path, style="path.leaf")
    parent, leaf = path.rsplit("/", 1)
    return Text.assemble((f"{parent}/", "path.dir"), (leaf, "path.leaf"))


def _format_file_tags(item: FileOp, is_dir: bool) -> Text:
    parts: list[tuple[str, str]] = []
    if item.sudo:
        parts.append(("(sudo)", "tag.sudo"))
    if is_dir:
        if parts:
            parts.append((" ", ""))
        parts.append(("(dir)", "tag.dir"))
    return Text.assemble(*parts)


def run_file_ops_table(items: list[FileOp], op_label: str, source_root: Path | None = None) -> bool:
    """Auto-scoped aligned source -> dest runner for symlink and copy operations."""
    if not items:
        log(f"[{op_label}] No entries configured; skipping.")
        return True

    total = len(items)
    done_count = ok_count = 0
    failed_entries: list[tuple[FileOp, bool]] = []
    t0 = time.monotonic()
    past_verb = "copied" if items[0].kind == "copy" else "linked"

    spinner = Spinner("dots", style="ui.accent")
    active_item: FileOp | None = None
    active_is_dir = False
    active_start = 0.0
    progress, task_id = _make_short_progress(op_label, total)

    console.print()
    groups = _group_by_dest_scope(items)
    if source_root is not None and any(i.source.is_relative_to(source_root) for i in items):
        console.print(Text.assemble(("  from ", "ui.dim"), (_tilde_path(source_root), "path.dir")))
        console.print()

    def render_ticker() -> RenderableType:
        if active_item is None:
            status: Text | None = None
        else:
            prog_verb = "copying" if active_item.kind == "copy" else "linking"
            status = Text.assemble(
                f"[{done_count + 1:02d}/{total:02d}]  ",
                (_fit_left_ellipsis(_tilde_path(active_item.dest), 32), "ui.pkg"),
                "  ",
                (f"{prog_verb}  {time.monotonic() - active_start:.1f}s", "ui.accent"),
            )
            if active_item.sudo:
                status.append("  (sudo)", style="tag.sudo")
            elif active_is_dir:
                status.append("  (dir)", style="tag.dir")
        return _make_live_bar_layout(spinner, status, _counts_pill(ok_count, fail_count=len(failed_entries), fail_word=""), progress)

    with Live(get_renderable=render_ticker, console=console, refresh_per_second=12, transient=True) as live:
        for g_idx, (scope, scope_items) in enumerate(groups):
            header = Text.assemble(("  ", ""), (scope, "ui.focal"), (f"  ({len(scope_items)})", "ui.dim"))
            if any(i.sudo for i in scope_items):
                header.append("  (sudo)", style="tag.sudo")
            live.console.print(header)

            for item in scope_items:
                item_is_dir = item.source.is_dir()
                active_item, active_is_dir, active_start = item, item_is_dir, time.monotonic()

                fn = make_link if item.kind == "symlink" else copy_file
                success = fn(item.source, item.dest, sudo=item.sudo)
                _wait(OP_DELAY * 0.5)

                ui_w = _ui_width()
                src_col = 30 if ui_w >= 80 else max(14, ui_w // 3)
                tags = _format_file_tags(item, item_is_dir)
                tag_reserve = len(tags.plain) + 1 if tags.plain else 0
                raw_src = str(item.source.relative_to(source_root)) if source_root is not None and item.source.is_relative_to(source_root) else _tilde_path(item.source)
                src_fit = _fit_left_ellipsis(raw_src, src_col - 1)
                dst_fit = _fit_left_ellipsis(_tilde_path(item.dest), max(14, ui_w - 4 - src_col - 3 - tag_reserve))
                arrow = "→" if item.kind == "symlink" else "⇒"

                row = _make_grid(ui_w)
                row.add_column(width=4, no_wrap=True)
                row.add_column(width=src_col, no_wrap=True)
                row.add_column(width=3, no_wrap=True)
                row.add_column(ratio=1, no_wrap=True)
                row.add_column(justify="right", no_wrap=True)

                if success:
                    ok_count += 1
                    log(f"[{op_label}] OK: {item.source} -> {item.dest}{' (sudo)' if item.sudo else ''}")
                    glyph, dst_text = Text("  ✔ ", style="ui.success"), _style_path(dst_fit)
                else:
                    failed_entries.append((item, item_is_dir))
                    glyph, dst_text = Text("  ✘ ", style="ui.error"), _style_path(dst_fit, failed=True)

                row.add_row(glyph, Text(src_fit, style="path.src"), Text(f"{arrow}  ", style="ui.arrow"), dst_text, tags)
                live.console.print(row)
                done_count += 1
                progress.advance(task_id, 1)
                _wait(OP_DELAY * 0.5)

            if g_idx < len(groups) - 1:
                live.console.print(Text(""))
                _wait(0.12)

    total_elapsed = time.monotonic() - t0
    failed_count = len(failed_entries)
    log(f"[{op_label}] Completed in {total_elapsed:.1f}s: ok={ok_count}, failed={failed_count}")
    _print_done_footer(op_label, total_elapsed, _counts_pill(ok_count, past_verb, fail_count=failed_count))

    for f_item, f_is_dir in failed_entries:
        fail_line = Text.assemble(("    ✘ Failed: ", "ui.error"), (_tilde_path(f_item.dest), "ui.pkg"))
        if f_item.sudo or f_is_dir:
            fail_line.append("  ")
            fail_line.append_text(_format_file_tags(f_item, f_is_dir))
        console.print(fail_line)

    if failed_entries:
        console.print(Text.assemble(("    Log: ", "ui.muted"), (str(LOG_PATH), "ui.accent")))
    return failed_count == 0


# -- systemd & reboot helpers ------------------------------------------
def service_exists(service: str, user: bool = False) -> bool:
    proc = subprocess.run(
        ["systemctl", "list-unit-files", *(["--user"] if user else []), service],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        check=False,
    )
    return proc.returncode == 0 and service in proc.stdout


def is_service_enabled(service: str, user: bool = False) -> bool:
    return run_cmd(["systemctl", "is-enabled", *(["--user"] if user else []), service])


def enable_systemd_service(service: str, user: bool = False) -> bool:
    if is_service_enabled(service, user):
        return True
    return run_cmd([*([] if user else ["sudo", "-n"]), "systemctl", "enable", *(["--user"] if user else []), service])


def disable_systemd_service(service: str, user: bool = False) -> bool:
    if not is_service_enabled(service, user):
        return True
    return run_cmd([*([] if user else ["sudo", "-n"]), "systemctl", "disable", *(["--user"] if user else []), service])


def reboot_prompt_helper() -> bool:
    if not shutil.which("gum"):
        choice = Confirm.ask("[bold green]Would you like to reboot now?[/bold green]", default=False, console=console)
    else:
        proc = subprocess.run(
            [
                "gum",
                "confirm",
                "Reboot now?",
                "--timeout=5s",
                "--default=false",
                "--prompt.foreground=#ff79c6",
                "--selected.foreground=#282a36",
                "--selected.background=#ff79c6",
                "--unselected.foreground=#f8f8f2",
                "--unselected.background=#44475a",
                "--padding=0 1",
            ],
            check=False,
            text=True,
        )
        choice = proc.returncode == 0
    log("User chose to reboot now." if choice else "User chose not to reboot now.")
    return choice


# =====================================================================
# 7. WORKFLOW STEPS
# =====================================================================
def step_system_update() -> bool:
    print_stage_header("Full System Update", "󰚰 ")
    pacman_lock = Path("/var/lib/pacman/db.lck")

    if not RUNTIME.dry_run:
        if is_process_running("omarchy-update"):
            print_err("Another instance of omarchy-update is already running.")
            record_fail("omarchy-update", "already running")
            sys.exit(1)

        if any(is_process_running(p) for p in ("paru", "yay", "pacman")):
            print_err("Another instance of pacman or an AUR helper is already running.")
            record_fail("pacman/aur", "package manager lock active")
            sys.exit(1)

        if pacman_lock.exists():
            record_warn("Removed stale /var/lib/pacman/db.lck lockfile.")
            if not run_cmd(["sudo", "-n", "rm", "-f", str(pacman_lock)]):
                print_err("Failed to remove stale pacman lockfile (db.lck).")
                record_fail("db.lck", "failed to remove stale lock", details=str(pacman_lock))
                sys.exit(1)

    with console.status("Updating system..."):
        if IS_OMARCHY:
            if run_cmd(["omarchy-update", "-y"]):
                print_ok("System updated successfully via omarchy-update.")
                record_note("Kernel/system packages updated — reboot once setup completes.")
                return True
            record_warn("omarchy-update returned non-zero; falling back to pacman -Syu.")

        if not run_cmd(["sudo", "-n", "pacman", "-Syu", "--noconfirm"]):
            print_err("System update failed.")
            record_fail("pacman -Syu", "system update failed")
            sys.exit(1)

        print_ok("System updated successfully.")
        record_note("Kernel/system packages updated — reboot once setup completes.")
    return True


def step_system_validation() -> bool:
    print_stage_header("System Validation", icon="")
    print_focal("Verifying base build dependencies...")
    console.print()

    t0 = time.monotonic()
    total = len(SYSTEM_DEPS)
    ok_count = done = 0
    active_dep = ""
    missing_deps: list[str] = []

    rows_table = _make_grid(_ui_width())
    rows_table.add_column(width=5, no_wrap=True)
    rows_table.add_column(width=12, no_wrap=True)
    rows_table.add_column(ratio=1, no_wrap=True)
    rows_table.add_column(width=6, justify="right", no_wrap=True)
    spinner = Spinner("dots", style="ui.accent")

    def render_view() -> RenderableType:
        status = Text.assemble(f"[{done + 1:02d}/{total:02d}]  ", ("checking ", "white"), (active_dep, "ui.pkg")) if active_dep else None
        return _render_live_table_with_status(rows_table, spinner, status)

    with Live(get_renderable=render_view, console=console, refresh_per_second=12, transient=False) as live:
        for dep in SYSTEM_DEPS:
            active_dep = dep
            _wait(0.12)
            if is_installed(dep):
                ok_count += 1
                badge, dep_style = Text.assemble(("[", "white"), ("✔", "ui.success"), ("]", "white")), "ui.pkg"
            else:
                missing_deps.append(dep)
                badge, dep_style = Text.assemble(("[", "white"), ("✘", "ui.error"), ("]", "white")), "ui.error"

            rows_table.add_row(Text("  -> ", style="ui.focal"), Text("checking :: ", style="white"), Text(dep, style=dep_style), badge)
            done += 1
            live.refresh()
        active_dep = ""
        live.refresh()

    installed_missing: list[str] = []
    if missing_deps:
        console.print()
        console.print(Text.assemble(("   Missing dependencies: ", "ui.warning"), (", ".join(missing_deps), "ui.pkg")))
        print_focal("Installing missing system packages...")
        console.print()

        for dep in missing_deps:
            t_inst = time.monotonic()
            ok = run_cmd(["sudo", "-n", "pacman", "-S", "--noconfirm", "--needed", dep])
            dur = Text(_fmt_dur(time.monotonic() - t_inst), style="ui.dim")
            if ok:
                installed_missing.append(dep)
                console.print(_event_row("✔", "ui.success", Text.assemble(("Installed  ", "ui.success"), (dep, "ui.pkg")), dur))
                _wait(OP_DELAY)
            else:
                console.print(_event_row("✘", "ui.error", Text.assemble(("Failed     ", "ui.error"), (dep, "ui.error")), dur))
                console.print(Text.assemble(("    Log: ", "ui.muted"), (str(LOG_PATH), "ui.accent")))
                record_fail(dep, "critical base dependency failed")
                sys.exit(1)

        if installed_missing:
            record_warn(f"Installed missing base dependencies: {', '.join(installed_missing)}")

    elapsed = time.monotonic() - t0
    log(f"[validation] Completed in {elapsed:.1f}s: satisfied={ok_count}, installed={len(installed_missing)}")
    counts = _counts_pill(ok_count + len(installed_missing), "satisfied")
    if installed_missing:
        counts.append(" · ", style="ui.muted")
        counts.append(f"↻ {len(installed_missing)} installed", style="ui.warning")
    _print_done_footer("validation", elapsed, counts)
    return True


def step_install_pacman_packages() -> bool:
    print_stage_header("Pacman Package Installation", icon="󰏔")
    print_focal("Installing official repository packages...")
    return install_packages_with_table(PACMAN_PACKAGES, manager_type="pacman")


def step_setup_rust() -> bool:
    print_stage_header("Setup Rust Toolchain", "󱘗")

    if not is_installed("rustup"):
        print_warn("rustup is not installed.")
        print_focal("Installing rustup via pacman...")
        if not run_cmd(["sudo", "-n", "pacman", "-S", "--noconfirm", "--needed", "rustup"]):
            print_err("Failed to install rustup.")
            record_fail("rustup", "pacman install failed")
            return False
        print_ok("rustup installed successfully.")

    if run_cmd(["rustup", "run", "stable", "rustc", "--version"]):
        print_ok("Rust stable toolchain is already available.")
        return True

    def install_rust_step() -> bool:
        with console.status("Installing Rust stable toolchain ([warning]this may take a while[/warning])..."):
            return run_cmd(["rustup", "default", "stable"], timeout_limit=1800)

    if not install_rust_step():
        print_err("Failed to install Rust stable toolchain.")
        record_fail("rust-stable", "toolchain install failed")
        return False

    if not RUNTIME.dry_run and not run_cmd(["rustup", "run", "stable", "rustc", "--version"]):
        record_warn("Initial rustup verification failed; attempting clean reinstall.")
        print_err("Rust toolchain verification failed.")
        print_focal("Reinstalling Rust stable toolchain...")
        if not run_cmd(["rustup", "toolchain", "uninstall", "stable"]):
            print_err("Failed to remove broken Rust toolchain installation.")
            record_fail("rust-stable", "broken toolchain cleanup failed")
            return False
        if not install_rust_step() or not run_cmd(["rustup", "run", "stable", "rustc", "--version"]):
            print_err("Rust toolchain reinstall failed.")
            print_sub(f"Check execution log for details: {LOG_PATH}")
            record_fail("rust-stable", "toolchain reinstall failed")
            return False

    print_ok("Rust stable toolchain installed and verified.")
    record_note("Rust stable toolchain installed — restart shell or source ~/.cargo/env if cargo isn't in PATH.")
    return True


def step_install_aur_packages() -> bool:
    print_stage_header("AUR Package Installation", icon="")

    active_helper = find_existing_aur_helper()
    if not active_helper:
        print_warn("No AUR helper found in PATH.")
        print_focal("Attempting to bootstrap yay...")
        if bootstrap_aur_helper("yay"):
            active_helper = "yay"
        else:
            print_warn("yay bootstrap failed. Falling back to paru...")
            record_warn("yay bootstrap failed; fell back to paru.")
            if bootstrap_aur_helper("paru"):
                active_helper = "paru"

    if not active_helper:
        print_err("Failed to install an AUR helper. Skipping AUR packages.")
        record_fail("aur-helper", "could not install yay or paru")
        return False

    print_ok(f"Active AUR helper: {active_helper}")
    print_focal(f"Installing AUR packages using {active_helper}...")
    return install_packages_with_table(AUR_PACKAGES, manager_type="aur", aur_helper=active_helper)


def step_install_flatpak_packages() -> bool:
    if not FLATPAK_PACKAGES:
        log("No Flatpak packages configured; skipping.")
        return True
    print_stage_header("Install Flatpak Packages", "  ")

    if not is_installed("flatpak"):
        print_warn("Flatpak is not installed.")
        record_warn("Flatpak was missing and had to be installed.")
        print_sub("Installing Flatpak via pacman...")
        if not install_flatpak():
            print_err("Flatpak installation failed.")
            record_fail("flatpak", "pacman install failed")
            return False
        print_ok("Flatpak installed successfully.")

    if not add_flatpak_repo("flathub", "https://dl.flathub.org/repo/flathub.flatpakrepo"):
        print_err("Failed to add Flathub repository.")
        record_fail("flathub", "remote-add failed", details="https://dl.flathub.org/repo/flathub.flatpakrepo")
        return False

    record_note("Flatpak apps installed — restart session if desktop launchers don't appear immediately.")
    print_focal("Installing Flatpak packages...")
    return install_packages_with_table([*FLATPAK_PACKAGES], manager_type="flatpak")


def step_install_external_tools() -> bool:
    """Generic latest-release installer for standalone GitHub binaries."""
    if not EXTERNAL_TOOLS:
        log("[tools] No external tools configured; skipping.")
        return True

    print_stage_header("Install External Tools", icon="󰇚")
    print_focal("Fetching latest release binaries...")
    console.print()

    t0 = time.monotonic()
    total = len(EXTERNAL_TOOLS)
    done_count = installed_count = cached_count = 0
    failed_items: list[tuple[str, str]] = []
    machine = platform.machine().lower()

    spinner = Spinner("dots", style="ui.accent")
    overall_bar, overall_task = _make_short_progress("tools", total)
    byte_bar = _make_byte_progress("fetch")
    active_name = ""
    active_phase = "checking"
    active_start = 0.0
    show_byte_bar = False

    def set_state(phase: str, use_bytes: bool) -> None:
        nonlocal active_phase, show_byte_bar
        active_phase = phase
        show_byte_bar = use_bytes

    def render_ticker() -> RenderableType:
        if not active_name:
            status: Text | None = None
        else:
            status = Text.assemble(
                f"[{done_count + 1:02d}/{total:02d}]  ",
                (active_name, "ui.pkg"),
                f"  {active_phase}  ",
                (f"{time.monotonic() - active_start:.1f}s", "ui.accent"),
            )
        counts = _counts_pill(installed_count, cached_count=cached_count, fail_count=len(failed_items), fail_word="")
        return _make_live_bar_layout(spinner, status, counts, byte_bar if show_byte_bar else overall_bar)

    with (
        httpx.Client(headers=HTTP_HEADERS, follow_redirects=True, timeout=60.0) as client,
        Live(get_renderable=render_ticker, console=console, refresh_per_second=12, transient=True) as live,
    ):
        for tool in EXTERNAL_TOOLS:
            active_name, active_phase, active_start, show_byte_bar = tool.name, "checking", time.monotonic(), False
            t_item = time.monotonic()

            asset_name = tool.assets.get(machine)
            if not asset_name:
                reason = f"unsupported arch: {machine}"
                failed_items.append((tool.name, reason))
                record_fail(tool.name, reason)
                live.console.print(_event_row("✘", "ui.error", Text.assemble(("Failed     ", "ui.error"), (tool.name, "ui.error"), (f"  ({reason})", "ui.dim"))))
                done_count += 1
                overall_bar.advance(overall_task, 1)
                continue

            base_url = f"https://github.com/{tool.repo}/releases/latest/download"
            asset_url = f"{base_url}/{asset_name}"
            sums_url = f"{base_url}/{tool.checksum_asset}" if tool.checksum_asset else None

            if RUNTIME.dry_run:
                installed_count += 1
                log(f"[{tool.name}] [DRY-RUN] Would verify {sums_url or 'release'} and install {asset_url} -> {tool.dest}")
                live.console.print(
                    _event_row(
                        "✔",
                        "ui.success",
                        Text.assemble(("Installed  ", "ui.success"), (tool.name, "ui.pkg"), ("  (latest, dry-run)", "ui.dim")),
                        Text(_fmt_dur(time.monotonic() - t_item), style="ui.dim"),
                    )
                )
                done_count += 1
                overall_bar.advance(overall_task, 1)
                continue

            tmp_bin: Path | None = None
            err_reason: str | None = None
            err_details = ""
            binary_updated = False
            up_to_date = False

            try:
                expected_hash: str | None = None
                if sums_url:
                    set_state("checking SHA256SUMS", False)
                    log(f"[{tool.name}] Fetching checksums from {sums_url}")
                    sums_resp = client.get(sums_url)
                    sums_resp.raise_for_status()
                    expected_hash = _parse_sha256sums(sums_resp.text, asset_name)
                    if not expected_hash:
                        raise ValueError(f"{tool.checksum_asset} missing entry for {asset_name}")

                if expected_hash and tool.dest.is_file() and os.access(tool.dest, os.X_OK):
                    if _sha256_file(tool.dest) == expected_hash:
                        up_to_date = True

                if not up_to_date:
                    log(f"[{tool.name}] Downloading {asset_url} -> {tool.dest}")
                    tmp_bin, dl_size, _ = _stream_to_tempfile(client, asset_url, byte_progress=byte_bar, on_state=set_state)
                    if expected_hash:
                        actual_hash = _sha256_file(tmp_bin)
                        if actual_hash != expected_hash:
                            raise ValueError(f"sha256 mismatch: expected {expected_hash}, got {actual_hash}")
                    tool.dest.parent.mkdir(parents=True, exist_ok=True)
                    os.chmod(tmp_bin, 0o755)
                    shutil.move(str(tmp_bin), str(tool.dest))
                    tmp_bin = None
                    binary_updated = True
                    log(f"[{tool.name}] Installed ({dl_size / 1e6:.1f} MB) -> {tool.dest}")

                if tool.verify_args:
                    proc = subprocess.run([str(tool.dest), *tool.verify_args], capture_output=True, text=True, timeout=5, check=False)
                    if proc.returncode != 0:
                        raise ValueError(f"verification failed (exit {proc.returncode})")
                    log(f"[{tool.name}] Verified: {proc.stdout.strip()}")
            except httpx.HTTPStatusError as exc:
                err_reason, err_details = f"HTTP {exc.response.status_code}", str(exc)
            except httpx.RequestError as exc:
                err_reason, err_details = "network error", f"{type(exc).__name__}: {exc}"
            except (OSError, ValueError, subprocess.SubprocessError) as exc:
                err_reason, err_details = "install error", str(exc)
            finally:
                if tmp_bin is not None:
                    tmp_bin.unlink(missing_ok=True)

            elapsed_item = time.monotonic() - t_item
            if err_reason is not None:
                failed_items.append((tool.name, err_reason))
                record_fail(tool.name, err_reason, details=err_details)
                live.console.print(
                    _event_row(
                        "✘",
                        "ui.error",
                        Text.assemble(("Failed     ", "ui.error"), (tool.name, "ui.error"), (f"  ({err_reason})", "ui.dim")),
                        Text(_fmt_dur(elapsed_item), style="ui.dim"),
                    )
                )
            else:
                if up_to_date:
                    cached_count += 1
                    live.console.print(Text.assemble(("  — ", "ui.muted"), (tool.name, "ui.pkg"), ("  up to date (latest)", "ui.dim")))
                else:
                    installed_count += 1
                    live.console.print(
                        _event_row(
                            "✔",
                            "ui.success",
                            Text.assemble(("Installed  ", "ui.success"), (tool.name, "ui.pkg"), ("  (latest)", "ui.dim")),
                            Text(_fmt_dur(elapsed_item), style="ui.dim"),
                        )
                    )

                if tool.post_install_hook == "rig_completions":
                    comp_written, comp_errs = _install_rig_completions(tool.dest, force=binary_updated)
                    if comp_errs:
                        record_warn(f"rig completions warning: {', '.join(comp_errs)}")
                    elif comp_written > 0:
                        live.console.print(
                            _event_row(
                                "✔",
                                "ui.success",
                                Text.assemble(("Configured ", "ui.success"), ("rig completions", "ui.pkg"), (f"  ({comp_written} updated)", "ui.dim")),
                            )
                        )

                if str(tool.dest.parent) not in os.environ.get("PATH", "").split(":"):
                    record_note(f"{tool.dest.parent} is not in current PATH — reload your shell to use `{tool.name}`.")

            done_count += 1
            overall_bar.advance(overall_task, 1)

    total_elapsed = time.monotonic() - t0
    _print_done_footer(
        "tools",
        total_elapsed,
        _counts_pill(installed_count, "installed", cached_count=cached_count, cached_word="cached", fail_count=len(failed_items)),
    )
    for name, reason in failed_items:
        console.print(Text.assemble(("    ✘ ", "ui.error"), (name, "ui.pkg"), (f": {reason}", "ui.dim")))
    return not failed_items


def step_symlink() -> bool:
    print_stage_header("Symlink Files and Folders", icon="")
    print_focal("Linking configuration files and dotfiles...")

    user_links = {
        "payload/shell/zsh/zshrc": "~/.zshrc",
        "payload/shell/zsh/zsh_plugins.txt": "~/.zsh_plugins.txt",
        "payload/shell/zsh/completions": "~/.zsh/completions",
        "payload/shell/bash/bashrc": "~/.bashrc",
        "payload/shell/fish": "~/.config/fish",
        "payload/shell/starship.toml": "~/.config/starship.toml",
        "payload/terminals/ghostty/config.ghostty": "~/.config/ghostty/config.ghostty",
        "payload/terminals/kitty/kitty.conf": "~/.config/kitty/kitty.conf",
        "payload/editors/nvim": "~/.config/nvim",
        "payload/editors/zed/keymap.json": "~/.config/zed/keymap.json",
        "payload/editors/zed/settings.json": "~/.config/zed/settings.json",
        "payload/desktop/hypr": "~/.config/hypr",
        "payload/desktop/uwsm/env": "~/.config/uwsm/env",
        "payload/desktop/fastfetch": "~/.config/fastfetch",
        "payload/scripts": "~/.config/custom-scripts",
        "payload/system/paru/paru.conf": "~/.config/paru/paru.conf",
        "payload/pictures/avatars": "~/Pictures/avatars",
        "payload/pictures/icons": "~/Pictures/icons",
        "payload/pictures/wallpapers": "~/Pictures/wallpapers",
    }
    if (REPO_DIR / "payload" / "desktop" / "noctalia").is_dir():
        user_links["payload/desktop/noctalia"] = "~/.config/noctalia"

    sudo_links = {
        "/usr/lib/systemd/system/kmsconvt@.service": "/etc/systemd/system/autovt@.service",
    }

    links = [
        *(FileOp(_resolve_src(REPO_DIR, s), Path(d).expanduser(), user=True) for s, d in user_links.items()),
        *(FileOp(_resolve_src(REPO_DIR, s), Path(d).expanduser(), user=False) for s, d in sudo_links.items()),
    ]

    media_dir = Path(f"/run/media/{getpass.getuser()}")
    if media_dir.is_dir():
        links.append(FileOp(media_dir, Path("~/Drives").expanduser(), user=True))
    else:
        log(f"[symlink] Skipping ~/Drives; directory does not exist: {media_dir}")

    trash_files = Path("~/.local/share/Trash/files").expanduser()
    if not RUNTIME.dry_run:
        trash_files.mkdir(parents=True, exist_ok=True)
    links.append(FileOp(trash_files, Path("~/Trash").expanduser(), user=True))

    return run_file_ops_table(links, "symlink", source_root=REPO_DIR / "payload")


def step_copy_files() -> bool:
    print_stage_header("Copy Files and Folders", icon="󰆏")
    print_focal("Copying standalone and system configuration files...")

    user_copies = {
        "payload/apps/brave/brave-origin-flags.conf": "~/.config/brave-origin-flags.conf",
    }
    sudo_copies = {
        "payload/terminals/kmscon/kmscon.conf": "/etc/kmscon/kmscon.conf",
        "payload/system/keyd/default.conf": "/etc/keyd/default.conf",
        "payload/system/libinput/local-overrides.quirks": "/etc/libinput/local-overrides.quirks",
    }
    copies = [
        *(FileOp(_resolve_src(REPO_DIR, s), Path(d).expanduser(), user=True, kind="copy") for s, d in user_copies.items()),
        *(FileOp(_resolve_src(REPO_DIR, s), Path(d).expanduser(), user=False, kind="copy") for s, d in sudo_copies.items()),
    ]
    return run_file_ops_table(copies, "copy", source_root=REPO_DIR / "payload")


def _patch_noctalia_idle(cfg_path: Path) -> _TaskResult:
    """Enables Noctalia [idle.behavior.{screen-off,lock}] without altering lock-and-suspend."""
    if not cfg_path.is_file():
        return _TaskResult("warn", verb="Skipped", note=f"{cfg_path} not found")
    text = cfg_path.read_text(encoding="utf-8")
    updated = text

    for section, timeout in (("screen-off", "300.0"), ("lock", "600.0")):
        hdr = f"[idle.behavior.{section}]"
        pattern = re.compile(rf"(\[idle\.behavior\.{re.escape(section)}\]\n)(.*?)(?=\n\[|\Z)", re.DOTALL)
        match = pattern.search(updated)
        if match:
            block = match.group(2)
            if re.search(r"^\s*enabled\s*=", block, re.MULTILINE):
                block = re.sub(r"^\s*enabled\s*=.*$", "enabled = true", block, count=1, flags=re.MULTILINE)
            else:
                block = f"enabled = true\n{block}"
            if re.search(r"^\s*timeout\s*=", block, re.MULTILINE):
                block = re.sub(r"^\s*timeout\s*=.*$", f"timeout = {timeout}", block, count=1, flags=re.MULTILINE)
            else:
                block = f"{block.rstrip()}\ntimeout = {timeout}\n"
            updated = updated[: match.start(2)] + block + updated[match.end(2) :]
        else:
            updated = f"{updated.rstrip()}\n\n{hdr}\nenabled = true\ntimeout = {timeout}\n"

    if updated == text:
        return _TaskResult("ready")
    if RUNTIME.dry_run:
        log(f"[DRY-RUN] Would patch Noctalia idle rules in {cfg_path}")
        return _TaskResult("configured")
    cfg_path.write_text(updated, encoding="utf-8")
    return _TaskResult("configured")


def step_system_tuning() -> bool:
    print_stage_header("System & Power Tuning", icon="󰌪")
    print_focal(f"Applying audited tuning rules for {DISTRO} from payload/system/tuning/...")
    console.print()

    tasks: list[tuple[str, Callable[[], _TaskResult]]] = []
    reload_flags = {
        "sysctl": False,
        "tmpfiles": False,
        "udev": False,
        "systemd": False,
        "nm": False,
        "resolved": False,
        "journald": False,
        "bluetooth": False,
    }

    def _sync_payload(rel_src: str, dest: Path, *, mode: str = "0644", reload_key: str | None = None) -> Callable[[], _TaskResult]:
        def _run() -> _TaskResult:
            src = TUNING_PAYLOAD_DIR / rel_src
            if not src.is_file():
                record_fail(str(dest), "missing tuning payload", details=str(src))
                return _TaskResult("fail", verb="Failed", note=f"missing payload: {rel_src}")
            res = _sync_root_file(dest, src.read_text(encoding="utf-8"), mode=mode)
            if res.status == "configured" and reload_key is not None:
                reload_flags[reload_key] = True
            return res

        return _run

    def _sync_text(dest: Path, content: str, *, mode: str = "0644", reload_key: str | None = None) -> Callable[[], _TaskResult]:
        def _run() -> _TaskResult:
            res = _sync_root_file(dest, content, mode=mode)
            if res.status == "configured" and reload_key is not None:
                reload_flags[reload_key] = True
            return res

        return _run

    def _remove_file(path: Path, *, match_substring: str | None = None, reload_key: str | None = None) -> Callable[[], _TaskResult]:
        def _run() -> _TaskResult:
            if not path.exists():
                return _TaskResult("ready")
            if match_substring is not None and match_substring not in _read_text_safe(path):
                return _TaskResult("ready")
            if run_cmd(["sudo", "-n", "rm", "-f", str(path)]):
                if reload_key is not None:
                    reload_flags[reload_key] = True
                return _TaskResult("configured", verb="Cleaned")
            record_fail(str(path), "failed to remove obsolete config")
            return _TaskResult("fail", verb="Failed", note=f"could not remove {path}")

        return _run

    # 1. Remove conflicting auto-cpufreq completely if installed or active
    def task_remove_auto_cpufreq() -> _TaskResult:
        has_pkg = is_installed("auto-cpufreq")
        has_unit = service_exists("auto-cpufreq.service")
        unit_active = has_unit and (is_service_enabled("auto-cpufreq.service") or run_cmd(["systemctl", "is-active", "auto-cpufreq.service"]))
        if not has_pkg and not unit_active:
            return _TaskResult("ready")
        ok = True
        if unit_active:
            ok = run_cmd(["sudo", "-n", "systemctl", "disable", "--now", "auto-cpufreq.service"]) and ok
        if has_pkg:
            ok = run_cmd(["sudo", "-n", "pacman", "-Rns", "--noconfirm", "auto-cpufreq"]) and ok
        if ok:
            reload_flags["systemd"] = True
            record_warn("Removed conflicting auto-cpufreq in favor of power-profiles-daemon.")
            return _TaskResult("configured", verb="Removed")
        record_fail("auto-cpufreq", "failed to remove conflicting power daemon")
        return _TaskResult("fail", verb="Failed", note="failed to remove auto-cpufreq")

    tasks.append(("remove conflicting auto-cpufreq", task_remove_auto_cpufreq))

    # 2. Pacman ParallelDownloads = 5
    def task_pacman_parallel() -> _TaskResult:
        pac_conf = Path("/etc/pacman.conf")
        text = _read_text_safe(pac_conf)
        if re.search(r"^\s*ParallelDownloads\s*=", text, re.MULTILINE):
            return _TaskResult("ready")
        if not re.search(r"^#\s*ParallelDownloads\s*=", text, re.MULTILINE):
            return _TaskResult("warn", verb="Skipped", note="ParallelDownloads entry not found in /etc/pacman.conf")
        if run_cmd(["sudo", "-n", "sed", "-i", r"s/^#\s*ParallelDownloads\s*=.*/ParallelDownloads = 5/", str(pac_conf)]):
            return _TaskResult("configured")
        record_fail("/etc/pacman.conf", "sed ParallelDownloads failed")
        return _TaskResult("fail", verb="Failed", note="failed updating /etc/pacman.conf")

    tasks.append(("pacman ParallelDownloads=5", task_pacman_parallel))

    # 3. Legacy & broken config cleanups
    tasks.append(("remove 99-power-profile.rules", _remove_file(Path("/etc/udev/rules.d/99-power-profile.rules"), reload_key="udev")))
    tasks.append(("remove broken 20-omarchy-dns.conf", _remove_file(Path("/etc/NetworkManager/conf.d/20-omarchy-dns.conf"), match_substring="servers=q", reload_key="nm")))
    tasks.append(("remove omarchy-usb-autosuspend.conf", _remove_file(Path("/etc/modprobe.d/omarchy-usb-autosuspend.conf"))))

    def task_bluez_fast_connectable() -> _TaskResult:
        bt_conf = Path("/etc/bluetooth/main.conf")
        if not re.search(r"^\s*FastConnectable\s*=\s*true\b", _read_text_safe(bt_conf), re.MULTILINE | re.IGNORECASE):
            return _TaskResult("ready")
        if run_cmd(["sudo", "-n", "sed", "-i", r"s/^\s*FastConnectable\s*=\s*true\b/FastConnectable = false/I", str(bt_conf)]):
            reload_flags["bluetooth"] = True
            return _TaskResult("configured")
        record_fail(str(bt_conf), "failed to set FastConnectable = false")
        return _TaskResult("fail", verb="Failed", note="failed updating /etc/bluetooth/main.conf")

    tasks.append(("BlueZ FastConnectable=false", task_bluez_fast_connectable))

    if HW["is_rpl_m186"]:

        def task_disable_lpmd() -> _TaskResult:
            if not service_exists("intel_lpmd.service") or not is_service_enabled("intel_lpmd.service"):
                return _TaskResult("ready")
            if run_cmd(["sudo", "-n", "systemctl", "disable", "--now", "intel_lpmd.service"]):
                return _TaskResult("configured", verb="Disabled")
            record_warn("Failed to disable inert intel_lpmd.service.")
            return _TaskResult("warn", verb="Warning", note="could not disable intel_lpmd.service")

        tasks.append(("disable inert intel_lpmd.service", task_disable_lpmd))

    def task_cleanup_broken_units() -> _TaskResult:
        changed = False
        if service_exists("mongod.service") and is_service_enabled("mongod.service") and not shutil.which("mongod"):
            if run_cmd(["sudo", "-n", "systemctl", "disable", "--now", "mongod.service"]):
                changed = True
        if shutil.which("noctalia") and service_exists("owed.service", user=True) and is_service_enabled("owed.service", user=True):
            if run_cmd(["systemctl", "--user", "disable", "--now", "owed.service"]):
                changed = True
        return _TaskResult("configured", verb="Cleaned") if changed else _TaskResult("ready")

    tasks.append(("disable broken mongod / orphan owed", task_cleanup_broken_units))

    # 4. PWR-12 Shell-Independent AC/Battery Policy
    if HW["has_battery"]:
        wifi_val = "3" if RUNTIME.wifi_battery_powersave else "2"
        policy_conf = f'AC_PROFILE="{RUNTIME.ac_profile}"\nBATTERY_PROFILE="{RUNTIME.battery_profile}"\nLOW_BATTERY_PCT="20"\nWIFI_BATTERY_POWERSAVE="{wifi_val}"\n'
        tasks.append(("/etc/power-policy.conf", _sync_text(Path("/etc/power-policy.conf"), policy_conf)))
        tasks.append(("/usr/local/bin/power-policy-apply", _sync_payload("power/power-policy-apply", Path("/usr/local/bin/power-policy-apply"), mode="0755")))
        tasks.append(("/etc/udev/rules.d/85-power-policy.rules", _sync_payload("power/85-power-policy.rules", Path("/etc/udev/rules.d/85-power-policy.rules"), reload_key="udev")))
        tasks.append(
            (
                "/etc/systemd/system/power-policy-boot.service",
                _sync_payload("power/power-policy-boot.service", Path("/etc/systemd/system/power-policy-boot.service"), reload_key="systemd"),
            )
        )
        if service_exists("NetworkManager.service"):
            tasks.append(
                (
                    "/etc/NetworkManager/dispatcher.d/10-wifi-powersave",
                    _sync_payload("power/10-wifi-powersave", Path("/etc/NetworkManager/dispatcher.d/10-wifi-powersave"), mode="0755", reload_key="nm"),
                )
            )
            tasks.append(("remove static omarchy-wifi-powersave.conf", _remove_file(Path("/etc/NetworkManager/conf.d/omarchy-wifi-powersave.conf"), reload_key="nm")))

    # 5. Portable Network, Dev, Sleep & GPU Drop-Ins (All Distros)
    tasks.append(("/etc/sysctl.d/90-network-tuning.conf", _sync_payload("sysctl/90-network-tuning.conf", Path("/etc/sysctl.d/90-network-tuning.conf"), reload_key="sysctl")))
    if service_exists("systemd-resolved.service"):
        tasks.append(
            (
                "/etc/systemd/resolved.conf.d/10-disable-multicast.conf",
                _sync_payload("systemd/10-disable-multicast.conf", Path("/etc/systemd/resolved.conf.d/10-disable-multicast.conf"), reload_key="resolved"),
            )
        )
    tasks.append(("/etc/sysctl.d/90-file-watchers.conf", _sync_payload("sysctl/90-file-watchers.conf", Path("/etc/sysctl.d/90-file-watchers.conf"), reload_key="sysctl")))

    def task_makepkg_parallel() -> _TaskResult:
        target = Path("/etc/makepkg.conf.d/parallel.conf")
        if not target.is_file():
            existing = [Path("/etc/makepkg.conf"), *Path("/etc/makepkg.conf.d").glob("*.conf")]
            if any(re.search(r"^\s*MAKEFLAGS=", _read_text_safe(p), re.MULTILINE) for p in existing):
                return _TaskResult("ready")
        return _sync_payload("makepkg/parallel.conf", target)()

    tasks.append(("/etc/makepkg.conf.d/parallel.conf", task_makepkg_parallel))

    if service_exists("plocate-updatedb.service"):
        tasks.append(
            (
                "/etc/systemd/system/plocate-updatedb.service.d/ac-only.conf",
                _sync_payload("systemd/plocate-ac-only.conf", Path("/etc/systemd/system/plocate-updatedb.service.d/ac-only.conf"), reload_key="systemd"),
            )
        )
    if not IS_OMARCHY and shutil.which("fusermount3"):
        tasks.append(("/etc/systemd/system-sleep/unmount-fuse", _sync_payload("sleep/unmount-fuse", Path("/etc/systemd/system-sleep/unmount-fuse"), mode="0755")))
    if HW["has_intel_gpu"]:
        tasks.append(("/etc/mpv/mpv.conf", _sync_payload("desktop/mpv.conf", Path("/etc/mpv/mpv.conf"))))
    if shutil.which("Hyprland") or not IS_OMARCHY:
        tasks.append(("/etc/uwsm/env.d/10-omarchy-wayland", _sync_payload("desktop/10-omarchy-wayland", Path("/etc/uwsm/env.d/10-omarchy-wayland"))))

    # 6. Plain Arch Parity ONLY (strictly skipped on CachyOS)
    if DISTRO == "arch":
        if not Path("/usr/lib/systemd/zram-generator.conf").exists():
            tasks.append(
                (
                    "/etc/systemd/zram-generator.conf.d/90-omarchy.conf",
                    _sync_payload("systemd/90-zram-omarchy.conf", Path("/etc/systemd/zram-generator.conf.d/90-omarchy.conf"), reload_key="systemd"),
                )
            )
        if not Path("/usr/lib/udev/rules.d/30-zram.rules").exists():
            tasks.append(("/etc/tmpfiles.d/omarchy-zswap.conf", _sync_payload("tmpfiles/omarchy-zswap.conf", Path("/etc/tmpfiles.d/omarchy-zswap.conf"), reload_key="tmpfiles")))
        if not Path("/usr/lib/sysctl.d/70-cachyos-settings.conf").exists():
            tasks.append(("/etc/sysctl.d/99-omarchy-vm.conf", _sync_payload("sysctl/99-omarchy-vm.conf", Path("/etc/sysctl.d/99-omarchy-vm.conf"), reload_key="sysctl")))
        if Path("/proc/pressure/memory").exists() and not Path("/usr/lib/systemd/user-generators/cachyos-oomd-generator").exists():
            tasks.append(("/etc/systemd/oomd.conf.d/10-omarchy.conf", _sync_payload("systemd/10-omarchy-oomd.conf", Path("/etc/systemd/oomd.conf.d/10-omarchy.conf"))))
            tasks.append(
                (
                    "/etc/systemd/user/app.slice.d/10-oomd.conf",
                    _sync_payload("systemd/10-oomd-app-slice.conf", Path("/etc/systemd/user/app.slice.d/10-oomd.conf"), reload_key="systemd"),
                )
            )
        if not Path("/usr/lib/udev/rules.d/60-ioschedulers.rules").exists():
            tasks.append(
                ("/etc/udev/rules.d/60-io-scheduler.rules", _sync_payload("udev/60-io-scheduler.rules", Path("/etc/udev/rules.d/60-io-scheduler.rules"), reload_key="udev"))
            )
        if not Path("/usr/lib/systemd/system.conf.d/00-timeout.conf").exists():
            tasks.append(
                (
                    "/etc/systemd/system.conf.d/10-faster-shutdown.conf",
                    _sync_payload("systemd/10-faster-shutdown.conf", Path("/etc/systemd/system.conf.d/10-faster-shutdown.conf"), reload_key="systemd"),
                )
            )
        if not Path("/usr/lib/systemd/system.conf.d/10-limits.conf").exists():
            tasks.append(
                ("/etc/systemd/system.conf.d/20-nofile.conf", _sync_payload("systemd/20-nofile.conf", Path("/etc/systemd/system.conf.d/20-nofile.conf"), reload_key="systemd"))
            )

    # 7. Explicit Opt-In Flags
    if RUNTIME.battery_charge_limit == 80 and HW["has_asus_threshold"]:
        tasks.append(
            (
                "/etc/tmpfiles.d/asus-battery-charge-limit.conf",
                _sync_payload("tmpfiles/asus-battery-charge-limit.conf", Path("/etc/tmpfiles.d/asus-battery-charge-limit.conf"), reload_key="tmpfiles"),
            )
        )

    if RUNTIME.with_idle_lock:
        noctalia_cfg = Path.home() / ".config" / "noctalia" / "config.toml"
        if shutil.which("noctalia") or noctalia_cfg.is_file():
            tasks.append(("Noctalia [idle] screen-off/lock", lambda: _patch_noctalia_idle(noctalia_cfg)))
        else:
            tasks.append(("/etc/xdg/hypr/hypridle.conf", _sync_payload("desktop/hypridle.conf", Path("/etc/xdg/hypr/hypridle.conf"))))

    if RUNTIME.with_storage_retention:
        if not IS_CACHYOS and not Path("/usr/lib/systemd/journald.conf.d/00-journal-size.conf").exists():
            tasks.append(
                (
                    "/etc/systemd/journald.conf.d/10-size-limit.conf",
                    _sync_payload("systemd/10-journal-size.conf", Path("/etc/systemd/journald.conf.d/10-size-limit.conf"), reload_key="journald"),
                )
            )
        if not IS_CACHYOS and not Path("/usr/lib/tmpfiles.d/coredump.conf").exists():
            tasks.append(
                ("/etc/systemd/coredump.conf.d/10-size-limit.conf", _sync_payload("systemd/10-coredump-size.conf", Path("/etc/systemd/coredump.conf.d/10-size-limit.conf")))
            )
        if service_exists("paccache.timer"):

            def task_paccache_timer() -> _TaskResult:
                if is_service_enabled("paccache.timer"):
                    return _TaskResult("ready")
                if run_cmd(["sudo", "-n", "systemctl", "enable", "--now", "paccache.timer"]):
                    return _TaskResult("configured", verb="Enabled")
                record_fail("paccache.timer", "systemctl enable --now failed")
                return _TaskResult("fail", verb="Failed", note="could not enable paccache.timer")

            tasks.append(("paccache.timer", task_paccache_timer))

    if RUNTIME.with_ufw:

        def task_ufw() -> _TaskResult:
            if not shutil.which("ufw"):
                return _TaskResult("warn", verb="Skipped", note="ufw binary not installed")
            ok = (
                run_cmd(["sudo", "-n", "ufw", "default", "deny", "incoming"])
                and run_cmd(["sudo", "-n", "ufw", "default", "allow", "outgoing"])
                and run_cmd(["sudo", "-n", "ufw", "--force", "enable"])
                and run_cmd(["sudo", "-n", "systemctl", "enable", "--now", "ufw.service"])
            )
            if ok:
                return _TaskResult("configured", verb="Enabled")
            record_fail("ufw", "failed enabling UFW firewall")
            return _TaskResult("fail", verb="Failed", note="ufw configuration failed")

        tasks.append(("UFW default-deny firewall", task_ufw))

    if RUNTIME.experimental_scx:

        def task_scx() -> _TaskResult:
            if not Path("/sys/kernel/sched_ext/state").exists():
                return _TaskResult("warn", verb="Skipped", note="kernel lacks sched_ext support")
            if is_installed("ananicy-cpp") and is_installed("gamemode"):
                record_warn("Refused --experimental-scx because ananicy-cpp + gamemode conflict is present.")
                return _TaskResult("warn", verb="Skipped", note="ananicy-cpp + gamemode conflict detected")
            return _sync_payload("scx/default-scx", Path("/etc/default/scx"))()

        tasks.append(("/etc/default/scx (scx_lavd)", task_scx))

    # 8. Consolidated reload & activation pass
    def task_apply_reloads() -> _TaskResult:
        changed = False
        if reload_flags["sysctl"]:
            run_cmd(["sudo", "-n", "sysctl", "--system"])
            changed = True
        if reload_flags["tmpfiles"]:
            run_cmd(["sudo", "-n", "systemd-tmpfiles", "--create"])
            changed = True
        if reload_flags["udev"]:
            run_cmd(["sudo", "-n", "udevadm", "control", "--reload-rules"])
            changed = True
        if reload_flags["systemd"]:
            run_cmd(["sudo", "-n", "systemctl", "daemon-reload"])
            changed = True
        if reload_flags["nm"] and run_cmd(["systemctl", "is-active", "NetworkManager.service"]):
            run_cmd(["sudo", "-n", "nmcli", "general", "reload"])
            changed = True
        if reload_flags["resolved"] and run_cmd(["systemctl", "is-active", "systemd-resolved.service"]):
            run_cmd(["sudo", "-n", "systemctl", "reload-or-restart", "systemd-resolved.service"])
            changed = True
        if reload_flags["journald"] and run_cmd(["systemctl", "is-active", "systemd-journald.service"]):
            run_cmd(["sudo", "-n", "systemctl", "restart", "systemd-journald.service"])
            changed = True
        if reload_flags["bluetooth"] and run_cmd(["systemctl", "is-active", "bluetooth.service"]):
            run_cmd(["sudo", "-n", "systemctl", "reload-or-restart", "bluetooth.service"])
            changed = True

        units_to_enable: list[str] = []
        if HW["has_battery"]:
            units_to_enable.extend(["power-profiles-daemon.service", "power-policy-boot.service"])
        if HW["is_intel_cpu"]:
            units_to_enable.append("thermald.service")
        if DISTRO == "arch" and Path("/proc/pressure/memory").exists():
            units_to_enable.append("systemd-oomd.service")
        if RUNTIME.experimental_scx and Path("/etc/default/scx").exists() and service_exists("scx.service"):
            units_to_enable.append("scx.service")

        for unit in units_to_enable:
            if service_exists(unit) and not is_service_enabled(unit):
                if run_cmd(["sudo", "-n", "systemctl", "enable", "--now", unit]):
                    changed = True
                else:
                    record_warn(f"Failed to enable/start {unit}.")

        if HW["has_battery"] and (Path("/usr/local/bin/power-policy-apply").is_file() or RUNTIME.dry_run):
            run_cmd(["sudo", "-n", "/usr/local/bin/power-policy-apply", "boot"])
            changed = True

        return _TaskResult("configured", verb="Applied") if changed else _TaskResult("ready")

    tasks.append(("reload sysctl/udev/systemd & sync PWR-12", task_apply_reloads))
    return _run_task_stream("tuning", "system tuning", tasks)


def step_systemd_services() -> bool:
    print_stage_header("Systemd Services", icon="")

    user_services = [] if IS_OMARCHY else ["hyprpolkitagent.service"]
    sys_services = ["keyd.service", "udisks2.service", "kmsconvt@tty3.service"]

    if is_service_enabled("getty@tty3.service") and not disable_systemd_service("getty@tty3.service"):
        record_warn("Failed to disable getty@tty3.service before enabling kmscon.")

    all_services = [(s, True) for s in user_services] + [(s, False) for s in sys_services]

    print_focal("Enabling systemd services...")
    console.print()

    t0 = time.monotonic()
    total = len(all_services)
    enabled_count = active_count = done = 0
    failed_services: list[str] = []
    newly_enabled: list[str] = []

    svc_col = min(30, max(25, max((len(s) for s, _ in all_services), default=25) + 2))
    rows_table = _make_grid(_ui_width())
    rows_table.add_column(width=5, no_wrap=True)
    rows_table.add_column(width=svc_col, no_wrap=True)
    rows_table.add_column(width=4, no_wrap=True)
    rows_table.add_column(ratio=1, no_wrap=True)
    rows_table.add_column(width=8, justify="right", no_wrap=True)

    spinner = Spinner("dots", style="ui.accent")
    active_service = ""
    active_user = False

    def render_view() -> RenderableType:
        if not active_service:
            return _render_live_table_with_status(rows_table, spinner, None)
        status = Text.assemble(
            f"[{done + 1:02d}/{total:02d}]  ",
            (active_service, "ui.pkg"),
            ("  enabling  ", "ui.accent"),
            ("(user)" if active_user else "(sudo)", "tag.user" if active_user else "tag.sudo"),
        )
        return _render_live_table_with_status(rows_table, spinner, status)

    with Live(get_renderable=render_view, console=console, refresh_per_second=12, transient=False) as live:
        for service, is_user in all_services:
            active_service, active_user = service, is_user
            _wait(OP_DELAY)

            tag = Text("(user)" if is_user else "(sudo)", style="tag.user" if is_user else "tag.sudo")
            if is_service_enabled(service, is_user):
                active_count += 1
                svc_text, status_text = Text(service, style="ui.pkg"), Text("— Already enabled", style="ui.muted")
            elif enable_systemd_service(service, is_user):
                enabled_count += 1
                newly_enabled.append(service)
                svc_text, status_text = Text(service, style="ui.pkg"), Text("✔ Enabled", style="ui.success")
            else:
                failed_services.append(service)
                record_fail(service, "systemctl enable failed", details="user" if is_user else "system")
                svc_text, status_text = Text(service, style="ui.error"), Text("✘ Failed", style="ui.error")

            rows_table.add_row(Text("  -> ", style="ui.focal"), svc_text, Text("::  ", style="white"), status_text, tag)
            done += 1
            live.refresh()
        active_service = ""
        live.refresh()

    if newly_enabled:
        record_note(f"Enabled systemd services ({', '.join(newly_enabled)}) — reboot to start them.")

    elapsed = time.monotonic() - t0
    log(f"[systemd] Completed in {elapsed:.1f}s: enabled={enabled_count}, active={active_count}, failed={len(failed_services)}")
    _print_done_footer(
        "systemd",
        elapsed,
        _counts_pill(enabled_count, "enabled", cached_count=active_count, cached_word="active", fail_count=len(failed_services)),
    )
    return not failed_services


def step_setup_shell() -> bool:
    print_stage_header("Setup Shell", icon="")

    user = getpass.getuser()
    shells = ["zsh", "fish", "bash"]
    missing_deps: list[str] = []

    table = Table(show_header=False, box=None)
    table.add_column("SHELL", ratio=1)
    table.add_column("STATUS", justify="right", width=12)

    print_focal("Verifying required shells...")
    with Live(table, refresh_per_second=12, console=console):
        for shell in shells:
            _wait(0.12)
            if is_installed(shell):
                table.add_row(f"  [bold blue]->[/bold blue] checking :: {shell}", "[[success]✔[/success]]")
            else:
                missing_deps.append(shell)
                table.add_row(f"  [bold blue]->[/bold blue] checking :: {shell}", "[[error]✘[/error]]")

    if not missing_deps:
        print()
        print_ok("All required shells are installed.")
    else:
        print_warn(f"Missing shells: {', '.join(missing_deps)}")
        record_warn(f"Installed missing shells: {', '.join(missing_deps)}")
        print_focal("Installing missing shells...")
        for shell in missing_deps:
            if run_cmd(["sudo", "-n", "pacman", "-S", "--noconfirm", "--needed", shell]):
                print_ok(f"{shell} installed.")
            else:
                print_err(f"Failed to install {shell}.")
                print_sub(f"Check execution log for details: {LOG_PATH}")
                record_fail(shell, "shell install failed")

    default_shell = shutil.which("zsh") or ("/usr/bin/zsh" if RUNTIME.dry_run else None)
    if not default_shell:
        print_err("zsh binary not found in PATH; cannot change default shell.")
        record_fail("chsh", "zsh binary not found")
        return False

    if not run_cmd(["sudo", "-n", "chsh", "-s", default_shell, user]):
        print_err(f"Failed to change default shell to {default_shell}.")
        record_fail("chsh", f"failed to set {default_shell}", details=f"user={user}")
        return False

    print_ok(f"Default shell set to {default_shell}.")
    record_note(f"Default shell changed to {default_shell} — log out and back in to apply.")
    return True


def step_install_fonts() -> bool:
    """Install all 28 trimmed font families into ~/.local/share/fonts/ using fixed-height Calm Stream UI."""
    print_stage_header("Install Fonts", icon="")
    print_focal(f"Installing {len(FONT_SPECS)} trimmed font families...")
    console.print()

    fonts_root = Path.home() / ".local" / "share" / "fonts"
    t0 = time.monotonic()
    total = len(FONT_SPECS)
    done_count = installed_count = cached_count = 0
    installed_any = False
    cached_streak: list[str] = []
    failed_items: list[tuple[str, str]] = []

    spinner = Spinner("dots", style="ui.accent")
    overall_bar, overall_task = _make_short_progress("fonts", total)
    byte_bar = _make_byte_progress("fetch")
    active_name = ""
    active_phase = "checking"
    active_start = 0.0
    show_byte_bar = False

    def set_state(phase: str, use_bytes: bool) -> None:
        nonlocal active_phase, show_byte_bar
        active_phase = phase
        show_byte_bar = use_bytes

    def render_ticker() -> RenderableType:
        if not active_name:
            status: Text | None = None
        else:
            status = Text.assemble(
                f"[{done_count + 1:02d}/{total:02d}]  ",
                (active_name, "ui.pkg"),
                f"  {active_phase}  ",
                (f"{time.monotonic() - active_start:.1f}s", "ui.accent"),
            )
        counts = _counts_pill(installed_count, cached_count=cached_count, fail_count=len(failed_items), fail_word="")
        return _make_live_bar_layout(spinner, status, counts, byte_bar if show_byte_bar else overall_bar)

    def flush_cached(live: Live) -> None:
        if (line := _build_cached_line(cached_streak)) is not None:
            live.console.print(line)
            cached_streak.clear()

    with (
        httpx.Client(headers=HTTP_HEADERS, follow_redirects=True, timeout=90.0) as client,
        Live(get_renderable=render_ticker, console=console, refresh_per_second=12, transient=True) as live,
    ):
        for spec in FONT_SPECS:
            active_name, active_phase, active_start, show_byte_bar = spec.name, "checking", time.monotonic(), False
            font_dir = fonts_root / spec.name
            t_font = time.monotonic()

            if font_dir.is_dir() and (any(font_dir.glob("*.ttf")) or any(font_dir.glob("*.otf"))):
                cached_count += 1
                cached_streak.append(spec.name)
                log(f"[fonts:{spec.name}] Already installed in {font_dir}; skipping.")
                done_count += 1
                overall_bar.advance(overall_task, 1)
                continue

            flush_cached(live)

            if RUNTIME.dry_run:
                installed_count += 1
                installed_any = True
                log(f"[fonts:{spec.name}] [DRY-RUN] Would install ({spec.kind}) -> {font_dir}")
                _wait(0.05)
                live.console.print(
                    _event_row(
                        "✔",
                        "ui.success",
                        Text.assemble(("Installed  ", "ui.success"), (spec.name, "ui.pkg"), ("  (dry-run)", "ui.dim")),
                        Text(_fmt_dur(time.monotonic() - t_font), style="ui.dim"),
                    )
                )
                done_count += 1
                overall_bar.advance(overall_task, 1)
                continue

            err_reason: str | None = None
            err_details = ""
            file_count = 0
            try:
                if spec.kind == "local_file":
                    candidates = (REPO_DIR / spec.local_rel, fonts_root / Path(spec.local_rel).name)
                    src = next((p for p in candidates if p.is_file()), None)
                    if src is None:
                        raise FileNotFoundError(f"missing {spec.local_rel}")
                    if not _is_valid_font_file(src):
                        raise ValueError(f"{src.name} failed TTF/OTF magic check")
                    font_dir.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(src, font_dir / src.name)
                    file_count = 1

                elif spec.kind == "direct_archive":
                    tmp_path, _, final_url = _stream_to_tempfile(client, spec.url, byte_progress=byte_bar, on_state=set_state)
                    try:
                        set_state("extracting", False)
                        file_count = _extract_font_archive(tmp_path, final_url, font_dir, spec.member_regex)
                    finally:
                        tmp_path.unlink(missing_ok=True)

                elif spec.kind == "github_latest_regex":
                    set_state("resolving release", False)
                    _, dl_url, asset_name = _resolve_latest_release(client, spec.url, spec.asset_regex)
                    tmp_path, _, _ = _stream_to_tempfile(client, dl_url, byte_progress=byte_bar, on_state=set_state)
                    try:
                        set_state("extracting", False)
                        file_count = _extract_font_archive(tmp_path, asset_name, font_dir, spec.member_regex)
                    finally:
                        tmp_path.unlink(missing_ok=True)

                elif spec.kind == "apple_dmg":
                    tmp_path, _, _ = _stream_to_tempfile(client, spec.url, byte_progress=byte_bar, on_state=set_state)
                    try:
                        set_state("unpacking DMG", False)
                        file_count = _extract_apple_dmg(tmp_path, font_dir, spec.member_regex)
                    finally:
                        tmp_path.unlink(missing_ok=True)

                else:  # raw_files
                    font_dir.mkdir(parents=True, exist_ok=True)
                    written: set[Path] = set()
                    for raw_url in spec.urls:
                        fname = unquote(httpx.URL(raw_url).path.rsplit("/", 1)[-1])
                        tmp_path, _, _ = _stream_to_tempfile(client, raw_url, byte_progress=byte_bar, on_state=set_state)
                        try:
                            if not _is_valid_font_file(tmp_path):
                                raise ValueError(f"{fname} failed TTF/OTF magic check")
                            out_file = font_dir / fname
                            shutil.move(str(tmp_path), str(out_file))
                            written.add(out_file)
                        finally:
                            tmp_path.unlink(missing_ok=True)
                    file_count = len(written)

                if file_count == 0:
                    raise ValueError("0 matching font files extracted")
            except httpx.HTTPStatusError as exc:
                err_reason, err_details = f"HTTP {exc.response.status_code}", str(exc)
            except httpx.RequestError as exc:
                err_reason, err_details = "network error", f"{type(exc).__name__}: {exc}"
            except (OSError, ValueError, RuntimeError, zipfile.BadZipFile, tarfile.TarError, subprocess.SubprocessError) as exc:
                err_reason, err_details = "install error", str(exc)

            font_elapsed = time.monotonic() - t_font
            if err_reason is not None:
                failed_items.append((spec.name, err_reason))
                record_fail(spec.name, err_reason, details=err_details)
                live.console.print(
                    _event_row(
                        "✘",
                        "ui.error",
                        Text.assemble(("Failed     ", "ui.error"), (spec.name, "ui.error"), (f"  ({err_reason})", "ui.dim")),
                        Text(_fmt_dur(font_elapsed), style="ui.dim"),
                    )
                )
            else:
                installed_count += 1
                installed_any = True
                log(f"[fonts:{spec.name}] Installed {file_count} files into {font_dir}.")
                live.console.print(
                    _event_row(
                        "✔",
                        "ui.success",
                        Text.assemble(("Installed  ", "ui.success"), (spec.name, "ui.pkg"), (f"  ({file_count} files)", "ui.dim")),
                        Text(_fmt_dur(font_elapsed), style="ui.dim"),
                    )
                )

            done_count += 1
            overall_bar.advance(overall_task, 1)

        flush_cached(live)

        if installed_any:
            active_name, active_phase, active_start, show_byte_bar = "fc-cache", "rebuilding cache", time.monotonic(), False
            t_fc = time.monotonic()
            fc_ok = run_cmd(["fc-cache", "-fv"])
            fc_dur = Text(_fmt_dur(time.monotonic() - t_fc), style="ui.dim")
            if fc_ok:
                print()
                live.console.print(_event_row("✔", "ui.success", Text.assemble(("Rebuilt    ", "ui.success"), ("fc-cache", "ui.pkg")), fc_dur))
            else:
                print()
                failed_items.append(("fc-cache", "font cache rebuild failed"))
                record_fail("fc-cache", "font cache rebuild failed")
                live.console.print(_event_row("✘", "ui.error", Text.assemble(("Failed     ", "ui.error"), ("fc-cache", "ui.error")), fc_dur))

    total_elapsed = time.monotonic() - t0
    log(f"[fonts] Completed in {total_elapsed:.1f}s: installed={installed_count}, cached={cached_count}, failed={len(failed_items)}")
    _print_done_footer(
        "fonts",
        total_elapsed,
        _counts_pill(installed_count, "installed", cached_count=cached_count, cached_word="cached", fail_count=len(failed_items)),
    )
    for fname, reason in failed_items:
        console.print(Text.assemble(("    ✘ ", "ui.error"), (fname, "ui.pkg"), (f": {reason}", "ui.dim")))
    return not failed_items


def step_setup_sddm() -> bool:
    print_stage_header("Setup SDDM Theme", icon="")
    print_focal("Configuring SDDM login greeter...")

    if not is_installed("sddm"):
        if RUNTIME.dry_run:
            print_sub("[dry-run] sddm is not installed yet — simulating greeter & theme setup.")
            log("[DRY-RUN] sddm not installed on host; continuing greeter/theme simulation.")
        else:
            print_err("SDDM is not installed; skipping greeter switch to avoid disabling the current display manager.")
            record_fail("sddm", "package not installed")
            return False

    known_greeters = ("gdm.service", "lightdm.service", "greetd.service", "ly.service", "lemurs.service", "lxdm.service", "plasmalogin.service", "cosmic-greeter.service")

    if not is_service_enabled("sddm.service"):
        for greeter in known_greeters:
            if is_service_enabled(greeter):
                if not disable_systemd_service(greeter):
                    print_err(f"Failed to disable {greeter}.")
                    record_fail(greeter, "failed to disable greeter")
                    return False
                run_cmd(["sudo", "-n", "systemctl", "mask", greeter])
                print_sub(f"Disabled and masked {greeter}.")
                record_warn(f"Disabled and masked {greeter} in favor of SDDM.")

        run_cmd(["sudo", "-n", "systemctl", "unmask", "sddm.service"])
        if enable_systemd_service("sddm.service"):
            print_ok("Enabled SDDM login greeter.")
        else:
            print_err("Failed to enable SDDM login greeter.")
            record_fail("sddm.service", "failed to enable SDDM greeter")
            record_warn("Competing greeter was disabled, but SDDM failed to enable — no active greeter is set.")
            return False
    else:
        print_sub("SDDM is already enabled.")

    sddm_theme_url = "https://github.com/rd6260/sddm-themes.git"
    theme_name = "CBRPNK"
    repo_dir = Path.home() / "git-repos" / "sddm-themes"

    if RUNTIME.dry_run:
        log(f"[DRY-RUN] Would clone {sddm_theme_url} into {repo_dir} and run bash install.sh {theme_name}")
        print_ok(f"[dry-run] Would clone SDDM themes repository into {repo_dir}.")
        print_ok(f"[dry-run] Would apply SDDM theme: {theme_name}")
        record_note(f"SDDM theme '{theme_name}' applied — reboot to see the updated login greeter.")
        return True

    repo_dir.parent.mkdir(parents=True, exist_ok=True)
    cleanup_dir(repo_dir)

    with console.status(f"Cloning SDDM themes repository from [accent]{sddm_theme_url}[/accent]..."):
        if not run_cmd(["git", "clone", "--depth", "1", sddm_theme_url, str(repo_dir)]):
            print_err(f"Failed to clone {sddm_theme_url}.")
            record_fail("sddm-themes", "git clone failed", details=sddm_theme_url)
            return False
    print_ok(f"Cloned SDDM themes repository into {repo_dir}.")

    with console.status(f"Installing SDDM theme: [accent]{theme_name}[/accent]..."):
        if not run_cmd(["bash", "install.sh", theme_name], cwd=repo_dir):
            print_err(f"Failed to install SDDM theme '{theme_name}'.")
            record_fail(theme_name, "install.sh failed", details=str(repo_dir / "install.sh"))
            return False

    print_ok(f"Applied SDDM theme: {theme_name}")
    record_note(f"SDDM theme '{theme_name}' applied — reboot to see the updated login greeter.")
    return True


def _detect_kvm_arch_module() -> str | None:
    match = re.search(r"^flags\s*:(.*)$", _read_text_safe(Path("/proc/cpuinfo")), re.MULTILINE)
    flags = set(match.group(1).split()) if match else set()
    return "kvm_intel" if "vmx" in flags else ("kvm_amd" if "svm" in flags else None)


def _build_vm_tasks(kvm_arch_mod: str) -> list[tuple[str, Callable[[], _TaskResult]]]:
    def task_nested_conf() -> _TaskResult:
        res = _sync_root_file(Path("/etc/modprobe.d/kvm-nested.conf"), f"options {kvm_arch_mod} nested=1\n")
        if res.status == "fail":
            record_warn("Failed to write /etc/modprobe.d/kvm-nested.conf; nested VMs will stay disabled.")
            return _TaskResult("warn", verb="Warning", note="write failed — nested VMs stay disabled")
        return res

    def task_modload_conf() -> _TaskResult:
        res = _sync_root_file(Path("/etc/modules-load.d/kvm.conf"), f"kvm\n{kvm_arch_mod}\n")
        if res.status == "fail":
            record_warn("Failed to write /etc/modules-load.d/kvm.conf.")
            return _TaskResult("warn", verb="Warning", note="failed to write boot module config")
        return res

    def task_dev_kvm() -> _TaskResult:
        kvm_dev = Path("/dev/kvm")
        if kvm_dev.exists():
            return _TaskResult("ready")
        run_cmd(["sudo", "-n", "modprobe", "kvm"])
        run_cmd(["sudo", "-n", "modprobe", kvm_arch_mod])
        if kvm_dev.exists():
            return _TaskResult("configured")
        if RUNTIME.dry_run:
            return _TaskResult("warn", verb="Skipped", note="/dev/kvm not active yet (dry-run)")
        record_fail("/dev/kvm", "device node missing — enable virtualization in BIOS")
        return _TaskResult("fail", verb="Failed", note="device node missing — enable VT-x / SVM in BIOS", fatal=True)

    def task_images_dir() -> _TaskResult:
        images_dir = Path("/var/lib/libvirt/images")
        existed = images_dir.exists()
        if not existed and not run_cmd(["sudo", "-n", "mkdir", "-p", str(images_dir)]):
            record_fail(str(images_dir), "mkdir failed")
            return _TaskResult("fail", verb="Failed", note="mkdir failed", fatal=True)

        btrfs_cow_set = False
        if not RUNTIME.dry_run or images_dir.exists():
            fs_type = subprocess.run(["stat", "-f", "-c", "%T", str(images_dir)], capture_output=True, text=True, check=False).stdout.strip().lower()
            if fs_type == "btrfs":
                attrs = subprocess.run(["sudo", "-n", "lsattr", "-d", str(images_dir)], capture_output=True, text=True, check=False).stdout.split()
                if not (attrs and "C" in attrs[0]):
                    if run_cmd(["sudo", "-n", "chattr", "+C", str(images_dir)]):
                        btrfs_cow_set = True
                    else:
                        record_warn(f"Failed to set chattr +C on {images_dir}; disk I/O may be slower on Btrfs.")
                        return _TaskResult("warn", verb="Warning", note="chattr +C failed — disk I/O may be slower on Btrfs")

        return _TaskResult("configured" if (not existed or btrfs_cow_set) else "ready")

    def task_libvirt_group() -> _TaskResult:
        user = getpass.getuser()
        if "libvirt" in subprocess.run(["id", "-nG", user], capture_output=True, text=True, check=False).stdout.split():
            return _TaskResult("ready")
        if run_cmd(["sudo", "-n", "usermod", "-aG", "libvirt", user]):
            record_note(f"Added {user} to 'libvirt' group — log out and back in before opening virt-manager.")
            return _TaskResult("configured")
        record_fail("libvirt-group", f"usermod failed for {user}")
        return _TaskResult("fail", verb="Failed", note=f"usermod failed for {user}", fatal=True)

    def task_libvirt_sockets() -> _TaskResult:
        changed = False
        for sock in ("libvirtd.socket", "virtlogd.socket"):
            if is_service_enabled(sock) and run_cmd(["systemctl", "is-active", sock]):
                continue
            changed = True
            if not run_cmd(["sudo", "-n", "systemctl", "enable", "--now", sock]):
                record_fail(sock, "systemctl enable --now failed")
                return _TaskResult("fail", verb="Failed", note=f"failed to enable {sock}", fatal=True)
        return _TaskResult("configured" if changed else "ready")

    def task_virsh_default_net() -> _TaskResult:
        autostart_ok = run_cmd(["sudo", "-n", "virsh", "net-autostart", "default"])
        if not autostart_ok:
            record_warn("Failed to set default libvirt network to autostart.")

        if RUNTIME.dry_run:
            log("[DRY-RUN] Would check and start libvirt default NAT network.")
            return _TaskResult("configured") if autostart_ok else _TaskResult("warn", verb="Warning", note="net-autostart failed")

        active_nets = subprocess.run(["sudo", "-n", "virsh", "net-list", "--name"], capture_output=True, text=True, check=False).stdout.splitlines()
        if "default" in active_nets:
            return _TaskResult("ready") if autostart_ok else _TaskResult("warn", verb="Warning", note="already active; net-autostart failed")

        net_start = subprocess.run(["sudo", "-n", "virsh", "net-start", "default"], capture_output=True, text=True, check=False)
        log(f"$ sudo -n virsh net-start default\n{net_start.stdout}{net_start.stderr}")
        if net_start.returncode == 0:
            return _TaskResult("configured") if autostart_ok else _TaskResult("warn", verb="Warning", note="started; net-autostart failed")
        if "already in use" in net_start.stderr.lower():
            record_warn("libvirt default NAT subnet collided with active interface (expected inside nested VMs).")
            return _TaskResult("warn", verb="Skipped", note="192.168.122.0/24 in use — skipped start")

        record_fail("virsh-default-net", "failed to start default NAT network")
        return _TaskResult("fail", verb="Failed", note="failed to start default NAT network", fatal=True)

    return [
        ("/etc/modprobe.d/kvm-nested.conf", task_nested_conf),
        ("/etc/modules-load.d/kvm.conf", task_modload_conf),
        ("/dev/kvm", task_dev_kvm),
        ("/var/lib/libvirt/images", task_images_dir),
        ("libvirt user group", task_libvirt_group),
        ("libvirtd + virtlogd sockets", task_libvirt_sockets),
        ("virsh default network", task_virsh_default_net),
    ]


def step_setup_vm() -> bool:
    print_stage_header("Setup Virtual Machine", icon="")

    kvm_arch_mod = _detect_kvm_arch_module()
    if kvm_arch_mod is None:
        if RUNTIME.dry_run:
            console.print(Text.assemble(("  ⚠ ", "ui.warning"), ("CPU virtualization (VT-x / AMD-V) not detected; simulating with ", "ui.dim"), ("kvm_intel", "ui.pkg")))
            log("[DRY-RUN] VT-x/AMD-V flags absent; using kvm_intel for dry-run preview.")
            kvm_arch_mod = "kvm_intel"
        else:
            console.print(Text.assemble(("  ✘ ", "ui.error"), ("CPU virtualization extensions (VT-x / AMD-V) not detected.", "ui.error")))
            record_fail("/dev/kvm", "CPU lacks VT-x/AMD-V or disabled in BIOS")
            return False

    if is_installed("iptables") and not is_installed("iptables-nft"):
        log("Legacy iptables detected; replacing with iptables-nft via pacman --ask 4.")
        if not run_cmd(["sudo", "-n", "pacman", "-S", "--noconfirm", "--ask", "4", "iptables-nft"]):
            record_warn("Could not automatically replace legacy iptables with iptables-nft.")

    print_focal("Installing required Virtual Machine packages...")
    install_packages_with_table(VM_PACKAGES, manager_type="pacman")

    if not RUNTIME.dry_run and not all(is_installed(p) for p in ("libvirt", "qemu-desktop", "virt-manager")):
        console.print(Text.assemble(("    ✘ ", "ui.error"), ("Core VM packages (libvirt / qemu-desktop / virt-manager) failed to install.", "ui.error")))
        record_fail("vm-packages", "core VM packages failed to install")
        return False

    print_focal("Configuring KVM & libvirt environment...")
    console.print()
    return _run_task_stream("vm", "vm setup", _build_vm_tasks(kvm_arch_mod))


def step_post_setup_config() -> bool:
    print_stage_header("Post-Setup Configs", icon="")
    if shutil.which("noctalia"):
        record_note("Launch Noctalia via a systemd user service in session.slice (not uwsm-app) so systemd-oomd protects your shell.")
    print_ok("Post-setup verification reminders recorded.")
    return True


def run_verify_checks() -> bool:
    """Read-only post-install/post-reboot verification checks (--verify)."""

    def _probe(cmd: list[str]) -> str:
        try:
            proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False)
            return proc.stdout.strip() or f"(exit {proc.returncode})"
        except FileNotFoundError:
            return "(not installed)"

    rig_bin = Path.home() / ".local" / "bin" / "rig"
    auto_cpufreq_present = subprocess.run(["pacman", "-Q", "auto-cpufreq"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False).returncode == 0

    table = Table(box=None, show_header=False, pad_edge=False, padding=(0, 2, 0, 0))
    table.add_column("check", style="ui.focal", no_wrap=True)
    table.add_column("value", style="ui.pkg")

    rows = [
        ("Distro", f"{DISTRO} (battery={HW['has_battery']}, intel_cpu={HW['is_intel_cpu']}, rpl_m186={HW['is_rpl_m186']}, intel_gpu={HW['has_intel_gpu']})"),
        ("rig CLI", _probe([str(rig_bin if rig_bin.exists() else "rig"), "--version"])),
        ("Power profile", _probe(["powerprofilesctl", "get"])),
        ("Core services", " | ".join(f"{u}={_probe(['systemctl', 'is-active', u])}" for u in ("power-profiles-daemon", "power-policy-boot", "thermald", "systemd-oomd"))),
        ("auto-cpufreq", "INSTALLED (remove!)" if auto_cpufreq_present else "absent (clean)"),
        ("Network sysctl", f"cc={_probe(['sysctl', '-n', 'net.ipv4.tcp_congestion_control'])}, qdisc={_probe(['sysctl', '-n', 'net.core.default_qdisc'])}"),
        ("Dev & VM sysctl", f"inotify={_probe(['sysctl', '-n', 'fs.inotify.max_user_watches'])}, swappiness={_probe(['sysctl', '-n', 'vm.swappiness'])}"),
        ("Zram", _probe(["zramctl", "--noheadings"]) or "(inactive)"),
        ("NVMe scheduler", _read_text_safe(Path("/sys/block/nvme0n1/queue/scheduler")).strip() or "(n/a)"),
        ("BAT0 threshold", _read_text_safe(Path("/sys/class/power_supply/BAT0/charge_control_end_threshold")).strip() or "(n/a)"),
        ("Legacy 99-rule", "PRESENT (remove!)" if Path("/etc/udev/rules.d/99-power-profile.rules").exists() else "absent (clean)"),
    ]
    for k, v in rows:
        table.add_row(k, v)

    console.print()
    console.print(Panel.fit(table, title="[header]Forge Verify[/header]", title_align="left", border_style="ui.border", padding=(1, 2)))
    return True


# =====================================================================
# 8. SETUP FINISH STEP & MAIN ORCHESTRATOR
# =====================================================================
def setup_end() -> None:
    ascii_text = """
███████╗███████╗████████╗██╗   ██╗██████╗                        
██╔════╝██╔════╝╚══██╔══╝██║   ██║██╔══██╗                       
███████╗█████╗     ██║   ██║   ██║██████╔╝                       
╚════██║██╔══╝     ██║   ██║   ██║██╔═══╝                        
███████║███████╗   ██║   ╚██████╔╝██║                            
╚══════╝╚══════╝   ╚═╝    ╚═════╝ ╚═╝                            
███████╗██╗███╗   ██║██╗███████╗██╗  ██╗███████╗██████╗          
██╔════╝██║████╗  ██║██║██╔════╝██║  ██║██╔════╝██╔══██╗         
█████╗  ██║██╔██╗ ██║██║███████╗███████║█████╗  ██║  ██║         
██╔══╝  ██║██║╚██╗██║██║╚════██║██╔══██║██╔══╝  ██║  ██║         
██║     ██║██║ ╚████║██║███████║██║  ██║███████╗██████╔╝██╗██╗██╗
╚═╝     ╚═╝╚═╝  ╚═══╝╚═╝╚══════╝╚═╝  ╚═╝╚══════╝╚═════╝ ╚═╝╚═╝╚═╝
    """
    console.print(Text(ascii_text, style="bold #ff79c6"))


def ask_to_reboot() -> None:
    if RUNTIME.dry_run:
        print_sub("Dry-run complete — reboot prompt skipped.")
        log("[DRY-RUN] Reboot prompt skipped.")
        return
    if reboot_prompt_helper():
        with Live(transient=True, console=console) as live:
            for i in range(5, -1, -1):
                live.update(f"[bold #ff79c6] ==> Rebooting in {i}...[/]")
                time.sleep(1)
        if not run_cmd(["sudo", "-n", "systemctl", "reboot"]) and PASSWORD:
            proc = subprocess.run(
                ["sudo", "-S", "-p", "", "systemctl", "reboot"],
                input=PASSWORD + "\n",
                check=False,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
            )
            if proc.stdout:
                log(proc.stdout)
    else:
        print_warn("Reboot skipped — remember to reboot later to apply all changes.")


def main() -> bool:
    if RUNTIME.verify:
        return run_verify_checks()

    try:
        signal.signal(signal.SIGTERM, lambda signum, _frame: sys.exit(128 + signum))
        signal.signal(signal.SIGHUP, lambda signum, _frame: sys.exit(128 + signum))
        LOG_PATH.touch()
        if RUNTIME.dry_run:
            log("============================== DRY RUN MODE ==============================")

        setup_sudo()
        print_banner()

        step_system_update()
        step_system_validation()
        step_install_pacman_packages()
        step_install_flatpak_packages()
        step_setup_rust()
        step_install_aur_packages()
        step_install_external_tools()
        step_symlink()
        step_copy_files()
        step_system_tuning()
        step_systemd_services()
        step_setup_shell()
        step_install_fonts()
        step_setup_sddm()
        step_setup_vm()
        step_post_setup_config()

        if FAILED_ITEMS:
            console.print("\n[focal]==>[/focal] [error]Setup finished with errors.[/error]")
            print_sub("Please review the summary and log file carefully.")
            return False

        console.print("\n[focal]==>[/focal] [success]Setup finished successfully![/success]")
        setup_end()
    except KeyboardInterrupt:
        print_warn("Script interrupted by user. Exiting cleanly...")
        record_warn("Setup was interrupted by user before all steps finished.")
        return False
    finally:
        cleanup_sudo_ticket_file()
        print_summary()

    ask_to_reboot()
    return True


if __name__ == "__main__":
    main()
