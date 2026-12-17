# SmoothROM Bootloop Recovery Guide (v3.0.x / v3.1.x)

## Scope and module identity

This guide applies to the `smoothrom300-allinone` module, including the
`v3.1.1` release candidate and the stable `v3.0.x` line. The module is
systemless: it uses runtime Resource Overlays (RRO) fabricated with
`cmd overlay fabricate` and backs up Secure Settings before changing them.
No system partition is written, remounted, or modified.

There is no `recovery.sh` in the current module. Older v2.x
`recovery.sh recover` instructions do not apply to this tree.

## Relevant paths

| Path | Purpose |
|---|---|
| `/data/adb/modules/smoothrom300-allinone` | Installed module directory |
| `/data/adb/modules/smoothrom300-allinone/disable` | KernelSU disable marker; module is skipped on the next boot |
| `/cache/smoothrom_v300_allinone.log` | Runtime log set by `service.sh` and `uninstall.sh` before sourcing `srom_lib.sh` |
| `/cache/smoothrom_v300_allinone.log.1`, `.2` | Rotated previous log output only, when present — `.1` is the prior run, `.2` the one before; they hold log lines, not restorable overlay or settings state |
| `/data/adb/smoothrom` | Module state directory |
| `/data/adb/smoothrom/disabled.conf` | Per-pack opt-out; one exact pack token per line |
| `/data/adb/smoothrom/gestures.conf` | Opt-in gestures (`ENABLE=1`); inactive otherwise |
| `/data/adb/smoothrom/backup/` | Pre-change Secure Settings backups (`srom300_theme.*`, `srom300_gestures.*`) and dynamic-palette restore markers (`dynamic.*`) |
| `/data/adb/smoothrom/sysui-restarts` | Epoch timestamps of successful guarded SystemUI `kill -9` restarts |

`disabled.conf` is matched with exact whole-line checks (`grep -qx`). Put one
pack token per line with no inline comments. Valid tokens:

```text
palette
systemui
dynamic_island
floating_panels
lockscreen
statusbar
controlcenter
battery
volume
power
brightness
navbar
dialogs
live_activities
charging
edge_lighting
```

The `service.sh` header comment says "All 17 overlay packs"; that comment is
stale. The authoritative opt-out set is the 16 exact tokens listed above.

## Automatic SystemUI restart fail-safe

The module tracks successful SystemUI `kill -9` restarts in
`/data/adb/smoothrom/sysui-restarts`. The default budget is **3 restarts in
600 seconds**. When the budget is exhausted, the module:

1. Logs `SystemUI restart budget exhausted (...)` in
   `/cache/smoothrom_v300_allinone.log`.
2. Stops issuing further `kill -9` restarts.
3. Creates the KernelSU disable marker:

```text
/data/adb/modules/smoothrom300-allinone/disable
```

The module is then skipped on the next boot. Runtime overlays do not survive
a reboot, but Secure Settings changes remain until restored. Deleting the
`disable` marker without fixing the offending pack or overlay lets the same
restart loop return.

### Recover after the fail-safe fires

```bash
# 1. Confirm the marker and inspect the restart log.
adb shell su -c "ls -l /data/adb/modules/smoothrom300-allinone/disable"
adb shell su -c "tail -n 20 /cache/smoothrom_v300_allinone.log"
adb shell su -c "tail -n 20 /data/adb/smoothrom/sysui-restarts"

# 2. Disable the offending pack (example: dynamic_island) before re-enabling.
adb shell su -c "echo dynamic_island >> /data/adb/smoothrom/disabled.conf"

# 3. Remove the fail-safe marker only after the cause is addressed.
adb shell su -c "rm -f /data/adb/modules/smoothrom300-allinone/disable"

# 4. Reboot and verify.
adb reboot
```

## Recovery methods

### Method 1: KernelSU Manager uninstall (recommended when Android boots)

1. Open KernelSU Manager.
2. Go to **Modules**.
3. Find **SmoothROM v3.1.1 ALL-IN-ONE (Liquid Glass Pro)** (or the installed
   v3.0.x module).
4. Tap **Uninstall**, then reboot.

The manager runs `uninstall.sh`, which:

- Disables every overlay matching the module's `srom300_*` prefix list.
- Restores Secure Settings from `/data/adb/smoothrom/backup/` for the
  `srom300_theme.*` and `srom300_gestures.*` backup sets.
- Re-enables dynamic-palette overlays recorded in `backup/dynamic.*` and
  removes each marker after a successful restore.
- Restarts SystemUI through the guarded restart helper.
- Keeps shared-storage wallpapers and tones.

See `docs/UNINSTALL_AND_RESTORE.md` for the full restore and verification
detail.

### Method 2: Disable the module without booting Android

Use the safe-mode or module-disable procedure supported by the installed
KernelSU-Next build. If a root shell is available before Android starts,
create the disable marker directly:

```bash
# From a recovery/root shell with /data mounted:
touch /data/adb/modules/smoothrom300-allinone/disable
```

Then reboot. The module is skipped, so overlays are not re-applied. Once
Android boots, uninstall the module in KernelSU Manager to run the settings
restore path, or run the uninstall hook directly if a root shell is available:

```bash
adb shell su -c "sh /data/adb/modules/smoothrom300-allinone/uninstall.sh"
adb reboot
```

Merely disabling or deleting the module without running `uninstall.sh` does
not restore Secure Settings or dynamic-palette state.

### Method 3: Manual overlay-only disable (root shell required)

Use this only when the module keeps applying an overlay and you need
immediate visual recovery while Android is running. It stops the visual
overlays but does not restore Secure Settings.

Open a root shell on the device first:

```bash
adb shell
su
```

List SmoothROM overlays:

```bash
cmd overlay list | grep 'com.android.shell:srom300'
```

`cmd overlay list` prefixes each entry with `[x]` (enabled), `[ ]`, or `---`
(idmap state). The module's `srom_disable_prefix()` parses all three prefixes
with `sed` to extract the overlay ID and disables each match:

```bash
cmd overlay list | sed -n \
  -e 's/^\[x\][[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  -e 's/^\[ \][[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  -e 's/^---[[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  | while read -r ov; do cmd overlay disable "$ov" 2>/dev/null; done
```

#### SystemUI restart guard

The module restarts SystemUI through `srom_sysui_kill_guarded()`. It allows
at most 3 `kill -9` restarts in 600 seconds, records each successful restart
in `/data/adb/smoothrom/sysui-restarts`, and on exhaustion skips `kill -9` and
creates `/data/adb/modules/smoothrom300-allinone/disable` so the module is
skipped on the next boot.

A manual `kill -9 $(pidof com.android.systemui)` bypasses that budget: it is
not recorded and cannot trip the disable marker. Do not use it as a loop.
Prefer a reboot, or invoke the guarded helper instead:

```bash
MODDIR=/data/adb/modules/smoothrom300-allinone
SROM_LOG_FILE=/cache/smoothrom_v300_allinone.log
. "$MODDIR/system/bin/srom_lib.sh"
srom_restart_sysui
```

Then follow with the KernelSU Manager uninstall (Method 1) or the manual
restore in `docs/UNINSTALL_AND_RESTORE.md` to restore Secure Settings.

### Method 4: Manual module-directory removal fallback

Use only when the manager uninstall cannot run. Try the restore hook first:

```bash
adb shell su -c "sh /data/adb/modules/smoothrom300-allinone/uninstall.sh"
```

Confirm the hook completes: the log ends with
`uninstall complete - shared-storage media kept`, and
`/data/adb/smoothrom/backup/` no longer holds any `srom300_theme.*`,
`srom300_gestures.*`, or `dynamic.*` file from a failed restore. If the hook
is gone or cannot run, disable overlays and restore from backups manually as
described in `docs/UNINSTALL_AND_RESTORE.md`. Only after backups are restored
or no longer needed, remove the module directory and reboot:

```bash
adb shell su -c "rm -rf /data/adb/modules/smoothrom300-allinone"
adb reboot
```

Do not delete `/data/adb/smoothrom` (`disabled.conf`, `gestures.conf`, leftover
backups) as a normal recovery step. Each remaining
`srom300_theme.<key>` or `srom300_gestures.<key>` backup holds the raw
pre-install value for Secure Setting `<key>`:

```bash
adb shell su -c "ls -l /data/adb/smoothrom/backup/"
```

Restore inside a root shell with direct variable expansion, matching the
library's `srom_setting_write()` (an empty or `null` saved value deletes the
setting; otherwise it writes the value):

```bash
adb shell
su
v=$(cat /data/adb/smoothrom/backup/srom300_theme.<key> 2>/dev/null)
case "$v" in
  ''|null) settings delete secure '<key>' ;;
  *)       settings put secure '<key>' "$v" ;;
esac
```

Delete that backup file only after the command succeeds. Dynamic-palette
markers (`backup/dynamic.<overlay-id>`) name overlay IDs the palette pack
disabled. Re-enable an ID only if it still exists in `cmd overlay list`. On
Android 15 / SDK < 36 use the plain form; on Android 16 / SDK >= 36 use
`--user 0` first and fall back to the plain form (as `srom_enable_id()` does):

```bash
# SDK >= 36 (Android 16+)
cmd overlay enable --user 0 '<overlay-id>' || cmd overlay enable '<overlay-id>'

# SDK < 36
cmd overlay enable '<overlay-id>'
```

Remove the marker only after a successful enable:

```bash
rm -f /data/adb/smoothrom/backup/dynamic.<overlay-id>
```

### Method 5: Factory reset (destructive last resort)

A factory reset wipes all user data and internal storage and removes KernelSU
modules and `/data/adb`. It does not recover anything. Use it only when the
recovery methods above are exhausted and data loss is acceptable; back up
important data first.

## Roll back to stable v3.0.1

There is no direct downgrade over an installed module. Remove the installed
module, reboot, install the target ZIP, and reboot:

1. Uninstall the current module in KernelSU Manager (this runs
   `uninstall.sh`).
2. Reboot.
3. Install the `v3.0.1` ZIP in KernelSU Manager.
4. Reboot.

`v3.0.1` evidence:

- Annotated tag `v3.0.1` object:
  `9849e8fc7db0dd3d7f337272c08fdc6581997b8f`
- Tag target commit:
  `45f6403e15078b5ce08c3ae4f24681985218fa5e`
- Tag `VERSION=3.0.1`
- Tag `EXPECTED_SHA256=931636171ed15c8353fba169cce413daf394b57223191fb8099ac263c718a6b6`
- Rebuilt artifact: `2020927` bytes, `32` entries

There is **no GitHub release object or asset for `v3.0.1`**; only `v3.1.0`
(pre-release) and `v3.0.0` (Latest) exist in GitHub Releases. The tag CI run
`47991049097` reproduced the artifact and then failed `make test` on two
checks (stale module name `SmoothROM v3.0.0 ALL-IN-ONE (Liquid Glass Pro)` and
Android 16 release-note qualification), so upload and publish were skipped.
The tag rebuild is therefore the authoritative source for the `v3.0.1`
rollback hash. Do not republish, retag, or create a GitHub release for it.
Obtain the rollback ZIP by building from tag `v3.0.1` or by using a retained
local copy and verifying it against the hash above:

```sh
make build VERSION=3.0.1
make reproducibility-check VERSION=3.0.1
make verify-release VERSION=3.0.1
sha256sum LXX521_SmoothROM_v3.0.1_ALL_IN_ONE_KSU.zip
```

Cross-manager moves (KernelSU family to Magisk or back) require removing the
module first.

## Prevention

1. Verify the ZIP SHA-256 against the release metadata before installing.
2. Keep a local copy of the stable ZIP you intend to roll back to.
3. Start with per-pack opt-outs in `/data/adb/smoothrom/disabled.conf` if
   isolating a visual regression.
4. Keep ADB or a root-shell path available before installing or upgrading.
5. Back up `/data/adb/modules/smoothrom300-allinone` and
   `/data/adb/smoothrom` before device-side changes.

## Support

Report issues with:

- Device model and Android SDK
- Root manager and version
- Installed version from `/data/adb/modules/smoothrom300-allinone/module.prop`
  (`version` and `versionCode`) and the ZIP SHA-256 — do not rely on the
  installer banner, which currently prints `SmoothROM v3.0.0 ALL-IN-ONE
  (Fresh Start)`
- Relevant lines from `/cache/smoothrom_v300_allinone.log`
- Steps to reproduce
