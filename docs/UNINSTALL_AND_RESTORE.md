# SmoothROM v2.9.0 Uninstall & Restore Guide

## Overview

SmoothROM v2.9.0 is completely systemless and fully reversible. All modifications are made via Runtime Resource Overlays (RRO) using `cmd overlay fabricate`. No system partitions are modified. Uninstalling restores the device to its original state.

## Uninstall Methods

### Method 1: KernelSU Manager (Recommended)

1. Open KernelSU Manager app
2. Go to **Modules**
3. Find **SmoothROM v2.9.0 ALL-IN-ONE (Liquid Glass Ultra)**
4. Tap **Uninstall**
5. Reboot the device

This will:
- Disable all SmoothROM overlays (srom290_*)
- Restore secure settings to original values
- Restart SystemUI
- Return the device to stock appearance

### Method 2: Recovery Script

If you have ADB root access:

```bash
# Run the recovery script
adb shell su -c "sh /data/adb/modules/smoothrom250-allinone/recovery.sh recover"
```

This will:
- Disable all SmoothROM overlays
- Restore secure settings (theme customization, gesture settings)
- Restart SystemUI
- Return the device to stock appearance

### Method 3: Manual Uninstall via ADB

If you have ADB root access:

```bash
# Disable all SmoothROM overlays
adb shell su -c "cmd overlay list | grep 'com.android.shell:srom290' | awk '{print \$2}' | sed 's/com.android.shell://' | while read overlay; do cmd overlay disable \"$overlay\" 2>/dev/null; done"

# Restart SystemUI
adb shell su -c "kill -9 $(pidof com.android.systemui)"
```

### Method 4: Manual Module Removal

```bash
# Remove the module directory
adb shell su -c "rm -rf /data/adb/modules/smoothrom250-allinone"

# Remove state directory (optional - removes settings backups)
adb shell su -c "rm -rf /data/adb/smoothrom"

# Reboot
adb reboot
```

## What Gets Restored

When you uninstall SmoothROM:

1. **All overlays disabled:** All srom290_* overlays are disabled via `cmd overlay disable`
2. **Secure settings restored:** Theme customization overlay packages and gesture settings are restored to their original values
3. **SystemUI restarted:** com.android.systemui is killed and respawned with stock overlays
4. **User data preserved:** Wallpapers, tones, and other shared storage files are NOT deleted

## What Gets Preserved

The following are NOT removed during uninstall:

- Wallpapers copied to `/sdcard/Pictures/SmoothROM/Wallpapers/`
- Tones copied to `/sdcard/Ringtones/`, `/sdcard/Notifications/`, `/sdcard/Alarms/`
- Boot animation (already installed by KernelSU)
- Any other user files

## Verification After Uninstall

After uninstalling, verify:

1. **No SmoothROM overlays remain:**
   ```bash
   adb shell su -c "cmd overlay list | grep srom290"
   ```
   Should return no results.

2. **SystemUI is running:**
   ```bash
   adb shell su -c "pidof com.android.systemui"
   ```

3. **Stock colors restored:**
   ```bash
   adb shell su -c "cmd overlay lookup android android:color/system_primary_light"
   ```

## Reinstallation

To reinstall SmoothROM after uninstalling:

1. Flash the ZIP via KernelSU Manager → Modules → Install from storage
2. Or manually extract and run service.sh:
   ```bash
   adb shell su -c "mkdir -p /data/adb/modules/smoothrom250-allinone"
   adb shell su -c "unzip -o LXX521_SmoothROM_v2.9.0_ALL_IN_ONE_KSU.zip -d /data/adb/modules/smoothrom250-allinone/"
   adb shell su -c "chmod 0755 /data/adb/modules/smoothrom250-allinone/*.sh /data/adb/modules/smoothrom250-allinone/system/bin/srom_lib.sh"
   adb shell su -c "sh /data/adb/modules/smoothrom250-allinone/service.sh"
   adb reboot
   ```

## Troubleshooting

### Overlays not disabled after uninstall

If some overlays remain after uninstall:

```bash
# Manually disable remaining SmoothROM overlays
adb shell su -c "cmd overlay list | grep 'com.android.shell:srom290' | awk '{print \$2}' | sed 's/com.android.shell://' | while read overlay; do cmd overlay disable \"$overlay\" 2>/dev/null; done"
adb shell su -c "kill -9 $(pidof com.android.systemui)"
```

### Settings not restored

If secure settings are not restored:

```bash
# Manually restore theme customization
adb shell su -c "settings put secure theme_customization_overlay_packages '{}'"
adb shell su -c "settings delete secure navigation_mode"  # or whatever was changed
```

## Support

For issues, please report them to the SmoothROM project repository with:
- Device model and Android version
- KernelSU version
- SmoothROM version
- Steps to reproduce the issue
- Logcat output (if available)
