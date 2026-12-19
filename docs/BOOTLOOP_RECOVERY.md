# SmoothROM LXX521 — Safe Recovery Guide

This guide covers the v3.1.1 release candidate:

| | |
|---|---|
| File | `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip` |
| Size | `2,046,822` bytes |
| SHA-256 | `efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612` |
| Module ID | `smoothrom300-allinone` |
| Module folder | `/data/adb/modules/smoothrom300-allinone` |

SmoothROM only uses runtime overlays and backed-up Secure Settings. It does
not write firmware partitions or remount `/system`, `/vendor`, or `/product`.
Runtime overlays disappear on reboot, but settings changes can remain until
they are restored.

If you are reinstalling, verify the ZIP first from the folder containing it:

```sh
sha256sum LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip
sha256sum -c LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip.sha256
sha256sum -c SHA256SUMS.txt
```

The SHA-256 must be
`efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612`.

## 1. Automatic crash-loop guard (`SROM_SYSUI_*`)

When SmoothROM applies changes, it restarts SystemUI. If a bad tint makes
SystemUI crash repeatedly, the guard:

- records successful restarts in `/data/adb/smoothrom/sysui-restarts`;
- after **3 restarts within 10 minutes**, stops killing SystemUI so the loop
  can settle;
- creates `/data/adb/modules/smoothrom300-allinone/disable`, so your root
  manager skips the module on the next boot.

| Setting | Default | Meaning |
|---|---|---|
| `SROM_SYSUI_MAX_RESTARTS` | `3` | Restarts allowed before blocking further SystemUI kills |
| `SROM_SYSUI_RESTART_WINDOW` | `600` | Time window in seconds (10 minutes) |
| `SROM_SYSUI_GUARD_FILE` | `/data/adb/smoothrom/sysui-restarts` | Restart timestamp file |

The older `SROM_SYSIUI_*` names still work as fallbacks. Defaults suit normal
use; only export these names before `service.sh` starts if you are wrapping or
debugging module startup.

The guard stops the restart loop but does not repair the bad pack. Disable the
offending pack or uninstall the module before removing the `disable` marker.

Inspect on a computer with rooted `adb`:

```sh
adb shell su -c "ls -l /data/adb/modules/smoothrom300-allinone/disable"
adb shell su -c "tail -n 20 /cache/smoothrom_v300_allinone.log"
adb shell su -c "cat /data/adb/smoothrom/sysui-restarts"
```

On the phone in Termux, run the same commands inside `su -c "..."` without
`adb shell`.

## 2. If the phone still boots: disable or roll back

### Option A — Disable the module (fast, keeps files)

In your root manager:

- **KernelSU / KernelSU Next / APatch:** Manager → Modules → SmoothROM v3.1.1
  → disable, or create the marker file below.
- **Magisk:** Magisk app → Modules → disable SmoothROM, or create the marker
  file below.

Create the one-step disable marker from a computer with `adb`:

```sh
adb shell su -c "touch /data/adb/modules/smoothrom300-allinone/disable"
```

On the phone in Termux:

```sh
su -c "touch /data/adb/modules/smoothrom300-allinone/disable"
```

Then reboot the phone normally. SmoothROM is skipped on the next boot.

Only after fixing the cause, re-enable it by removing the marker:

```sh
adb shell su -c "rm -f /data/adb/modules/smoothrom300-allinone/disable"
```

Then reboot. Deleting `disable` without fixing the bad pack can bring the
restart loop back.

### Option B — Disable only the bad pack

Put one pack name per line in `/data/adb/smoothrom/disabled.conf`. Example for
`dynamic_island`:

```sh
adb shell su -c "echo dynamic_island >> /data/adb/smoothrom/disabled.conf"
```

Available pack names: `palette`, `systemui`, `dynamic_island`,
`floating_panels`, `lockscreen`, `controlcenter`, `statusbar`,
`live_activities`, `charging`, `edge_lighting`, `volume`, `power`, `battery`,
`brightness`, `navbar`, `dialogs`.

If the crash guard created `/data/adb/modules/smoothrom300-allinone/disable`,
remove that marker after updating the pack list, then reboot:

```sh
adb shell su -c "rm -f /data/adb/modules/smoothrom300-allinone/disable"
```

### Option C — Clean rollback / uninstall (recommended if unsure)

1. Open your root manager → Modules → SmoothROM v3.1.1 → Uninstall (or
   remove).
2. Reboot the phone.

The uninstall hook disables all `srom300_*` overlays, restores settings saved
in `/data/adb/smoothrom/backup/`, re-enables the dynamic palette, and restarts
SystemUI. Your wallpapers and tones are kept in shared storage:

- `/sdcard/Pictures/SmoothROM/Wallpapers/`
- `/sdcard/Ringtones/`
- `/sdcard/Notifications/`
- `/sdcard/Alarms/`

State files under `/data/adb/smoothrom/` may remain. To roll back to an older
SmoothROM release, uninstall this module, reboot, install the previous
verified ZIP, and reboot again.

## 3. If the phone will not boot

1. **Use the automatic guard:** if the guard already created
   `/data/adb/modules/smoothrom300-allinone/disable`, the next boot skips
   SmoothROM. If needed, disable the bad pack or uninstall through your root
   manager before removing the marker.
2. **Use root-manager safe mode:** KernelSU, APatch, and Magisk can disable
   modules at boot/recovery when available. Disable SmoothROM, then reboot.
3. **Use recovery/rooted `adb`:** if `/data` is mounted and you have a root
   shell (or recovery file manager), create the disable marker, then reboot:

   ```sh
   touch /data/adb/modules/smoothrom300-allinone/disable
   ```

   If the module directory itself must be removed as a last resort:

   ```sh
   rm -rf /data/adb/modules/smoothrom300-allinone
   ```

   Manual removal skips the uninstall hook. Overlays disappear after reboot,
   but settings can stay changed; prefer manager Uninstall once the phone
   boots, or restore originals from `/data/adb/smoothrom/backup/` with root
   access.
4. **Factory reset (last resort):** only if you accept losing all user data.

## 4. Verify recovery

From a checkout of this repository:

- **On the phone (Termux):**

  ```sh
  sh tools/check_smoothrom.sh
  ```

  This shows the module entry, active `srom300_*` overlays, running state,
  and log tail. The `ksud module list` section applies only where `ksud`
  exists (KernelSU / KernelSU Next); on APatch or Magisk use the manager's
  module list.
- **From a computer with `adb`:**

  ```sh
  sh tools/test_after_reboot.sh
  ```

  **This script runs `adb reboot` itself**, then compares pre-reboot and
  post-reboot overlay counts, values, and logs. Run it only when ready for
  that reboot.

You can also inspect directly:

```sh
adb shell su -c "cmd overlay list | grep 'com.android.shell:srom300_'"
adb shell su -c "tail -n 20 /cache/smoothrom_v300_allinone.log"
```

A healthy install shows `com.android.shell:srom300_*` overlays and
`ALL-IN-ONE complete` near the end of the log. It should not have
`/data/adb/modules/smoothrom300-allinone/disable` unless you intentionally
disabled the module.

See also [README.md](../README.md) and [CONTRIBUTING.md](../CONTRIBUTING.md).
