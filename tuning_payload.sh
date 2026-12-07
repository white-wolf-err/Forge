#!/usr/bin/env bash
set -euo pipefail

# Locate Forge's payload/ directory whether run from ~/ or ~/Forge/
if [[ -d "$PWD/payload" ]]; then
    FORGE_ROOT="$PWD"
elif [[ -d "$PWD/Forge/payload" ]]; then
    FORGE_ROOT="$PWD/Forge"
elif [[ -d "$HOME/Forge/payload" ]]; then
    FORGE_ROOT="$HOME/Forge"
else
    echo "Error: Could not find Forge/payload from '$PWD' or '$HOME/Forge'." >&2
    exit 1
fi

BASE="$FORGE_ROOT/payload/system/tuning"
echo "==> Populating tuning payloads under: $BASE"

write_file() {
    local rel="$1"
    local mode="$2"
    local dest="$BASE/$rel"
    mkdir -p "$(dirname "$dest")"
    cat >"$dest"
    chmod "$mode" "$dest"
    printf '  [✔] %-42s (%s)\n' "$rel" "$mode"
}

# ── power (PWR-12) ─────────────────────────────────────────────────────
write_file "power/85-power-policy.rules" 0644 <<'EOF'
SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="Mains", ACTION=="change", RUN+="/usr/bin/systemd-run --no-block --collect --service-type=oneshot /usr/local/bin/power-policy-apply udev"
SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="Battery", ACTION=="change", RUN+="/usr/bin/systemd-run --no-block --collect --service-type=oneshot /usr/local/bin/power-policy-apply battery"
EOF

write_file "power/power-policy-boot.service" 0644 <<'EOF'
[Unit]
Description=Synchronize AC/battery power policy after power-profiles-daemon startup
After=dbus.service power-profiles-daemon.service tuned-ppd.service
Wants=power-profiles-daemon.service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/power-policy-apply boot

[Install]
WantedBy=multi-user.target
EOF

write_file "power/power-policy-apply" 0755 <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
MODE="${1:-udev}"
CONF="/etc/power-policy.conf"
STATE_DIR="/run/power-policy"
LAST_AC_FILE="$STATE_DIR/last-ac"
LOW_NOTIFIED_FILE="$STATE_DIR/low-notified"
AC_PROFILE="balanced"
BATTERY_PROFILE="power-saver"
LOW_BATTERY_PCT="20"
WIFI_BATTERY_POWERSAVE="2"
[[ -r "$CONF" ]] && source "$CONF"
mkdir -p "$STATE_DIR"
exec 9>"$STATE_DIR/lock"
flock -x 9

is_ac_online() {
  local ps
  for ps in /sys/class/power_supply/*; do
    [[ -r "$ps/type" && -r "$ps/online" ]] || continue
    [[ "$(<"$ps/type")" == "Mains" && "$(<"$ps/online")" == "1" ]] && return 0
  done
  return 1
}

read_battery_state() {
  local ps cap status max_cap=-1 discharging=0 found=0
  for ps in /sys/class/power_supply/*; do
    [[ -r "$ps/type" && -r "$ps/capacity" ]] || continue
    [[ "$(<"$ps/type")" == "Battery" ]] || continue
    cap="$(<"$ps/capacity")"
    [[ "$cap" =~ ^[0-9]+$ ]] || continue
    found=1
    [[ "$cap" -gt "$max_cap" ]] && max_cap="$cap"
    if [[ -r "$ps/status" ]]; then
      status="$(<"$ps/status")"
      [[ "$status" == "Discharging" ]] && discharging=1
    fi
  done
  if [[ "$found" -eq 0 ]]; then echo "100 0"; else echo "$max_cap $discharging"; fi
}

wait_for_ppd() {
  local i
  command -v powerprofilesctl >/dev/null 2>&1 || return 1
  for i in $(seq 1 20); do
    powerprofilesctl get >/dev/null 2>&1 && return 0
    sleep 0.25
  done
  return 1
}

ppd_unit_configured() {
  systemctl is-active --quiet power-profiles-daemon.service tuned-ppd.service 2>/dev/null ||
    systemctl is-enabled --quiet power-profiles-daemon.service tuned-ppd.service 2>/dev/null
}

apply_sysfs_fallback() {
  local target="$1" pp_choices="" pp_target="" epp_avail="" epp_target="" wrote=0 pol
  if [[ -r /sys/firmware/acpi/platform_profile_choices && -w /sys/firmware/acpi/platform_profile ]]; then
    pp_choices=" $(< /sys/firmware/acpi/platform_profile_choices) "
    case "$target" in
      power-saver|quiet)
        if [[ "$pp_choices" == *" low-power "* ]]; then pp_target="low-power"
        elif [[ "$pp_choices" == *" quiet "* ]]; then pp_target="quiet"
        fi ;;
      balanced) [[ "$pp_choices" == *" balanced "* ]] && pp_target="balanced" ;;
      performance) [[ "$pp_choices" == *" performance "* ]] && pp_target="performance" ;;
    esac
    if [[ -n "$pp_target" ]]; then
      printf '%s\n' "$pp_target" >/sys/firmware/acpi/platform_profile || { echo "power-policy-apply: failed writing platform_profile=$pp_target" >&2; return 1; }
      wrote=1
    fi
  fi
  if [[ -r /sys/devices/system/cpu/cpufreq/policy0/energy_performance_available_preferences ]]; then
    epp_avail=" $(< /sys/devices/system/cpu/cpufreq/policy0/energy_performance_available_preferences) "
    case "$target" in
      power-saver|quiet)
        if [[ "$epp_avail" == *" power "* ]]; then epp_target="power"
        elif [[ "$epp_avail" == *" balance_power "* ]]; then epp_target="balance_power"
        fi ;;
      balanced) [[ "$epp_avail" == *" balance_performance "* ]] && epp_target="balance_performance" ;;
      performance) [[ "$epp_avail" == *" performance "* ]] && epp_target="performance" ;;
    esac
    if [[ -n "$epp_target" ]]; then
      for pol in /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference; do
        [[ -w "$pol" ]] || continue
        printf '%s\n' "$epp_target" >"$pol" || { echo "power-policy-apply: failed writing EPP=$epp_target to $pol" >&2; return 1; }
        wrote=1
      done
    fi
  fi
  [[ "$wrote" -eq 1 ]] || { echo "power-policy-apply: neither PPD/tuned-ppd nor writable platform_profile/EPP fallback available for '$target'" >&2; return 1; }
  if command -v logger >/dev/null 2>&1; then
    logger -t power-policy-apply "PPD absent; applied sysfs fallback for target=$target (platform_profile=${pp_target:-none}, epp=${epp_target:-none})"
  fi
}

set_profile() {
  local target="$1" current=""
  if command -v powerprofilesctl >/dev/null 2>&1 && (powerprofilesctl get >/dev/null 2>&1 || ppd_unit_configured); then
    wait_for_ppd || { echo "power-policy-apply: PPD/tuned-ppd configured but D-Bus interface unavailable after timeout" >&2; return 1; }
    current="$(powerprofilesctl get)"
    if [[ "$current" != "$target" ]]; then
      powerprofilesctl set "$target" || { echo "power-policy-apply: powerprofilesctl set '$target' failed" >&2; return 1; }
    fi
    return 0
  fi
  apply_sysfs_fallback "$target"
}

sync_wifi_powersave() {
  local ac="$1" desired="off" iface has_wireless=0 rc=0 wdir
  [[ "$ac" == "0" && "$WIFI_BATTERY_POWERSAVE" == "3" ]] && desired="on"
  for wdir in /sys/class/net/*/wireless; do [[ -d "$wdir" ]] && { has_wireless=1; break; }; done
  [[ "$has_wireless" -eq 1 ]] || return 0
  command -v iw >/dev/null 2>&1 || { echo "power-policy-apply: wireless interface present but 'iw' missing" >&2; return 1; }
  while IFS= read -r iface; do
    [[ -n "$iface" ]] || continue
    iw dev "$iface" set power_save "$desired" || { echo "power-policy-apply: iw dev $iface set power_save $desired failed" >&2; rc=1; }
  done < <(iw dev | awk '$1=="Interface"{print $2}')
  return "$rc"
}

notify_low_battery() {
  local pct="$1" runtime_dir uid user_name sent=0 failed=0
  command -v notify-send >/dev/null 2>&1 || { echo "power-policy-apply: notify-send missing (${pct}%)" >&2; return 1; }
  command -v runuser >/dev/null 2>&1 || { echo "power-policy-apply: runuser missing (${pct}%)" >&2; return 1; }
  for runtime_dir in /run/user/[0-9]*; do
    [[ -S "$runtime_dir/bus" ]] || continue
    uid="${runtime_dir##*/}"
    user_name="$(id -nu "$uid")" || { failed=1; continue; }
    if runuser -u "$user_name" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime_dir/bus" \
      notify-send -u critical "Low Battery (${pct}%)" "Switched to power-saver; connect charger soon."; then
      sent=1
    else
      echo "power-policy-apply: notify-send failed for user $user_name" >&2
      failed=1
    fi
  done
  if [[ "$sent" -eq 0 && "$failed" -eq 0 ]] && command -v logger >/dev/null 2>&1; then
    logger -t power-policy-apply "Low battery (${pct}%): no active graphical D-Bus session available"
  fi
  return "$failed"
}

CUR_AC=0; is_ac_online && CUR_AC=1
PREV_AC=""; [[ -r "$LAST_AC_FILE" ]] && PREV_AC="$(<"$LAST_AC_FILE")"

if [[ "$CUR_AC" -eq 1 ]]; then
  rm -f "$LOW_NOTIFIED_FILE"
  if [[ "$MODE" == "boot" || "$PREV_AC" != "1" ]]; then
    set_profile "$AC_PROFILE"
    sync_wifi_powersave 1
    printf '1\n' >"$LAST_AC_FILE"
  fi
  exit 0
fi

read -r BAT_PCT BAT_DISCHARGING <<<"$(read_battery_state)"
if [[ "$BAT_DISCHARGING" -eq 1 && "$BAT_PCT" -le "$LOW_BATTERY_PCT" ]]; then
  set_profile "power-saver"
  if [[ ! -f "$LOW_NOTIFIED_FILE" ]]; then
    if notify_low_battery "$BAT_PCT"; then
      touch "$LOW_NOTIFIED_FILE"
    fi
  fi
  if [[ "$PREV_AC" != "0" ]]; then
    sync_wifi_powersave 0
    printf '0\n' >"$LAST_AC_FILE"
  fi
  exit 0
fi

if [[ "$MODE" == "boot" || "$PREV_AC" != "0" ]]; then
  set_profile "$BATTERY_PROFILE"
  sync_wifi_powersave 0
  printf '0\n' >"$LAST_AC_FILE"
fi
EOF

write_file "power/10-wifi-powersave" 0755 <<'EOF'
#!/usr/bin/env bash
IFACE="${1:-}"
ACTION="${2:-}"
[[ "$ACTION" == "up" || "$ACTION" == "connectivity-change" ]] || exit 0
[[ -d "/sys/class/net/$IFACE/wireless" ]] || exit 0
WIFI_BATTERY_POWERSAVE="2"
[[ -r /etc/power-policy.conf ]] && source /etc/power-policy.conf
AC_ONLINE=0
for ps in /sys/class/power_supply/*; do
  if [[ -r "$ps/type" && -r "$ps/online" && "$(<"$ps/type")" == "Mains" && "$(<"$ps/online")" == "1" ]]; then
    AC_ONLINE=1
    break
  fi
done
command -v iw >/dev/null 2>&1 || { echo "10-wifi-powersave: 'iw' missing; cannot configure $IFACE" >&2; exit 1; }
if [[ "$AC_ONLINE" -eq 1 || "$WIFI_BATTERY_POWERSAVE" != "3" ]]; then
  iw dev "$IFACE" set power_save off
else
  iw dev "$IFACE" set power_save on
fi
EOF

# ── sleep ──────────────────────────────────────────────────────────────
write_file "sleep/unmount-fuse" 0755 <<'EOF'
#!/usr/bin/env bash
[[ "${1:-}" == "pre" ]] || exit 0
while read -r _ target _; do
  if [[ "$target" == /run/user/*/gvfs ]]; then
    fusermount3 -uz "$target" || logger -t unmount-fuse "fusermount3 -uz failed for $target"
  fi
done </proc/mounts
exit 0
EOF

# ── sysctl ─────────────────────────────────────────────────────────────
write_file "sysctl/90-network-tuning.conf" 0644 <<'EOF'
net.ipv4.tcp_mtu_probing=1
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
net.ipv4.conf.all.arp_ignore=1
net.ipv4.conf.default.arp_ignore=1
net.ipv4.conf.all.arp_announce=2
net.ipv4.conf.default.arp_announce=2
EOF

write_file "sysctl/90-file-watchers.conf" 0644 <<'EOF'
fs.inotify.max_user_watches=524288
EOF

write_file "sysctl/99-omarchy-vm.conf" 0644 <<'EOF'
vm.swappiness=150
vm.vfs_cache_pressure=50
vm.page-cluster=0
vm.watermark_boost_factor=0
vm.watermark_scale_factor=125
vm.dirty_background_bytes=67108864
vm.dirty_bytes=268435456
vm.dirty_writeback_centisecs=1500
EOF

# ── systemd ────────────────────────────────────────────────────────────
write_file "systemd/10-disable-multicast.conf" 0644 <<'EOF'
[Resolve]
LLMNR=no
MulticastDNS=no
EOF

write_file "systemd/plocate-ac-only.conf" 0644 <<'EOF'
[Unit]
ConditionACPower=true
EOF

write_file "systemd/90-zram-omarchy.conf" 0644 <<'EOF'
[zram0]
zram-size = ram
compression-algorithm = zstd
swap-priority = 100
EOF

write_file "systemd/10-omarchy-oomd.conf" 0644 <<'EOF'
[OOM]
DefaultMemoryPressureDurationSec=20s
DefaultMemoryPressureLimit=50%
EOF

write_file "systemd/10-oomd-app-slice.conf" 0644 <<'EOF'
[Slice]
ManagedOOMMemoryPressure=kill
ManagedOOMSwap=kill
EOF

write_file "systemd/10-faster-shutdown.conf" 0644 <<'EOF'
[Manager]
DefaultTimeoutStopSec=10s
EOF

write_file "systemd/20-nofile.conf" 0644 <<'EOF'
[Manager]
DefaultLimitNOFILE=65536:524288
EOF

write_file "systemd/10-journal-size.conf" 0644 <<'EOF'
[Journal]
SystemMaxUse=200M
SystemKeepFree=2G
EOF

write_file "systemd/10-coredump-size.conf" 0644 <<'EOF'
[Coredump]
MaxUse=256M
EOF

# ── tmpfiles ───────────────────────────────────────────────────────────
write_file "tmpfiles/omarchy-zswap.conf" 0644 <<'EOF'
w! /sys/module/zswap/parameters/enabled - - - - N
EOF

write_file "tmpfiles/asus-battery-charge-limit.conf" 0644 <<'EOF'
w /sys/class/power_supply/BAT0/charge_control_end_threshold - - - - 80
EOF

# ── udev ───────────────────────────────────────────────────────────────
write_file "udev/60-io-scheduler.rules" 0644 <<'EOF'
ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="kyber"
ACTION=="add|change", KERNEL=="sd[a-z]*|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
EOF

# ── makepkg, desktop & optional scx ────────────────────────────────────
write_file "makepkg/parallel.conf" 0644 <<'EOF'
MAKEFLAGS="-j$(nproc)"
EOF

write_file "desktop/mpv.conf" 0644 <<'EOF'
hwdec=auto-safe
EOF

write_file "desktop/10-omarchy-wayland" 0644 <<'EOF'
export HYPRLAND_NO_RT=1
export ELECTRON_OZONE_PLATFORM_HINT=wayland
EOF

write_file "desktop/hypridle.conf" 0644 <<'EOF'
general {
    lock_cmd = pidof hyprlock || hyprlock
    before_sleep_cmd = loginctl lock-session
    after_sleep_cmd = hyprctl dispatch dpms on
}

listener {
    timeout = 300
    on-timeout = hyprctl dispatch dpms off
    on-resume = hyprctl dispatch dpms on
}

listener {
    timeout = 600
    on-timeout = loginctl lock-session
}
EOF

write_file "scx/default-scx" 0644 <<'EOF'
SCX_SCHEDULER=scx_lavd
SCX_FLAGS=--autopilot
EOF

# Quick syntax validation on generated shell scripts
bash -n \
    "$BASE/power/power-policy-apply" \
    "$BASE/power/10-wifi-powersave" \
    "$BASE/sleep/unmount-fuse"

echo "==> Done! All 25 tuning payload files created and shell-checked."
