# SmoothROM v2.9.0 Bootloop Recovery Guide

## Overview

SmoothROM v2.9.0 is designed to be completely safe and reversible. All modifications are made via systemless Runtime Resource Overlays (RRO) using `cmd overlay fabricate`. No system partitions are modified. However, in the unlikely event of a bootloop or system instability, the following recovery procedures are available.

## Automatic SystemUI restart fail-safe (v3.1.0)

The active v3.1.0 module tracks successful SystemUI restarts in
`/data/adb/smoothrom/sysui-restarts`. If 3 restarts occur within 10 minutes,
it stops sending `kill -9` and creates the KernelSU disable marker:

```text
/data/adb/modules/smoothrom300-allinone/disable
```

The module is then skipped on the next boot. To recover safely:

```bash
# 1. Confirm the marker and inspect the restart log.
adb shell su -c "ls -l /data/adb/modules/smoothrom300-allinone/disable"
adb shell su -c "tail -n 20 /cache/smoothrom_v300_allinone.log"

# 2. Disable the offending pack (example: dynamic_island) before re-enabling.
adb shell su -c "echo dynamic_island >> /data/adb/smoothrom/disabled.conf"

# 3. Remove the fail-safe marker only after the cause is addressed.
adb shell su -c "rm -f /data/adb/modules/smoothrom300-allinone/disable"

# 4. Reboot and verify.
adb reboot
```

Deleting `disable` without fixing the overlay or pack configuration can let the
same restart loop return.

## Recovery Methods

### Method 1: KernelSU Manager Module Uninstall (Recommended)

If you can boot into the system:

1. Open KernelSU Manager app
2. Go to **Modules**
3. Find **SmoothROM v2.9.0 ALL-IN-ONE (Liquid Glass Ultra)**
4. Tap **Uninstall**
5. Reboot the device

This will:
- Disable all SmoothROM overlays
- Restore secure settings to their original values
- Restart SystemUI
- Return the device to stock appearance

### Method 2: Recovery Script

If you have ADB access with root:

```bash
adb shell su -c "sh /data/adb/modules/smoothrom250-allinone/recovery.sh recover"
```

This will:
- Disable all SmoothROM overlays
- Restore theme customization source
- Restore gesture settings
- Restart SystemUI
- Return the device to stock appearance

### Method 3: Manual Overlay Removal

If you have ADB root access but the module is not functioning:

```bash
# List all SmoothROM overlays
adb shell su -c "cmd overlay list | grep com.android.shell:srom290"

# Disable all SmoothROM overlays
adb shell su -c "cmd overlay list | grep 'com.android.shell:srom290' | awk '{print \$2}' | sed 's/com.android.shell://' | while read overlay; do cmd overlay disable \"$overlay\" 2>/dev/null; done"

# Restart SystemUI
adb shell su -c "kill -9 $(pidof com.android.systemui)"
```

### Method 4: KernelSU Manager Safe Mode

If the device is stuck in a bootloop:

1. Boot into recovery mode
2. Access KernelSU Manager (if available in recovery)
3. Disable/uninstall the SmoothROM module
4. Reboot normally

### Method 5: Factory Reset (Last Resort)

If all else fails:

1. Boot into recovery mode
2. Perform a factory reset
3. This will remove all KernelSU modules including SmoothROM
4. Reinstall KernelSU and SmoothROM if desired

**Warning:** Factory reset will erase all user data.

## Prevention

To minimize the risk of bootloops:

1. **Test on a secondary device first** if possible
2. **Start with minimal overlays** - disable packs you don't need via `/data/adb/smoothrom/disabled.conf`
3. **Keep a backup** of your important data before installing
4. **Have ADB access** enabled before installing modules

## Support

For issues, please report them to the SmoothROM project repository with:
- Device model and Android version
- KernelSU version
- SmoothROM version
- Bootloader/unlock status
- Logcat output (if available)
- Steps to reproduce the issue
