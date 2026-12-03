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
import io
import re
import signal
import zipfile
from collections.abc import Callable
from dataclasses import dataclass
from typing import Literal

import httpx
from rich.console import Console, Group, RenderableType
from rich.live import Live
from rich.padding import Padding
from rich.panel import Panel
from rich.progress import (
    BarColumn,
    DownloadColumn,
    Progress,
    SpinnerColumn,
    TaskID,
    TaskProgressColumn,
    TextColumn,
    TimeElapsedColumn,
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
        # Tokyo Night styles for package, file, service, font, and VM UIs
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


@dataclass(slots=True)
class _RuntimeConfig:
    dry_run: bool = False
    fast: bool = False


def _parse_cli_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Forge Arch Linux desktop deployment script.")
    parser.add_argument(
        "-n",
        "--dry-run",
        action="store_true",
        help="Simulate deployment without modifying packages, files, services, or system config.",
    )
    parser.add_argument(
        "--fast",
        action="store_true",
        help="Speed up simulated/UI pauses (useful with --dry-run).",
    )
    return parser.parse_args(argv)


_CLI_ARGS = _parse_cli_args() if __name__ == "__main__" else _parse_cli_args([])
RUNTIME = _RuntimeConfig(dry_run=bool(_CLI_ARGS.dry_run), fast=bool(_CLI_ARGS.fast))

UI_MAX_WIDTH = 80
console = Console(theme=CUSTOM_THEME)
_LOG_PREFIX = "forge-deploy-dryrun" if RUNTIME.dry_run else "forge-deploy"
LOG_PATH = Path(f"/tmp/{_LOG_PREFIX}-{datetime.now(tz=UTC):%d-%m-%y_%H-%M-%S}.log")
STEP_COUNTER = 0

IS_OMARCHY = platform.freedesktop_os_release().get("NAME", "").lower() == "omarchy"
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
    # Terminals & Apps
    "kitty",
    "ghostty",
    "kmscon",
    "helium-browser-bin",
    # Display Manager & Xwayland
    "sddm",
    "xorg-xhost",
    # Storage & USB Automounting
    "ntfs-3g",
    "udisks2",
    "udiskie",
    "pacman-contrib",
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
    # System Utilities, Ricing & Viewers
    "keyd",
    "tesseract-data-eng",
    "matugen",
    "imv",
    "mpv",
    "zathura",
]

AUR_PACKAGES = [
    "brave-origin-bin",
    "visual-studio-code-bin",
    "localsend-bin",
]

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

GLOBAL_SUDO_TICKET_PATH = "/etc/sudoers.d/99-forge-deploy"
STEP_DELAY = 1.0
OP_DELAY = 0.3
PASSWORD = ""


# =====================================================================
# 3. LOW-LEVEL HELPERS (Subprocess, File I/O, Sudo, Printing Summary)
# =====================================================================
CURRENT_STAGE = "General"
FAILED_ITEMS: list[tuple[str, str, str]] = []
WARNINGS: list[tuple[str, str]] = []
USER_NOTES: list[str] = []

ANSI_ESCAPE_RE = re.compile(
    "|".join(
        (
            r"\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)",
            r"\x1b\[[0-?]*[ -/]*[@-~]",
            r"\x1b[\(\)][0-9A-Za-z]",
            r"\x1b[@-Z\\-_]",
        )
    )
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

    sections.extend(["", f"[dim]Log:[/dim] [accent]{LOG_PATH}[/accent]"])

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
    return (len(cmd) >= 2 and cmd[:2] in (["pacman", "-Q"], ["flatpak", "info"], ["systemctl", "is-enabled"], ["systemctl", "is-active"])) or cmd == [
        "rustup",
        "run",
        "stable",
        "rustc",
        "--version",
    ]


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
    tmp = Path("/tmp/99-forge-deploy")
    tmp.write_text(f"Defaults:{getpass.getuser()} timestamp_type=global\n", encoding="utf-8")

    try:
        if _sudo_n(["visudo", "-cf", str(tmp)]):
            if _sudo_n(["install", "-m", "0440", "-o", "root", "-g", "root", str(tmp), GLOBAL_SUDO_TICKET_PATH]):
                atexit.register(cleanup_sudo_ticket_file)
            else:
                print_err("Failed to install global sudo ticket drop-in.")
                record_warn("Failed to install global sudo ticket; long builds may prompt for sudo.")
    finally:
        tmp.unlink(missing_ok=True)

    if subprocess.run(["sudo", "-v", "-S", "-p", ""], check=False, text=True, input=PASSWORD + "\n").returncode != 0:
        print_err("Sudo re-authentication failed.")
        sys.exit(1)


def cleanup_sudo_ticket_file() -> None:
    if not Path(GLOBAL_SUDO_TICKET_PATH).exists():
        return
    proc = subprocess.run(
        ["sudo", "-n", "rm", "-f", GLOBAL_SUDO_TICKET_PATH],
        check=False,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    log(proc.stdout)
    if proc.returncode == 0:
        log(f"Removed global sudo ticket: {GLOBAL_SUDO_TICKET_PATH}")
    else:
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

    def _keep_alive() -> None:
        while True:
            time.sleep(60)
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
    console.print(" [bold]Initializing Forge deployment...[/bold]")
    if RUNTIME.dry_run:
        console.print(" [ui.warning]==> DRY RUN MODE:[/ui.warning] No changes will be applied to your system.")
    console.print(f" [dim]==> Log file created at: [accent]{LOG_PATH}[/accent][/dim]")


# =====================================================================
# 5. AUR HELPER ENGINE (Pure Functions)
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


# =====================================================================
# 6. FLATPAK SETUP HELPER FUNCTIONS
# =====================================================================
def install_flatpak() -> bool:
    return run_cmd(["sudo", "-n", "pacman", "-S", "flatpak", "--noconfirm", "--needed"])


def add_flatpak_repo(name: str, url: str) -> bool:
    return run_cmd(["flatpak", "remote-add", "--user", "--if-not-exists", name, url])


# =====================================================================
# 7. HELPER FUNCTIONS USED IN WORKFLOW STEPS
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


def _make_live_bar_layout(spinner: Spinner, status: Text | None, right_counts: Text, progress: Progress) -> RenderableType:
    info_row = _make_grid(max(24, _ui_width() - 6))
    info_row.add_column(width=2, no_wrap=True)
    info_row.add_column(ratio=1)
    info_row.add_column(justify="right", no_wrap=True)
    info_row.add_row(Text("") if status is None else spinner, Text("Preparing…", style="ui.muted") if status is None else status, right_counts)
    return Group(Padding(info_row, (0, 2, 0, 4)), Padding(progress, (1, 3, 0, 4)))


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
    """Compact single-line event row used across package, validation, and VM runners."""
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


def _resolve_src(repo_dir: Path, raw: str) -> Path:
    p = Path(raw).expanduser()
    return p if p.is_absolute() else repo_dir / p


def _prepare_dest(source: Path, dest: Path, sudo: bool, op_name: str) -> bool:
    """Validates source, removes any existing target, and ensures destination parent exists."""
    if not source.exists():
        record_fail(source.name, "missing source", details=f"{source} -> {dest}")
        return False

    if dest.exists() or dest.is_symlink():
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
        if not dest.parent.exists() and not run_cmd(["sudo", "-n", "mkdir", "-p", str(dest.parent)]):
            record_fail(dest.name, "mkdir failed", details=str(dest.parent))
            return False
    else:
        dest.parent.mkdir(parents=True, exist_ok=True)
    return True


def _dry_run_file_op(op_name: str, source: Path, dest: Path, sudo: bool) -> bool:
    if (Path(__file__).resolve().parent / "payload").is_dir() and not source.exists():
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
        if not run_cmd(["sudo", "-n", "cp", "-rfT", str(source), str(dest)]):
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


# -- symlink & copy files UI helpers (Aligned Auto-Scoped Table) -------
# Listed in display order; matching checks deepest paths first automatically.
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
# 8. WORKFLOW STEPS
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


def step_symlink() -> bool:
    print_stage_header("Symlink Files and Folders", icon="")
    print_focal("Linking configuration files and dotfiles...")
    repo_dir = Path(__file__).resolve().parent

    # Uses ln -T: include the final file/folder name in every destination path.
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
        "payload/pictures/wallpapers": "~/Pictures/wallpapers",
    }
    sudo_links = {
        "payload/terminals/kmscon/kmscon.conf": "/etc/kmscon/kmscon.conf",
        "payload/system/keyd/default.conf": "/etc/keyd/default.conf",
        "payload/system/libinput/local-overrides.quirks": "/etc/libinput/local-overrides.quirks",
        "/usr/lib/systemd/system/kmsconvt@.service": "/etc/systemd/system/autovt@.service",
    }

    links = [
        *(FileOp(_resolve_src(repo_dir, s), Path(d).expanduser(), user=True) for s, d in user_links.items()),
        *(FileOp(_resolve_src(repo_dir, s), Path(d).expanduser(), user=False) for s, d in sudo_links.items()),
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

    return run_file_ops_table(links, "symlink", source_root=repo_dir / "payload")


def step_copy_files() -> bool:
    print_stage_header("Copy Files and Folders", icon="󰆏")
    print_focal("Copying standalone configuration files...")
    repo_dir = Path(__file__).resolve().parent

    user_copies = {
        "payload/apps/brave/brave-origin-flags.conf": "~/.config/brave-origin-flags.conf",
    }
    copies = [FileOp(_resolve_src(repo_dir, s), Path(d).expanduser(), user=True, kind="copy") for s, d in user_copies.items()]
    return run_file_ops_table(copies, "copy", source_root=repo_dir / "payload")


def step_systemd_services() -> bool:
    print_stage_header("Systemd Services", icon="")

    user_services = [] if IS_OMARCHY else ["hyprpolkitagent.service"]
    # sddm is managed in step_setup_sddm; kmsconvt@tty3 avoids conflicting with SDDM on tty1/tty2.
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
    print_stage_header("Install Fonts", icon="")
    print_focal("Installing Nerd Fonts...")
    console.print()

    font_list = {
        "FiraCode": "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.zip",
        "SourceCode-Pro": "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/SourceCodePro.zip",
        "ZedMono": "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/ZedMono.zip",
    }

    t0 = time.monotonic()
    installed_count = cached_count = 0
    failed_items: list[tuple[str, str]] = []
    installed_any = False

    progress = Progress(
        TextColumn("  "),
        SpinnerColumn(style="cyan"),
        TextColumn("[spinner_text]{task.fields[name]:<16}[/spinner_text]"),
        BarColumn(bar_width=24, complete_style="cyan", finished_style="success"),
        DownloadColumn(),
        TransferSpeedColumn(),
        TimeElapsedColumn(),
        console=console,
    )

    with Live(
        get_renderable=lambda: progress if progress.tasks else Text(""),
        console=console,
        refresh_per_second=12,
        transient=True,
    ) as live:

        def _print_font_row(action: str, name: str, status: Text, elapsed_s: float | None = None, *, is_error: bool = False) -> None:
            row = _make_grid(_ui_width())
            row.add_column(width=5, no_wrap=True)
            row.add_column(width=11, no_wrap=True)
            row.add_column(width=20, no_wrap=True)
            row.add_column(ratio=1, no_wrap=True)
            row.add_column(width=8, justify="right", no_wrap=True)
            dur = Text(_fmt_dur(elapsed_s), style="ui.dim") if elapsed_s is not None else Text("")
            row.add_row(Text("  -> ", style="ui.focal"), Text(f"{action} :: ", style="white"), Text(name, style="ui.error" if is_error else "ui.pkg"), status, dur)
            live.console.print(row)

        ok_badge = Text.assemble(("[", "white"), ("✔", "ui.success"), ("]", "white"))
        err_badge = Text.assemble(("[", "white"), ("✘", "ui.error"), ("]", "white"))

        with httpx.Client(follow_redirects=True, timeout=30.0) as client:
            for font_name, font_url in font_list.items():
                font_dir = Path.home() / ".local" / "share" / "fonts" / font_name
                t_font = time.monotonic()

                if font_dir.is_dir() and (any(font_dir.glob("*.ttf")) or any(font_dir.glob("*.otf"))):
                    cached_count += 1
                    log(f"[{font_name}] Already installed in {font_dir}; skipping download.")
                    _wait(OP_DELAY)
                    _print_font_row("install", font_name, Text("— Up to date", style="ui.muted"))
                    continue

                if RUNTIME.dry_run:
                    log(f"[DRY-RUN] Would download and extract {font_name} from {font_url} into {font_dir}")
                    _wait(OP_DELAY)
                    installed_count += 1
                    installed_any = True
                    _print_font_row("install", font_name, Text.assemble(ok_badge, (" (dry-run)", "ui.dim")), time.monotonic() - t_font)
                    continue

                font_dir.mkdir(parents=True, exist_ok=True)
                log(f"[{font_name}] Requesting URL: {font_url}")
                task_id = progress.add_task("download", name=font_name, total=None)
                live.refresh()
                buf = io.BytesIO()
                err_reason: str | None = None
                err_details = ""

                try:
                    with client.stream("GET", font_url) as resp:
                        log(f"[{font_name}] Response: {resp.status_code} {resp.reason_phrase} ({resp.url})")
                        resp.raise_for_status()
                        if total_size := int(resp.headers.get("content-length", 0)):
                            progress.update(task_id, total=total_size)
                        for chunk in resp.iter_bytes(chunk_size=16384):
                            buf.write(chunk)
                            progress.update(task_id, completed=resp.num_bytes_downloaded)

                    buf.seek(0)
                    extracted = 0
                    with zipfile.ZipFile(buf) as zf:
                        for member in zf.namelist():
                            if member.endswith((".ttf", ".otf")) and not member.startswith("__MACOSX/"):
                                (font_dir / Path(member).name).write_bytes(zf.read(member))
                                extracted += 1

                    if extracted == 0:
                        record_warn(f"{font_name}: archive contained 0 .ttf/.otf font files.")
                    else:
                        installed_any = True
                    log(f"[{font_name}] Extracted {extracted} font files into {font_dir}.")
                except httpx.HTTPStatusError as e:
                    err_reason, err_details = f"HTTP {e.response.status_code}", str(e)
                except httpx.RequestError as e:
                    err_reason, err_details = "network error", f"{type(e).__name__}: {e}"
                except zipfile.BadZipFile as e:
                    err_reason, err_details = "invalid zip", str(e)

                font_elapsed = time.monotonic() - t_font
                progress.remove_task(task_id)
                live.refresh()

                if err_reason is not None:
                    failed_items.append((font_name, err_reason))
                    record_fail(font_name, err_reason, details=err_details)
                    _print_font_row("install", font_name, err_badge, font_elapsed, is_error=True)
                else:
                    installed_count += 1
                    _print_font_row("install", font_name, ok_badge, font_elapsed)

        if installed_any:
            t_fc = time.monotonic()
            fc_task = progress.add_task("fc-cache", name="fc-cache", total=None)
            live.refresh()
            fc_ok = run_cmd(["fc-cache", "-fv"])
            fc_elapsed = time.monotonic() - t_fc
            progress.remove_task(fc_task)
            live.refresh()

            if fc_ok:
                _print_font_row("rebuild", "fc-cache", ok_badge, fc_elapsed)
            else:
                failed_items.append(("fc-cache", "font cache rebuild failed"))
                record_fail("fc-cache", "font cache rebuild failed")
                _print_font_row("rebuild", "fc-cache", err_badge, fc_elapsed, is_error=True)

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

    known_greeters = ("gdm.service", "lightdm.service", "greetd.service", "ly.service", "lemurs.service", "lxdm.service", "plasmalogin.service")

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


@dataclass(frozen=True, slots=True)
class _VmTaskResult:
    status: Literal["configured", "ready", "warn", "fail"]
    verb: str = ""
    note: str = ""
    fatal: bool = False


def _detect_kvm_arch_module() -> str | None:
    match = re.search(r"^flags\s*:(.*)$", Path("/proc/cpuinfo").read_text(encoding="utf-8", errors="ignore"), re.MULTILINE)
    flags = set(match.group(1).split()) if match else set()
    return "kvm_intel" if "vmx" in flags else ("kvm_amd" if "svm" in flags else None)


def _write_root_conf(dest: Path, content: str) -> bool:
    if RUNTIME.dry_run:
        log(f"[DRY-RUN] Would write root config: {dest}")
        return True
    tmp = Path(f"/tmp/{dest.name}")
    tmp.write_text(content, encoding="utf-8")
    try:
        return run_cmd(["sudo", "-n", "install", "-m", "0644", "-o", "root", "-g", "root", str(tmp), str(dest)])
    finally:
        tmp.unlink(missing_ok=True)


def _build_vm_tasks(kvm_arch_mod: str) -> list[tuple[str, Callable[[], _VmTaskResult]]]:
    def task_nested_conf() -> _VmTaskResult:
        conf = Path("/etc/modprobe.d/kvm-nested.conf")
        if conf.exists():
            return _VmTaskResult("ready")
        if _write_root_conf(conf, f"options {kvm_arch_mod} nested=1\n"):
            return _VmTaskResult("configured")
        record_warn(f"Failed to write {conf}; nested VMs will stay disabled.")
        return _VmTaskResult("warn", verb="Warning", note="write failed — nested VMs stay disabled")

    def task_modload_conf() -> _VmTaskResult:
        conf = Path("/etc/modules-load.d/kvm.conf")
        if conf.exists():
            return _VmTaskResult("ready")
        if _write_root_conf(conf, f"kvm\n{kvm_arch_mod}\n"):
            return _VmTaskResult("configured")
        record_warn(f"Failed to write {conf}.")
        return _VmTaskResult("warn", verb="Warning", note="failed to write boot module config")

    def task_dev_kvm() -> _VmTaskResult:
        kvm_dev = Path("/dev/kvm")
        if kvm_dev.exists():
            return _VmTaskResult("ready")
        run_cmd(["sudo", "-n", "modprobe", "kvm"])
        run_cmd(["sudo", "-n", "modprobe", kvm_arch_mod])
        if kvm_dev.exists():
            return _VmTaskResult("configured")
        if RUNTIME.dry_run:
            return _VmTaskResult("warn", verb="Skipped", note="/dev/kvm not active yet (dry-run)")
        record_fail("/dev/kvm", "device node missing — enable virtualization in BIOS")
        return _VmTaskResult("fail", verb="Failed", note="device node missing — enable VT-x / SVM in BIOS", fatal=True)

    def task_images_dir() -> _VmTaskResult:
        images_dir = Path("/var/lib/libvirt/images")
        existed = images_dir.exists()
        if not existed and not run_cmd(["sudo", "-n", "mkdir", "-p", str(images_dir)]):
            record_fail(str(images_dir), "mkdir failed")
            return _VmTaskResult("fail", verb="Failed", note="mkdir failed", fatal=True)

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
                        return _VmTaskResult("warn", verb="Warning", note="chattr +C failed — disk I/O may be slower on Btrfs")

        return _VmTaskResult("configured" if (not existed or btrfs_cow_set) else "ready")

    def task_libvirt_group() -> _VmTaskResult:
        user = getpass.getuser()
        if "libvirt" in subprocess.run(["id", "-nG", user], capture_output=True, text=True, check=False).stdout.split():
            return _VmTaskResult("ready")
        if run_cmd(["sudo", "-n", "usermod", "-aG", "libvirt", user]):
            record_note(f"Added {user} to 'libvirt' group — log out and back in before opening virt-manager.")
            return _VmTaskResult("configured")
        record_fail("libvirt-group", f"usermod failed for {user}")
        return _VmTaskResult("fail", verb="Failed", note=f"usermod failed for {user}", fatal=True)

    def task_libvirt_sockets() -> _VmTaskResult:
        changed = False
        for sock in ("libvirtd.socket", "virtlogd.socket"):
            if is_service_enabled(sock) and run_cmd(["systemctl", "is-active", sock]):
                continue
            changed = True
            if not run_cmd(["sudo", "-n", "systemctl", "enable", "--now", sock]):
                record_fail(sock, "systemctl enable --now failed")
                return _VmTaskResult("fail", verb="Failed", note=f"failed to enable {sock}", fatal=True)
        return _VmTaskResult("configured" if changed else "ready")

    def task_virsh_default_net() -> _VmTaskResult:
        autostart_ok = run_cmd(["sudo", "-n", "virsh", "net-autostart", "default"])
        if not autostart_ok:
            record_warn("Failed to set default libvirt network to autostart.")

        if RUNTIME.dry_run:
            log("[DRY-RUN] Would check and start libvirt default NAT network.")
            return _VmTaskResult("configured") if autostart_ok else _VmTaskResult("warn", verb="Warning", note="net-autostart failed")

        active_nets = subprocess.run(["sudo", "-n", "virsh", "net-list", "--name"], capture_output=True, text=True, check=False).stdout.splitlines()
        if "default" in active_nets:
            return _VmTaskResult("ready") if autostart_ok else _VmTaskResult("warn", verb="Warning", note="already active; net-autostart failed")

        net_start = subprocess.run(["sudo", "-n", "virsh", "net-start", "default"], capture_output=True, text=True, check=False)
        log(f"$ sudo -n virsh net-start default\n{net_start.stdout}{net_start.stderr}")
        if net_start.returncode == 0:
            return _VmTaskResult("configured") if autostart_ok else _VmTaskResult("warn", verb="Warning", note="started; net-autostart failed")
        if "already in use" in net_start.stderr.lower():
            record_warn("libvirt default NAT subnet collided with active interface (expected inside nested VMs).")
            return _VmTaskResult("warn", verb="Skipped", note="192.168.122.0/24 in use — skipped start")

        record_fail("virsh-default-net", "failed to start default NAT network")
        return _VmTaskResult("fail", verb="Failed", note="failed to start default NAT network", fatal=True)

    return [
        ("/etc/modprobe.d/kvm-nested.conf", task_nested_conf),
        ("/etc/modules-load.d/kvm.conf", task_modload_conf),
        ("/dev/kvm", task_dev_kvm),
        ("/var/lib/libvirt/images", task_images_dir),
        ("libvirt user group", task_libvirt_group),
        ("libvirtd + virtlogd sockets", task_libvirt_sockets),
        ("virsh default network", task_virsh_default_net),
    ]


def _configure_vm_kvm_environment(kvm_arch_mod: str) -> bool:
    print_focal("Configuring KVM & libvirt environment...")
    console.print()

    tasks = _build_vm_tasks(kvm_arch_mod)
    total_tasks = len(tasks)
    t_cfg = time.monotonic()

    cfg_done = cfg_ok = cfg_ready = 0
    ready_streak: list[str] = []
    cfg_warns: list[tuple[str, str]] = []
    cfg_fails: list[tuple[str, str]] = []
    aborted = False

    cfg_spinner = Spinner("dots", style="ui.accent")
    active_task = ""
    active_task_start = 0.0
    cfg_bar, cfg_task_id = _make_short_progress("vm", total_tasks)

    def render_cfg_ticker() -> RenderableType:
        st = (
            Text.assemble(
                f"[{cfg_done + 1:02d}/{total_tasks:02d}]  ",
                (active_task, "ui.pkg"),
                ("  configuring  ", "ui.accent"),
                (f"{time.monotonic() - active_task_start:.1f}s", "ui.accent"),
            )
            if active_task
            else None
        )
        counts = _counts_pill(cfg_ok, cached_count=cfg_ready or None, warn_count=len(cfg_warns), fail_count=len(cfg_fails))
        return _make_live_bar_layout(cfg_spinner, st, counts, cfg_bar)

    def flush_ready_streak(live: Live) -> None:
        if (line := _build_cached_line(ready_streak, verb="already ready", preview_limit=2)) is not None:
            live.console.print(line)
            ready_streak.clear()

    with Live(get_renderable=render_cfg_ticker, console=console, refresh_per_second=12, transient=True) as live:
        for label, task_fn in tasks:
            active_task, active_task_start = label, time.monotonic()
            _wait(0.12)
            res = task_fn()
            dur = Text(_fmt_dur(time.monotonic() - active_task_start), style="ui.dim")

            if res.status == "ready":
                cfg_ready += 1
                ready_streak.append(label)
                cfg_done += 1
                cfg_bar.advance(cfg_task_id, 1)
                continue

            flush_ready_streak(live)
            if res.status == "configured":
                cfg_ok += 1
                row = _event_row("✔", "ui.success", Text(label, style="ui.pkg"), dur, verb=("Configured", "ui.success"))
            elif res.status == "warn":
                cfg_warns.append((label, res.note))
                row = _event_row("⚠", "ui.warning", Text(label, style="ui.warning"), dur, verb=(res.verb or "Warning", "ui.warning"))
            else:
                cfg_fails.append((label, res.note))
                row = _event_row("✘", "ui.error", Text(label, style="ui.error"), dur, verb=(res.verb or "Failed", "ui.error"))

            live.console.print(row)
            cfg_done += 1
            cfg_bar.advance(cfg_task_id, 1)
            _wait(OP_DELAY * 0.5)

            if res.fatal:
                aborted = True
                break

        flush_ready_streak(live)

    elapsed = time.monotonic() - t_cfg
    log(f"[vm setup] Completed in {elapsed:.1f}s: configured={cfg_ok}, ready={cfg_ready}, warnings={len(cfg_warns)}, failed={len(cfg_fails)}")
    _print_done_footer(
        "vm setup",
        elapsed,
        _counts_pill(cfg_ok, "configured", cached_count=cfg_ready, cached_word="ready", warn_count=len(cfg_warns), fail_count=len(cfg_fails)),
    )

    for w_label, w_note in cfg_warns:
        console.print(Text.assemble(("    ⚠ ", "ui.warning"), (w_label, "ui.pkg"), (f": {w_note}", "ui.dim")))
    for f_label, f_note in cfg_fails:
        console.print(Text.assemble(("    ✘ ", "ui.error"), (f_label, "ui.pkg"), (f": {f_note}", "ui.dim")))
    if cfg_fails:
        console.print(Text.assemble(("    Log: ", "ui.muted"), (str(LOG_PATH), "ui.accent")))
    return not aborted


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

    return _configure_vm_kvm_environment(kvm_arch_mod)


def step_post_setup_config() -> bool:
    print_stage_header("Post-Setup Configs", icon="")
    print_ok("No additional post-setup actions configured.")
    return True


# =====================================================================
# 9. SETUP FINISH STEP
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
        run_cmd(["sudo", "-n", "systemctl", "reboot"])
    else:
        print_warn("Reboot skipped — remember to reboot later to apply all changes.")


# =====================================================================
# 10. MAIN ORCHESTRATOR
# =====================================================================
def main() -> bool:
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
        step_symlink()
        step_copy_files()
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
        print_summary()

    ask_to_reboot()
    return True


if __name__ == "__main__":
    main()
