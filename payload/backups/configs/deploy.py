#!/usr/bin/env python3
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

    # Continue only if already running inside this script's dedicated venv
    if Path(sys.prefix).resolve() == VENV_DIR.resolve():
        return

    # If the venv does not exist, build it and install requirements
    if not VENV_PY.exists():
        print_focal("Bootstrapping Python Virtual Environment")
        try:
            print_sub(f"Creating isolated environment at: {VENV_DIR}")
            _ = subprocess.run([sys.executable, "-m", "venv", str(VENV_DIR)], check=True, capture_output=True)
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

    # os.execv replaces the current process in memory with the venv process.
    # This prevents duplicate processes and eliminates messy tracebacks on Ctrl+C.
    try:
        os.execv(str(VENV_PY), [str(VENV_PY), *sys.argv])
    except OSError as e:
        print_err(f"Failed to execute into virtual environment: {e}")
        sys.exit(1)


bootstrap_script()


# =====================================================================
# 2. CONFIGURATION & IMPORTS (Rich Enabled)
# =====================================================================
import atexit
import getpass
import io
import re
import signal
import zipfile

import httpx
from rich.console import Console, Group
from rich.live import Live
from rich.panel import Panel
from rich.progress import (
    BarColumn,
    DownloadColumn,
    Progress,
    SpinnerColumn,
    TextColumn,
    TransferSpeedColumn,
)
from rich.prompt import Confirm
from rich.spinner import Spinner
from rich.status import Status
from rich.table import Table
from rich.text import Text
from rich.theme import Theme

CUSTOM_THEME = Theme(
    {
        "focal": "bold #7aa2f7",
        "sub": "bold cyan",
        "success": "bold green",
        "warning": "bold yellow",
        "error": "bold red",
        "accent": "italic magenta underline",
        "border": "bright_blue",
        "header": "bold cyan",
        "pkg": "bold magenta",
        "sno": "bold dim",
        "skip": "dim white",
        "spinner_text": "italic yellow",
    }
)

console = Console(theme=CUSTOM_THEME)
LOG_PATH = Path(f"/tmp/forge-deploy-{datetime.now(tz=UTC):%d-%m-%y_%H-%M-%S}.log")
STEP_COUNTER = 0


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


# Central package lists — modify here without touching the installation logic
OS_NAME = platform.freedesktop_os_release()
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
    # Terminals and apps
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

if OS_NAME.get("NAME", "").lower() == "omarchy":
    PACMAN_PACKAGES.extend(OMARCHY_SPECIFIC_PACKAGES)
    AUR_PACKAGES.extend(OMARCHY_AUR_PACKAGES)
else:
    PACMAN_PACKAGES.extend(CACHYOS_SPECIFIC_PACKAGES)
    AUR_PACKAGES.extend(CACHYOS_AUR_PACKAGES)

# note: Flatpak/Flathub requires full reverse-DNS app IDs (e.g. org.mozilla.firefox)
# instead of short names like "firefox", otherwise non-interactive installation fails.
FLATPAK_PACKAGES = ["com.github.tchx84.Flatseal"]

GLOBAL_SUDO_TICKET_PATH = "/etc/sudoers.d/99-forge-deploy"
STEP_DELAY = 0.7
OP_DELAY = 0.3
PASSWORD = ""


# =====================================================================
# 3. LOW-LEVEL HELPERS (Subprocess, File I/O, Sudo, Printing Summary)
# =====================================================================

CURRENT_STAGE = "General"
FAILED_ITEMS: list[tuple[str, str, str]] = []
WARNINGS: list[tuple[str, str]] = []
USER_NOTES: list[str] = []


def record_fail(item: str, reason: str = "Failed", details: str = "") -> None:
    FAILED_ITEMS.append((CURRENT_STAGE, item, reason))
    suffix = f" : {details}" if details else ""
    log(f"[FAIL] [{CURRENT_STAGE}] {item} -> {reason}{suffix}")


def record_warn(message: str) -> None:
    WARNINGS.append((CURRENT_STAGE, message))
    log(f"[WARN] [{CURRENT_STAGE}] {message}")


def record_note(message: str) -> None:
    if message not in USER_NOTES:
        USER_NOTES.append(message)


def print_summary() -> None:
    sections = []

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
        sections.append("")
        sections.append("[warning] Warnings[/warning]")
        for stage, msg in WARNINGS:
            sections.append(f"  [dim]({stage})[/dim] {msg}")

    if USER_NOTES:
        sections.append("")
        sections.append("[focal]Notes[/focal]")
        for msg in USER_NOTES:
            sections.append(f"  [sub]->[/sub] {msg}")

    sections.append("")
    sections.append(f"[dim]Log:[/dim] [accent]{LOG_PATH}[/accent]")

    console.print()
    console.print(
        Panel.fit(
            Group(*sections),
            title="[header]Summary[/header]",
            title_align="left",
            border_style="error" if FAILED_ITEMS else "dim",
            padding=(1, 2),
        )
    )


ANSI_ESCAPE_RE = re.compile(
    r"\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)"  # pyright: ignore[reportImplicitStringConcatenation]
    r"|\x1b\[[0-?]*[ -/]*[@-~]"
    r"|\x1b[\(\)][0-9A-Za-z]"
    r"|\x1b[@-Z\\-_]"
)


def clean_log_text(raw: str) -> str:
    # 1. Strip all ANSI color/cursor escape sequences
    text = ANSI_ESCAPE_RE.sub("", raw)

    # 2. Simulate terminal carriage returns (\r): keep only the final overwritten state of each line
    cleaned_lines = []
    for line in text.splitlines():
        if "\r" in line:
            parts = [p for p in line.split("\r") if p.strip()]
            line = parts[-1] if parts else ""
        cleaned_lines.append(line.rstrip())

    return "\n".join(cleaned_lines)


def log(content: str) -> None:
    if not content:
        return
    cleaned_log_output = clean_log_text(content)
    with open(LOG_PATH, "a", encoding="utf-8") as f:
        f.write(f"{cleaned_log_output.rstrip()}\n")


def run_cmd(cmd: list[str], cwd: Path | None = None, timeout_limit: int | None = None) -> bool:
    """Executes a command silently, captures combined output to log, and returns success."""
    log(f"$ {' '.join(cmd)}")

    clean_env = os.environ.copy()
    clean_env["NO_COLOR"] = "1"
    clean_env["TERM"] = "dumb"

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
    _ = tmp.write_text(f"Defaults:{getpass.getuser()} timestamp_type=global\n", encoding="utf-8")

    try:
        if _sudo_n(["visudo", "-cf", str(tmp)]):
            installed = _sudo_n(["install", "-m", "0440", "-o", "root", "-g", "root", str(tmp), GLOBAL_SUDO_TICKET_PATH])
            if installed:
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
    remove_sudo_ticket_proc = subprocess.run(
        ["sudo", "-n", "rm", "-f", GLOBAL_SUDO_TICKET_PATH],
        check=False,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    log(remove_sudo_ticket_proc.stdout)
    if remove_sudo_ticket_proc.returncode == 0:
        log(f"Removed global sudo ticket: {GLOBAL_SUDO_TICKET_PATH}")
    else:
        print_err(f"Failed to remove {GLOBAL_SUDO_TICKET_PATH}")
        record_warn(f"Leftover sudoers ticket at {GLOBAL_SUDO_TICKET_PATH} — remove manually.")


def setup_sudo() -> None:
    """Validates sudo upfront and runs a background thread to keep tickets refreshed."""
    global PASSWORD
    if not shutil.which("sudo"):
        print_err("sudo command not found.")
        sys.exit(1)

    PASSWORD = get_sudo_password()  # pyright: ignore[reportConstantRedefinition]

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
    return (
        subprocess.run(
            ["pgrep", "-x", proc_name],
            check=False,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
        ).returncode
        == 0
    )


# =====================================================================
# 4. UI FORMATTING HELPERS
# =====================================================================
def print_stage_header(text: str, icon: str = "") -> None:
    """Major step boundary styling with padding."""
    global STEP_COUNTER, CURRENT_STAGE
    if STEP_COUNTER >= 1:
        time.sleep(STEP_DELAY)
    STEP_COUNTER += 1  # pyright: ignore[reportConstantRedefinition]
    prefix = f"{icon} " if icon else ""
    CURRENT_STAGE = text  # pyright: ignore[reportConstantRedefinition]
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
    console.print(f" [dim]==> Log file created at: [accent]{LOG_PATH}[/accent][/dim]")


# =====================================================================
# 5. AUR HELPER ENGINE (Pure Functions)
# =====================================================================
def find_existing_aur_helper() -> str | None:
    """Returns the first detected AUR helper command available in PATH."""
    for helper in ("paru", "yay"):
        if shutil.which(helper):
            return helper
    return None


def bootstrap_aur_helper(helper: str = "yay") -> bool:
    """Clones, compiles via makepkg, and installs an AUR helper."""
    url = f"https://aur.archlinux.org/{helper}.git"
    clone_dir = Path(f"/tmp/{helper}")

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

            built_pkg_path = str(matches[0])
            if not run_cmd(["sudo", "-n", "pacman", "-U", "--noconfirm", built_pkg_path]):
                print_err(f"pacman -U failed to install {helper}.")
                record_fail(helper, "pacman -U failed", details=built_pkg_path)
                return False

        print_ok(f"{helper} bootstrapped and installed successfully.")
        return True
    finally:
        cleanup_dir(clone_dir)


def get_aur_install_command(helper: str, package: str) -> list[str]:
    """Provides non-interactive flags tailored to the specific AUR helper."""
    if helper == "yay":
        return [
            "yay",
            "-S",
            "--needed",
            "--noconfirm",
            "--answerdiff",
            "None",
            "--answerclean",
            "None",
            package,
        ]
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
def install_packages_with_table(packages: list[str], manager_type: str, aur_helper: str = "") -> bool:
    """Unified live table loop for Pacman, AUR, and Flatpak package installations."""
    table = Table(box=None, border_style="border", header_style="header", pad_edge=True)
    table.add_column("", justify="right", style="sno", width=6)
    table.add_column("Package Name", justify="left", style="pkg", min_width=22)
    table.add_column("Status", min_width=24)

    failed = []
    with Live(table, console=console, refresh_per_second=10):
        for idx, pkg in enumerate(packages, start=1):
            table.add_row(
                str(idx),
                pkg,
                Spinner("dots", text="[spinner_text]Checking...[/spinner_text]"),
            )
            time.sleep(0.12)

            if is_installed(pkg, manager_type):
                table.columns[2]._cells[-1] = "[skip]— Up to date[/skip]"  # pyright: ignore[reportPrivateUsage]
                continue

            table.columns[2]._cells[-1] = Spinner("arc", text="[spinner_text]Installing...[/spinner_text]")  # pyright: ignore[reportPrivateUsage]

            if manager_type == "pacman":
                cmd = ["sudo", "-n", "pacman", "-S", "--noconfirm", "--needed", pkg]
            elif manager_type == "flatpak":
                cmd = ["flatpak", "install", "--user", "--noninteractive", "--assumeyes", pkg]
            else:
                cmd = get_aur_install_command(aur_helper, pkg)

            if run_cmd(cmd):
                table.columns[2]._cells[-1] = "[success]✔ Installed[/success]"  # pyright: ignore[reportPrivateUsage]
            else:
                table.columns[2]._cells[-1] = "[error]✘ Failed[/error]"  # pyright: ignore[reportPrivateUsage]
                failed.append(pkg)  # pyright: ignore[reportUnknownMemberType]
                record_fail(pkg, f"{manager_type} install failed", details=" ".join(cmd))

    if len(failed) == 0:  # pyright: ignore[reportUnknownArgumentType]
        print()
        print_ok("All packages processed successfully.")
        return True
    else:
        print()
        print_err(f"Failed to install: {', '.join(failed)}")  # pyright: ignore[reportUnknownArgumentType]
        print_sub(f"Check execution log for details: {LOG_PATH}")
        return False


def _resolve_src(repo_dir: Path, raw: str) -> Path:
    """Resolves a relative repo path against repo_dir while leaving absolute paths untouched."""
    p = Path(raw).expanduser()
    return p if p.is_absolute() else repo_dir / p


def make_link(source: Path, dest: Path, sudo: bool = False) -> bool:
    source_path = str(source)
    dest_path = str(dest)
    dest_path_parents = str(Path(dest).parent)

    # Check if source exists first (ln still returns 0 for missing sources and creates a broken symlink)
    if not source.exists():
        record_fail(source.name, "missing source", details=f"{source} -> {dest}")
        return False

    if sudo and (Path(dest).exists() or Path(dest).is_symlink()):
        log(f"Target {dest} already exists; removing before symlinking.")
        if not run_cmd(["sudo", "-n", "rm", "-rf", dest_path]):
            record_fail(dest.name, "failed to replace target", details=dest_path)
            return False

    if sudo:
        if not Path(dest_path_parents).exists():
            if run_cmd(["sudo", "-n", "mkdir", "-p", dest_path_parents]):
                if not run_cmd(["sudo", "-n", "ln", "-sfnT", source_path, dest_path]):
                    record_fail(dest.name, "symlink failed", details=f"{source_path} -> {dest_path}")
                    return False
                return True
            else:
                record_fail(dest.name, "mkdir failed", details=dest_path_parents)
                return False

        if Path(dest_path_parents).exists():
            if not run_cmd(["sudo", "-n", "ln", "-sfnT", source_path, dest_path]):
                record_fail(dest.name, "symlink failed", details=f"{source_path} -> {dest_path}")
                return False
            return True

    if not sudo and (Path(dest_path).exists() or Path(dest_path).is_symlink()):
        log(f"Target {dest_path} already exists; removing before symlinking.")
        try:
            Path.unlink(Path(dest_path))
        except (IsADirectoryError, PermissionError):
            log(f"Target {dest_path} is a directory; removing with shutil.rmtree.")
            try:
                shutil.rmtree(dest_path)
            except Exception as e:  # noqa: BLE001
                record_fail(dest.name, "failed to remove existing dir", details=f"{dest_path}: {e}")
                return False
        except Exception as e:  # noqa: BLE001
            record_fail(dest.name, "failed to remove existing target", details=f"{dest_path}: {e}")
            return False

    Path(dest_path).parent.mkdir(exist_ok=True, parents=True)
    if not run_cmd(["ln", "-sfnT", source_path, dest_path]):
        record_fail(dest.name, "symlink failed", details=f"{source_path} -> {dest_path}")
        return False
    return True


# -- symlink UI helper -------------------------------------------------
def symlink(source: Path, dest: Path, sudo: bool = False) -> bool:
    dir_tag = " [dim](dir)[/dim]" if source.is_dir() else ""
    sudo_tag = " [warning](sudo)[/warning]" if sudo else ""

    source_path = str("~" / Path(source).relative_to(Path.home()) if Path(source).is_relative_to(Path.home()) else source)
    dest_path = str("~" / Path(dest).relative_to(Path.home()) if Path(dest).is_relative_to(Path.home()) else dest)

    table = Table(show_header=False, box=None, border_style=None, pad_edge=True)
    table.add_column("", header_style=None, footer_style=None, ratio=1)
    table.add_column("SOURCE", header_style=None, footer_style=None, ratio=0)
    table.add_column("", header_style=None, footer_style=None, ratio=1)
    table.add_column("DESTINATION", header_style=None, footer_style=None, ratio=0)

    if make_link(source, dest, sudo):
        table.add_row(source_path, "[bold blue]~>[/bold blue]", dest_path + sudo_tag + dir_tag, "[success][✔][/success]")
        console.print(table)
        time.sleep(OP_DELAY)
        return True
    else:
        table.add_row(source_path, "[bold blue]~>[/bold blue]", dest_path + sudo_tag + dir_tag, "[error][✘][/error]")
        console.print(table)
        time.sleep(OP_DELAY)
        return False


# -- copy file helper functions ----------------------------------------
def copy_file(source: Path, dest: Path, sudo: bool = False) -> bool:
    source_path = str(source)
    dest_path = str(dest)
    dest_path_parents = str(Path(dest).parent)

    if not source.exists():
        record_fail(source.name, "missing source", details=f"{source_path} -> {dest_path}")
        return False

    if sudo and (Path(dest).exists() or Path(dest).is_symlink()):
        log(f"Target {dest} already exists; removing before copying.")
        if not run_cmd(["sudo", "-n", "rm", "-rf", dest_path]):
            record_fail(dest.name, "failed to replace target", details=dest_path)
            return False

    if sudo:
        if not Path(dest_path_parents).exists():
            if run_cmd(["sudo", "-n", "mkdir", "-p", dest_path_parents]):
                if not run_cmd(["sudo", "-n", "cp", "-rfT", source_path, dest_path]):
                    record_fail(dest.name, "sudo copy failed", details=f"{source_path} -> {dest_path}")
                    return False
                return True
            else:
                record_fail(dest.name, "mkdir failed", details=dest_path_parents)
                return False

        if Path(dest_path_parents).exists():
            if not run_cmd(["sudo", "-n", "cp", "-rfT", source_path, dest_path]):
                record_fail(dest.name, "sudo copy failed", details=f"{source_path} -> {dest_path}")
                return False
            return True

    if Path(source_path).exists():
        if Path(dest_path).exists() or Path(dest_path).is_symlink():
            try:
                if Path(dest_path).is_file() or Path(dest_path).is_symlink():
                    Path(dest_path).unlink()
                else:
                    shutil.rmtree(dest_path)
            except (PermissionError, FileNotFoundError, OSError) as e:
                print_err(f"Failed to remove existing target: {dest_path}")
                record_fail(dest.name, "failed to remove existing target", details=f"{dest_path}: {e}")
                return False

        if Path(source_path).is_dir():
            try:
                shutil.copytree(source_path, dest_path, dirs_exist_ok=True)
            except (shutil.Error, PermissionError, FileNotFoundError, OSError) as e:
                record_fail(dest.name, "dir copy failed", details=f"{source_path} -> {dest_path}: {e}")
                return False

        if Path(source_path).is_file():
            try:
                Path(dest_path).parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(source_path, dest_path)
            except (shutil.Error, PermissionError, FileNotFoundError, OSError) as e:
                record_fail(dest.name, "file copy failed", details=f"{source_path} -> {dest_path}: {e}")
                return False

    return True


# -- copy files and folders section UI helper --------------------------
def copy(source: Path, dest: Path, sudo: bool = False) -> bool:
    dir_tag = " [dim](dir)[/dim]" if source.is_dir() else ""
    sudo_tag = " [warning](sudo)[/warning]" if sudo else ""

    source_path = str("~" / Path(source).relative_to(Path.home()) if Path(source).is_relative_to(Path.home()) else source)
    dest_path = str("~" / Path(dest).relative_to(Path.home()) if Path(dest).is_relative_to(Path.home()) else dest)

    table = Table(show_header=False, box=None, border_style=None, pad_edge=True)
    table.add_column("", header_style=None, footer_style=None, ratio=1)
    table.add_column("SOURCE", header_style=None, footer_style=None, ratio=0)
    table.add_column("", header_style=None, footer_style=None, ratio=1)
    table.add_column("DESTINATION", header_style=None, footer_style=None, ratio=0)

    if copy_file(source, dest, sudo):
        table.add_row(source_path, "[bold blue]~>[/bold blue]", dest_path + sudo_tag + dir_tag, "[success][✔][/success]")
        console.print(table)
        time.sleep(OP_DELAY)
        return True
    else:
        table.add_row(source_path, "[bold blue]~>[/bold blue]", dest_path + sudo_tag + dir_tag, "[error][✘][/error]")
        console.print(table)
        time.sleep(OP_DELAY)
        return False


# -- systemd service step helpers --------------------------------------
def is_service_enabled(service: str, user: bool = False) -> bool:
    return run_cmd(["systemctl", "is-enabled", service]) if not user else run_cmd(["systemctl", "is-enabled", "--user", service])


def enable_systemd_service(service: str, user: bool = False) -> bool:
    if is_service_enabled(service, user):
        return True

    if not user:
        return run_cmd(["sudo", "-n", "systemctl", "enable", service])

    return run_cmd(["systemctl", "enable", "--user", service])


def disable_systemd_service(service: str, user: bool = False) -> bool:
    if not is_service_enabled(service, user):
        return True

    if not user:
        return run_cmd(["sudo", "-n", "systemctl", "disable", service])

    return run_cmd(["systemctl", "disable", "--user", service])


def reboot_prompt_helper() -> bool:
    if not shutil.which("gum"):
        if Confirm.ask("[bold green]Would you like to reboot now?[/bold green]", default=False, console=console):
            log("User chose to reboot now.")
            return True
        log("User chose not to reboot now.")
        return False

    gum_flags = [
        "--timeout=5s",
        "--default=false",
        "--prompt.foreground=#ff79c6",
        "--selected.foreground=#282a36",
        "--selected.background=#ff79c6",
        "--unselected.foreground=#f8f8f2",
        "--unselected.background=#44475a",
        "--padding=0 1",
    ]

    proc = subprocess.run(
        ["gum", "confirm", "Reboot now?", *gum_flags],
        check=False,
        text=True,
    )
    if proc.returncode != 0:
        log("User chose not to reboot now.")
        return False

    log("User chose to reboot now.")
    return True


# =====================================================================
# 8. WORKFLOW STEPS
# =====================================================================


# -- system update -----------------------------------------------------
def step_system_update() -> bool:
    print_stage_header("Full System Update", "󰚰 ")
    PACMAN_LOCK_PATH = Path("/var/lib/pacman/db.lck")

    if is_process_running("omarchy-update"):
        print_err("Another instance of omarchy-update is already running.")
        record_fail("omarchy-update", "already running")
        sys.exit(1)

    if any(is_process_running(p) for p in ("paru", "yay", "pacman")):
        print_err("Another instance of pacman or an AUR helper is already running.")
        record_fail("pacman/aur", "package manager lock active")
        sys.exit(1)

    if PACMAN_LOCK_PATH.exists():
        record_warn("Removed stale /var/lib/pacman/db.lck lockfile.")
        if not run_cmd(["sudo", "-n", "rm", "-f", str(PACMAN_LOCK_PATH)]):
            print_err("Failed to remove stale pacman lockfile (db.lck).")
            record_fail("db.lck", "failed to remove stale lock", details=str(PACMAN_LOCK_PATH))
            sys.exit(1)

    with console.status("Updating system..."):
        if OS_NAME.get("NAME", "").lower() == "omarchy":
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


# -- initial system validation -----------------------------------------
def step_system_validation() -> bool:
    print_stage_header("System Validation", icon="")
    print_focal("Verifying base build dependencies...")

    missing_deps = []
    table = Table(show_header=False, box=None)
    table.add_column("dependencies", ratio=1)
    table.add_column("status", justify="right", width=12)

    with Live(table, refresh_per_second=12, console=console):
        for dep in SYSTEM_DEPS:
            if is_installed(dep):
                table.add_row(f"  [bold blue]->[/bold blue] checking :: {dep}", "[[success]✔[/success]]")
            else:
                missing_deps.append(dep)
                table.add_row(f"  [bold blue]->[/bold blue] checking :: {dep}", "[[error]✘[/error]]")

    if not missing_deps:
        print()
        print_ok("All base build dependencies are satisfied.")
        return True

    print_warn(f"Missing dependencies: {', '.join(missing_deps)}")
    record_warn(f"Installed missing base dependencies: {', '.join(missing_deps)}")

    print_focal("Installing missing system packages...")
    for dep in missing_deps:
        if run_cmd(["sudo", "-n", "pacman", "-S", "--noconfirm", "--needed", dep]):
            print_ok(f"{dep} installed.")
        else:
            print_err(f"Critical base dependency '{dep}' failed to install.")
            print_sub(f"Check execution log for details: {LOG_PATH}")
            record_fail(dep, "critical base dependency failed")
            sys.exit(1)

    return True


# -- install pacman packages -------------------------------------------
def step_install_pacman_packages() -> bool:
    print_stage_header("Pacman Package Installation", icon="󰏔")
    print_focal("Installing official repository packages...")
    return install_packages_with_table(PACMAN_PACKAGES, manager_type="pacman")


# -- install rust stable toolchain -------------------------------------
def step_setup_rust() -> bool:
    def install_rustup_pacman() -> bool:
        return run_cmd(["sudo", "-n", "pacman", "-S", "--noconfirm", "--needed", "rustup"])

    print_stage_header("Setup Rust Toolchain", "󱘗")

    if not run_cmd(["pacman", "-Q", "rustup"]):
        print_warn("rustup is not installed.")
        print_focal("Installing rustup via pacman...")
        if not install_rustup_pacman():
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

    def remove_broken_rust_install() -> bool:
        if not run_cmd(["rustup", "toolchain", "uninstall", "stable"]):
            print_err("Failed to remove broken Rust toolchain installation.")
            return False
        return True

    if not run_cmd(["rustup", "run", "stable", "rustc", "--version"]):
        record_warn("Initial rustup verification failed; attempting clean reinstall.")
        print_err("Rust toolchain verification failed.")
        print_focal("Reinstalling Rust stable toolchain...")
        if not remove_broken_rust_install():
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


# -- install aur packages ----------------------------------------------
def step_install_aur_packages() -> bool:
    print_stage_header("AUR Package Installation", icon="")

    active_helper = find_existing_aur_helper()
    if not active_helper:
        print_warn("No AUR helper found in PATH.")
        print_focal("Attempting to bootstrap yay...")
        if bootstrap_aur_helper(helper="yay"):
            active_helper = "yay"
        else:
            print_warn("yay bootstrap failed. Falling back to paru...")
            record_warn("yay bootstrap failed; fell back to paru.")
            if bootstrap_aur_helper(helper="paru"):
                active_helper = "paru"

    if not active_helper:
        print_err("Failed to install an AUR helper. Skipping AUR packages.")
        record_fail("aur-helper", "could not install yay or paru")
        return False

    print_ok(f"Active AUR helper: {active_helper}")
    print_focal(f"Installing AUR packages using {active_helper}...")
    return install_packages_with_table(AUR_PACKAGES, manager_type="aur", aur_helper=active_helper)


# -- setup and install flatpak packages --------------------------------
def step_install_flatpak_packages() -> bool:
    if len(FLATPAK_PACKAGES) <= 0:
        log("No Flatpak packages configured; skipping.")
        return True
    print_stage_header("Install Flatpak Packages", "  ")

    if not run_cmd(["pacman", "-Q", "flatpak"]):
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
    return install_packages_with_table([*FLATPAK_PACKAGES], manager_type="flatpak")


# -- create symlinks for required files and folders --------------------
def step_symlink() -> bool:
    print_stage_header("Symlink Files and Folders", icon="")
    repo_dir = Path(__file__).resolve().parent

    # NOTE: Uses ln -T, so include the final file/folder name in the destination path.
    user_links = {
        # Shell
        "payload/shell/zsh/zshrc": "~/.zshrc",
        "payload/shell/zsh/zsh_plugins.txt": "~/.zsh_plugins.txt",
        "payload/shell/zsh/completions": "~/.zsh/completions",
        "payload/shell/bash/bashrc": "~/.bashrc",
        "payload/shell/fish": "~/.config/fish",
        "payload/shell/starship.toml": "~/.config/starship.toml",
        # Terminals
        "payload/terminals/ghostty/config.ghostty": "~/.config/ghostty/config.ghostty",
        "payload/terminals/kitty/kitty.conf": "~/.config/kitty/kitty.conf",
        # Editors
        "payload/editors/nvim": "~/.config/nvim",
        "payload/editors/zed/keymap.json": "~/.config/zed/keymap.json",
        "payload/editors/zed/settings.json": "~/.config/zed/settings.json",
        # Desktop & scripts
        "payload/desktop/hypr": "~/.config/hypr",
        "payload/desktop/uwsm/env": "~/.config/uwsm/env",
        "payload/desktop/fastfetch": "~/.config/fastfetch",
        "payload/scripts": "~/.config/custom-scripts",
        # Package manager
        "payload/system/paru/paru.conf": "~/.config/paru/paru.conf",
        # Pictures
        "payload/pictures/wallpapers": "~/Pictures/wallpapers",
    }

    sudo_links = {
        "payload/terminals/kmscon/kmscon.conf": "/etc/kmscon/kmscon.conf",
        "payload/system/keyd/default.conf": "/etc/keyd/default.conf",
        "payload/system/libinput/local-overrides.quirks": "/etc/libinput/local-overrides.quirks",
        "/usr/lib/systemd/system/kmsconvt@.service": "/etc/systemd/system/autovt@.service",
    }

    # Build a full list before calling all() so a single failure does not short-circuit remaining links
    results = [
        *[symlink(_resolve_src(repo_dir, src), Path(dst).expanduser()) for src, dst in user_links.items()],
        *[symlink(_resolve_src(repo_dir, src), Path(dst).expanduser(), sudo=True) for src, dst in sudo_links.items()],
    ]

    # Quick-access links for removable drives & Trash
    media_dir = Path(f"/run/media/{getpass.getuser()}")
    if media_dir.is_dir():
        results.append(symlink(media_dir, Path("~/Drives").expanduser()))

    trash_files = Path("~/.local/share/Trash/files").expanduser()
    trash_files.mkdir(parents=True, exist_ok=True)
    results.append(symlink(trash_files, Path("~/Trash").expanduser()))

    return all(results)


# -- copy files and folders to appropriate locations -------------------
def step_copy_files() -> bool:
    print_stage_header("Copy Files and Folders", icon="󰆏")
    repo_dir = Path(__file__).resolve().parent

    # NOTE: Uses cp -T, so include the final file/folder name in the destination path.
    user_copies = {
        "payload/apps/brave/brave-origin-flags.conf": "~/.config/brave-origin-flags.conf",
    }

    sudo_copies: dict[str, str] = {}

    results = [
        *[copy(_resolve_src(repo_dir, src), Path(dst).expanduser()) for src, dst in user_copies.items()],
        *[copy(_resolve_src(repo_dir, src), Path(dst).expanduser(), sudo=True) for src, dst in sudo_copies.items()],
    ]

    return all(results)


# -- handle systemd services -------------------------------------------
def step_systemd_services() -> bool:
    print_stage_header("Systemd Services", icon="")

    user_services: list[str] = []
    if OS_NAME.get("NAME", "").lower() != "omarchy":
        user_services.append("hyprpolkitagent.service")

    # sddm is managed in step_setup_sddm so competing greeters are disabled first.
    # kmsconvt@tty3 avoids conflicting with SDDM on tty1/tty2.
    sys_services = [
        "keyd.service",
        "udisks2.service",
        "kmsconvt@tty3.service",
    ]

    if is_service_enabled("getty@tty3.service") and not disable_systemd_service("getty@tty3.service"):
        record_warn("Failed to disable getty@tty3.service before enabling kmscon.")

    failed_services = []
    newly_enabled = []

    table = Table(show_header=False, box=None, border_style=None, pad_edge=True)
    table.add_column("SERVICE", header_style=None, footer_style=None, ratio=0)
    table.add_column("", header_style=None, footer_style=None, ratio=1)
    table.add_column("STATUS", header_style=None, footer_style=None, ratio=0)
    table.add_column("", header_style=None, footer_style=None, ratio=1)

    all_services = [(service, True) for service in user_services] + [(service, False) for service in sys_services]

    print_focal("Enabling systemd services...")
    with Live(table, console=console, refresh_per_second=10):
        for service, user in all_services:
            scope_tag = "[bold blue](user)[/bold blue]" if user else "[warning](sudo)[/warning]"
            time.sleep(OP_DELAY)
            if is_service_enabled(service, user):
                table.add_row(f"[bold blue]->[/bold blue] {service}", "::", "[skip]— Already enabled[/skip]", scope_tag)
            elif enable_systemd_service(service, user):
                table.add_row(f"[bold blue]->[/bold blue] {service}", "::", "[success]✔ Enabled[/success]", scope_tag)
                newly_enabled.append(service)
            else:
                table.add_row(f"[bold blue]->[/bold blue] {service}", "::", "[error]✘ Failed[/error]", scope_tag)
                failed_services.append(service)
                record_fail(service, "systemctl enable failed", details="user" if user else "system")

    if newly_enabled:
        record_note(f"Enabled systemd services ({', '.join(newly_enabled)}) — reboot to start them.")

    if len(failed_services) != 0:
        print()
        print_err(f"Failed to enable the following services: {', '.join(failed_services)}")
        return False

    return True


# -- setup and configure shells: zsh, bash, fish -----------------------
def step_setup_shell() -> bool:
    print_stage_header("Setup Shell", icon="")

    user = getpass.getuser()
    shells = ["zsh", "fish", "bash"]
    missing_deps = []

    table = Table(show_header=False, box=None)
    table.add_column("SHELL", ratio=1)
    table.add_column("STATUS", justify="right", width=12)

    print_focal("Verifying required shells...")
    with Live(table, refresh_per_second=12, console=console):
        for shell in shells:
            if is_installed(shell):
                table.add_row(f"  [bold blue]->[/bold blue] checking :: {shell}", "[[success]✔[/success]]")
            else:
                missing_deps.append(shell)
                table.add_row(f"  [bold blue]->[/bold blue] checking :: {shell}", "[[error]✘[/error]]")

    if len(missing_deps) == 0:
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

    # Resolve zsh path after installation so fresh installs get the actual binary path
    default_shell = shutil.which("zsh")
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


# -- install fonts -----------------------------------------------------
def step_install_fonts() -> bool:
    print_stage_header("Install Fonts", icon="")

    font_list = {
        "FiraCode": "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.zip",
        "SourceCode-Pro": "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/SourceCodePro.zip",
        "ZedMono": "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/ZedMono.zip",
    }

    failed = []
    installed_any = False

    progress = Progress(
        TextColumn("  "),
        SpinnerColumn(style="cyan"),
        TextColumn("[spinner_text]{task.fields[name]:<16}[/spinner_text]"),
        BarColumn(bar_width=32, complete_style="cyan", finished_style="success"),
        DownloadColumn(),
        TransferSpeedColumn(),
        console=console,
        transient=True,
    )

    def _print_font_row(font_name: str, status_markup: str) -> None:
        row_table = Table(show_header=False, box=None)
        row_table.add_column("font", width=36)
        row_table.add_column("status", justify="left", width=26)
        row_table.add_row(f"  [bold blue]->[/bold blue] install :: {font_name}", status_markup)
        progress.console.print(row_table)

    print_focal("Installing Nerd Fonts...")
    with (
        httpx.Client(follow_redirects=True, timeout=30.0) as client,
        progress,
    ):
        for font_name, font_url in font_list.items():
            font_dir = Path.home() / ".local" / "share" / "fonts" / font_name

            if font_dir.is_dir() and (any(font_dir.glob("*.ttf")) or any(font_dir.glob("*.otf"))):
                log(f"[{font_name}] Already installed in {font_dir}; skipping download.")
                _print_font_row(font_name, "[skip]— Up to date[/skip]")
                continue

            font_dir.mkdir(parents=True, exist_ok=True)
            log(f"[{font_name}] Target directory ready: {font_dir}")
            log(f"[{font_name}] Requesting URL: {font_url}")

            task_id = progress.add_task("download", name=font_name, total=None)
            buf = io.BytesIO()

            try:
                with client.stream("GET", font_url) as resp:
                    log(f"[{font_name}] Response: {resp.status_code} {resp.reason_phrase} ({resp.http_version}, resolved URL: {resp.url})")
                    resp.raise_for_status()

                    total_size = int(resp.headers.get("content-length", 0))
                    content_type = resp.headers.get("content-type", "unknown")
                    log(f"[{font_name}] Content-Type: {content_type} | Content-Length: {total_size} bytes")

                    if total_size:
                        progress.update(task_id, total=total_size)

                    for chunk in resp.iter_bytes(chunk_size=16384):
                        buf.write(chunk)
                        progress.update(task_id, completed=resp.num_bytes_downloaded)

                    log(f"[{font_name}] Stream finished: {resp.num_bytes_downloaded} bytes downloaded into memory.")

                buf.seek(0)
                extracted_files = []
                with zipfile.ZipFile(buf) as zf:
                    log(f"[{font_name}] Archive opened ({len(zf.namelist())} total entries).")
                    for file in zf.namelist():
                        if file.endswith((".ttf", ".otf")) and not file.startswith("__MACOSX/"):
                            out_name = Path(file).name
                            (font_dir / out_name).write_bytes(zf.read(file))
                            extracted_files.append(out_name)

                if not extracted_files:
                    record_warn(f"{font_name}: archive contained 0 .ttf/.otf font files.")
                else:
                    installed_any = True
                log(f"[{font_name}] Extracted {len(extracted_files)} font files into {font_dir}.")
                progress.remove_task(task_id)
                _print_font_row(font_name, "[[success]✔[/success]]")

            except httpx.HTTPStatusError as e:
                failed.append(font_name)
                progress.remove_task(task_id)
                record_fail(font_name, f"HTTP {e.response.status_code}", details=str(e))
                _print_font_row(font_name, f"[[error]✘[/error]] [dim](HTTP {e.response.status_code})[/dim]")

            except httpx.RequestError as e:
                failed.append(font_name)
                progress.remove_task(task_id)
                record_fail(font_name, "network error", details=f"{type(e).__name__}: {e}")
                _print_font_row(font_name, "[[error]✘[/error]] [dim](network error)[/dim]")

            except zipfile.BadZipFile as e:
                failed.append(font_name)
                progress.remove_task(task_id)
                record_fail(font_name, "invalid zip", details=str(e))
                _print_font_row(font_name, "[[error]✘[/error]] [dim](invalid zip)[/dim]")

    if not failed:
        print()
        print_ok("All required fonts processed successfully.")

    if installed_any:
        with Status("Refreshing font cache...", console=console):
            if run_cmd(["fc-cache", "-fv"]):
                print_ok("Font cache rebuilt successfully.")
            else:
                failed.append("fc-cache")
                record_fail("fc-cache", "font cache rebuild failed")
                print_err("Font cache rebuild failed.")

    return len(failed) == 0


# -- setup SDDM display manager & theme --------------------------------
def step_setup_sddm() -> bool:
    print_stage_header("Setup SDDM Theme", icon="")
    print_focal("Configuring SDDM login greeter...")

    if not is_installed("sddm"):
        print_err("SDDM is not installed; skipping greeter switch to avoid disabling the current display manager.")
        record_fail("sddm", "package not installed")
        return False

    known_greeters = [
        "gdm.service",
        "lightdm.service",
        "greetd.service",
        "ly.service",
        "lemurs.service",
        "lxdm.service",
        "plasmalogin.service",
    ]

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

    # Clone SDDM themes repository
    sddm_theme_url = "https://github.com/rd6260/sddm-themes.git"
    theme_name = "CBRPNK"
    clone_path = Path.home() / "git-repos"
    repo_dir = clone_path / "sddm-themes"

    clone_path.mkdir(parents=True, exist_ok=True)
    cleanup_dir(repo_dir)

    with Status(f"Cloning SDDM themes repository from [accent]{sddm_theme_url}[/accent]...", console=console):
        if not run_cmd(["git", "clone", "--depth", "1", sddm_theme_url, str(repo_dir)]):
            print_err(f"Failed to clone {sddm_theme_url}.")
            record_fail("sddm-themes", "git clone failed", details=sddm_theme_url)
            return False

    print_ok(f"Cloned SDDM themes repository into {repo_dir}.")

    # Install the theme using the repo's install.sh
    with Status(f"Installing SDDM theme: [accent]{theme_name}[/accent]...", console=console):
        if not run_cmd(["bash", "install.sh", theme_name], cwd=repo_dir):
            print_err(f"Failed to install SDDM theme '{theme_name}'.")
            record_fail(theme_name, "install.sh failed", details=str(repo_dir / "install.sh"))
            return False

    print_ok(f"Applied SDDM theme: {theme_name}")
    record_note(f"SDDM theme '{theme_name}' applied — reboot to see the updated login greeter.")
    return True


# -- setup and configure VM (installs VM components only, no OS images) --
def step_setup_vm() -> bool:
    print_stage_header("Setup Virtual Machine", icon="")

    # Detect CPU virtualization support from the flags line of /proc/cpuinfo
    cpuinfo_text = Path("/proc/cpuinfo").read_text(encoding="utf-8", errors="ignore")
    flags_match = re.search(r"^flags\s*:(.*)$", cpuinfo_text, re.MULTILINE)
    cpu_flags = flags_match.group(1).split() if flags_match else []
    if "vmx" in cpu_flags:
        kvm_arch_mod = "kvm_intel"
    elif "svm" in cpu_flags:
        kvm_arch_mod = "kvm_amd"
    else:
        print_err("CPU virtualization extensions (VT-x / AMD-V) not detected.")
        record_fail("/dev/kvm", "CPU lacks VT-x/AMD-V or disabled in BIOS")
        return False

    VM_PACKAGES = [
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

    # Pre-handle legacy iptables -> iptables-nft conflict so pacman --noconfirm doesn't abort
    if is_installed("iptables") and not is_installed("iptables-nft"):
        log("Legacy iptables detected; replacing with iptables-nft via pacman --ask 4.")
        if not run_cmd(["sudo", "-n", "pacman", "-S", "--noconfirm", "--ask", "4", "iptables-nft"]):
            record_warn("Could not automatically replace legacy iptables with iptables-nft.")

    # 1. Install VM packages
    print_focal("Installing required Virtual Machine packages...")
    install_packages_with_table(VM_PACKAGES, manager_type="pacman")

    if not (is_installed("libvirt") and is_installed("qemu-desktop") and is_installed("virt-manager")):
        print_err("Core VM packages (libvirt / qemu-desktop / virt-manager) failed to install.")
        return False

    # Helper to safely write root-owned config files via /tmp + install
    def _write_root_conf(dest: Path, content: str) -> bool:
        tmp = Path(f"/tmp/{dest.name}")
        tmp.write_text(content, encoding="utf-8")
        ok = run_cmd(["sudo", "-n", "install", "-m", "0644", "-o", "root", "-g", "root", str(tmp), str(dest)])
        tmp.unlink(missing_ok=True)
        return ok

    # 2. Persist nested virtualization option before loading modules
    print_focal("Configuring KVM kernel modules...")
    nested_conf = Path("/etc/modprobe.d/kvm-nested.conf")
    if not nested_conf.exists():
        if _write_root_conf(nested_conf, f"options {kvm_arch_mod} nested=1\n"):
            print_ok(f"Enabled nested virtualization in {nested_conf}.")
        else:
            record_warn(f"Failed to write {nested_conf}; nested VMs will stay disabled.")

    # 3. Persist module auto-loading across reboots
    modload_conf = Path("/etc/modules-load.d/kvm.conf")
    if not modload_conf.exists():
        if _write_root_conf(modload_conf, f"kvm\n{kvm_arch_mod}\n"):
            print_ok(f"Configured boot module loading in {modload_conf}.")
        else:
            record_warn(f"Failed to write {modload_conf}.")

    # 4. Verify /dev/kvm is active (load modules if missing)
    if not Path("/dev/kvm").exists():
        run_cmd(["sudo", "-n", "modprobe", "kvm"])
        run_cmd(["sudo", "-n", "modprobe", kvm_arch_mod])

    if not Path("/dev/kvm").exists():
        print_err("/dev/kvm is still unavailable — verify VT-x / SVM is enabled in BIOS.")
        record_fail("/dev/kvm", "device node missing — enable virtualization in BIOS")
        return False
    print_ok("/dev/kvm device node is active.")

    # 5. Disable Btrfs Copy-on-Write on VM disk directory
    print_focal("Configuring VM storage directory...")
    images_dir = Path("/var/lib/libvirt/images")
    if not run_cmd(["sudo", "-n", "mkdir", "-p", str(images_dir)]):
        print_err(f"Failed to create {images_dir}.")
        record_fail(str(images_dir), "mkdir failed")
        return False

    fs_proc = subprocess.run(["stat", "-f", "-c", "%T", str(images_dir)], capture_output=True, text=True, check=False)
    if fs_proc.stdout.strip().lower() == "btrfs":
        if run_cmd(["sudo", "-n", "chattr", "+C", str(images_dir)]):
            print_ok(f"Disabled Btrfs CoW on {images_dir}.")
        else:
            record_warn(f"Failed to set chattr +C on {images_dir}; disk I/O may be slower on Btrfs.")

    # 6. Add current user to libvirt group
    print_focal("Configuring libvirt permissions & sockets...")
    user = getpass.getuser()
    groups_proc = subprocess.run(["id", "-nG", user], capture_output=True, text=True, check=False)
    if "libvirt" not in groups_proc.stdout.split():
        if run_cmd(["sudo", "-n", "usermod", "-aG", "libvirt", user]):
            print_ok(f"Added {user} to the libvirt group.")
            record_note(f"Added {user} to 'libvirt' group — log out and back in before opening virt-manager.")
        else:
            print_err(f"Failed to add {user} to the libvirt group.")
            record_fail("libvirt-group", f"usermod failed for {user}")
            return False
    else:
        print_sub(f"{user} is already in the libvirt group.")

    # 7. Enable socket activation for libvirtd & virtlogd
    for sock in ("libvirtd.socket", "virtlogd.socket"):
        if run_cmd(["sudo", "-n", "systemctl", "enable", "--now", sock]):
            print_ok(f"Enabled {sock}.")
        else:
            print_err(f"Failed to enable {sock}.")
            record_fail(sock, "systemctl enable --now failed")
            return False

    # 8. Enable and start default NAT virtual network
    print_focal("Configuring default NAT virtual network...")
    if not run_cmd(["sudo", "-n", "virsh", "net-autostart", "default"]):
        record_warn("Failed to set default libvirt network to autostart.")

    active_nets = subprocess.run(["sudo", "-n", "virsh", "net-list", "--name"], capture_output=True, text=True, check=False)
    if "default" in active_nets.stdout.splitlines():
        print_sub("Default NAT network is already active.")
    else:
        net_start = subprocess.run(
            ["sudo", "-n", "virsh", "net-start", "default"],
            capture_output=True,
            text=True,
            check=False,
        )
        log(f"$ sudo -n virsh net-start default\n{net_start.stdout}{net_start.stderr}")
        if net_start.returncode == 0:
            print_ok("Started default NAT network.")
        elif "already in use" in net_start.stderr.lower():
            print_warn("Skipped starting default NAT network (192.168.122.0/24 already in use by host interface).")
            record_warn("libvirt default NAT subnet collided with active interface (expected inside nested VMs).")
        else:
            print_err("Failed to start default libvirt NAT network.")
            record_fail("virsh-default-net", "failed to start default NAT network")
            return False

    print_ok("Virtual machine environment configured successfully.")
    return True


# -- post setup configurations -----------------------------------------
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
        # Turn terminal-close / kill into a normal exit so atexit cleanup runs.
        signal.signal(signal.SIGTERM, lambda signum, _frame: sys.exit(128 + signum))
        signal.signal(signal.SIGHUP, lambda signum, _frame: sys.exit(128 + signum))
        LOG_PATH.touch()

        setup_sudo()
        print_banner()

        # Main steps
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
        else:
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
