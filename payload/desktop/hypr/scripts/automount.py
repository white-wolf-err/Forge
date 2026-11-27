#!/usr/bin/env python3
"""
Lightweight USB & Removable Drive Automounter for Hyprland using Gio.VolumeMonitor / UDisks2.
Automatically mounts newly plugged-in USB drives to /run/media/$USER/<Label>
and sends a desktop notification.
"""
import os
import subprocess
from gi.repository import Gio, GLib

def notify(title, msg):
    try:
        subprocess.run(["notify-send", "-a", "Yazi", "-i", "drive-removable-media", title, msg], check=False)
    except Exception:
        pass

def on_mount_done(source, result, data):
    try:
        source.mount_finish(result)
        name = source.get_name()
        mount = source.get_mount()
        root = mount.get_root().get_path() if mount else ""
        notify("Drive Mounted", f"{name} is ready at {root}")
    except Exception as e:
        pass

def mount_volume(v):
    if not v.can_mount():
        return
    drive = v.get_drive()
    # Check if drive is removable or external partition
    if drive and (drive.is_removable() or drive.can_eject() or drive.can_stop()):
        v.mount(Gio.MountMountFlags.NONE, None, None, on_mount_done, None)
    elif not drive:
        # Some USB sticks report no drive object but can mount
        v.mount(Gio.MountMountFlags.NONE, None, None, on_mount_done, None)

def on_volume_added(vm, volume):
    mount_volume(volume)

def on_mount_removed(vm, mount):
    name = mount.get_name()
    notify("Drive Unmounted", f"{name} safely removed")

vm = Gio.VolumeMonitor.get()
vm.connect("volume-added", on_volume_added)
vm.connect("mount-removed", on_mount_removed)

# Check all existing volumes on startup
for v in vm.get_volumes():
    mount_volume(v)

loop = GLib.MainLoop()
try:
    loop.run()
except KeyboardInterrupt:
    pass
