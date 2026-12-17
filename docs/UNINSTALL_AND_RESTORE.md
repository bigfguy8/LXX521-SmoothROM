# SmoothROM Uninstall & Restore Guide (v3.0.x / v3.1.x)

## Scope

This guide applies to the `smoothrom300-allinone` module, including the
`v3.1.1` release candidate and the stable `v3.0.x` line. The module is
systemless: it uses runtime Resource Overlays (RRO) fabricated with
`cmd overlay fabricate` and backs up Secure Settings before changing them.
No system partition is written, remounted, or modified.

There is no `recovery.sh` in the current module. Older v2.x
`recovery.sh recover` instructions do not apply to this tree.

## Uninstall methods

### Method 1: KernelSU Manager (recommended)

1. Open KernelSU Manager.
2. Go to **Modules**.
3. Find **SmoothROM v3.1.1 ALL-IN-ONE (Liquid Glass Pro)** (or the installed
   v3.0.x module).
4. Tap **Uninstall**.
5. Reboot.

KernelSU runs the module's `uninstall.sh` before removing the module
directory. See "What `uninstall.sh` does" below for the exact actions.

### Method 2: Run the uninstall hook from a root shell

If Android boots and you have a root shell:

```bash
adb shell su -c "sh /data/adb/modules/smoothrom300-allinone/uninstall.sh"
adb reboot
```

### Method 3: Manual module removal fallback

Use only when the manager uninstall hook cannot run. The uninstall hook is the
only path that restores Secure Settings and dynamic-palette state, so run it
first when the script is intact:

```bash
adb shell su -c "sh /data/adb/modules/smoothrom300-allinone/uninstall.sh"
```

Then confirm `/data/adb/smoothrom/backup/` holds no `srom300_theme.*`,
`srom300_gestures.*`, or `dynamic.*` file from a failed restore. If the hook
is unavailable, disable overlays and restore settings manually as described in
"Manual restore from backups". Only after backups are restored or no longer
needed:

```bash
adb shell su -c "rm -rf /data/adb/modules/smoothrom300-allinone"
adb reboot
```

If `/data/adb/modules/smoothrom300-allinone/disable` exists, the module is
already skipped on boot; that marker does not restore anything. Do not delete
`/data/adb/smoothrom` as part of this step — it holds the backups and opt-out
state the restore path needs.

### Method 4: Reinstall or roll back

There is no direct downgrade over an installed module. The supported sequence
is remove, reboot, install the target ZIP, reboot:

1. Uninstall the current module in KernelSU Manager (this runs
   `uninstall.sh`).
2. Reboot.
3. Install the target ZIP in KernelSU Manager.
4. Reboot.

## What `uninstall.sh` does

`uninstall.sh` sets `SROM_LOG_FILE=/cache/smoothrom_v300_allinone.log` (unless
already overridden), sources `system/bin/srom_lib.sh` from the module
directory, and performs these steps:

1. **Disables every module overlay prefix.** It scans `cmd overlay list` for
   `com.android.shell:` IDs matching the module's prefixes and disables each
   matching overlay:

   ```text
   srom300_fw      srom300_sysui   srom300_island  srom300_float
   srom300_lock    srom300_sb      srom300_cc      srom300_bat
   srom300_vol     srom300_pwr     srom300_bri     srom300_nav
   srom300_dlg     srom300_live    srom300_charge  srom300_edge
   ```

   These 16 prefixes are the complete cleanup set and match the 16
   `disabled.conf` pack tokens. The `service.sh` header comment says "All 17
   overlay packs"; that comment is stale.

2. **Restores theme and gesture settings.** It restores Secure Settings from
   `/data/adb/smoothrom/backup/srom300_theme.*` and
   `/data/adb/smoothrom/backup/srom300_gestures.*`. Each file name carries the
   setting key after the module prefix, and the file body is the saved value.
   Each backup file is deleted after a successful restore. If a restore
   fails, the file is kept and logged.

3. **Restores the dynamic-palette source.** It processes
   `/data/adb/smoothrom/backup/dynamic.*` markers, re-enables the recorded
   overlay IDs, and deletes each marker after a successful enable.

4. **Restarts SystemUI.** It calls the module's guarded restart helper. The
   restart counts toward the 3-restarts-in-600-seconds fail-safe; when the
   budget is exhausted, the helper skips `kill -9` and may create
   `/data/adb/modules/smoothrom300-allinone/disable`. A reboot clears runtime
   overlay state.

5. **Logs completion.** The final log line is:

   ```text
   uninstall complete - shared-storage media kept
   ```

Pre-install backup values take precedence: if you changed theme or gesture
settings while the module was installed, the restored value is the value
captured before installation, not the later edit.

## What is preserved

- Shared-storage media is never deleted by the uninstall hook:
  - `/sdcard/Pictures/SmoothROM/Wallpapers/`
  - `/sdcard/Ringtones/`
  - `/sdcard/Notifications/`
  - `/sdcard/Alarms/`
- Other modules' directories, overlays, and settings are untouched; cleanup is
  prefix-scoped to `srom300_*`.
- Module-owned assets (including the bundled boot animation inside the module
  directory) are removed with the module directory.
- State under `/data/adb/smoothrom` may remain after uninstall. Backup files
  for settings that restored successfully are removed; `disabled.conf`,
  `gestures.conf`, and failed-restore backup/marker files can remain. Remove
  `/data/adb/smoothrom` only after confirming no backups are still needed.

## Verification after uninstall

After the reboot:

```bash
# 1. No SmoothROM overlays remain.
adb shell su -c "cmd overlay list | grep 'com.android.shell:srom300'"

# 2. SystemUI is running.
adb shell su -c "pidof com.android.systemui"

# 3. Inspect uninstall log lines.
adb shell su -c "tail -n 20 /cache/smoothrom_v300_allinone.log"

# 4. Check for leftover settings backups.
adb shell su -c "ls -l /data/adb/smoothrom/backup/"
```

Expected results:

- The overlay query prints no `com.android.shell:srom300*` entries.
- `pidof com.android.systemui` prints at least one PID.
- The log shows `restored secure/<key>` lines for restored settings and
  `uninstall complete - shared-storage media kept`.
- `/data/adb/smoothrom/backup/` has no remaining `srom300_theme.*` or
  `srom300_gestures.*` files, and successful dynamic restores left no
  `dynamic.*` markers.

To identify the installed build, read
`/data/adb/modules/smoothrom300-allinone/module.prop` (`version` and
`versionCode`) before removal and verify the ZIP SHA-256. Do not rely on the
installer banner, which currently prints `SmoothROM v3.0.0 ALL-IN-ONE
(Fresh Start)`.

## Manual restore from backups

Use this only if the module directory was removed or `uninstall.sh` could not
run. Run it inside a root shell so quoting stays intact:

```bash
adb shell
su
```

Disable any remaining SmoothROM overlays. `cmd overlay list` prefixes enabled
entries with `[x]`, disabled entries with `[ ]` or `---`; the module's
`srom_disable_prefix()` parses all three with `sed`:

```bash
cmd overlay list | sed -n \
  -e 's/^\[x\][[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  -e 's/^\[ \][[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  -e 's/^---[[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  | while read -r ov; do cmd overlay disable "$ov" 2>/dev/null; done
```

Restarting SystemUI is optional: a reboot clears runtime overlays and costs
nothing. If you restart SystemUI without a reboot, use the module's guarded
helper rather than an unguarded `kill -9`, which bypasses the 3-restarts-in-
600-seconds budget and cannot create the disable marker:

```bash
MODDIR=/data/adb/modules/smoothrom300-allinone
SROM_LOG_FILE=/cache/smoothrom_v300_allinone.log
. "$MODDIR/system/bin/srom_lib.sh"
srom_restart_sysui
```

List the remaining backups:

```bash
ls -l /data/adb/smoothrom/backup/
```

For each remaining `srom300_theme.<key>` or `srom300_gestures.<key>` file,
write its saved value back to Secure Settings. Read the file into a variable
and pass it directly — the same approach as the library's
`srom_setting_write()`; do not wrap `cat` inside the `settings` argument, and
do not `eval` the value:

```bash
v=$(cat /data/adb/smoothrom/backup/srom300_theme.<key> 2>/dev/null)
case "$v" in
  ''|null) settings delete secure '<key>' ;;
  *)       settings put secure '<key>' "$v" ;;
esac
```

Delete the backup file only after the write succeeds:

```bash
rm -f /data/adb/smoothrom/backup/srom300_theme.<key>
```

For each remaining `backup/dynamic.<overlay-id>` marker, re-enable the overlay
only if the ID still exists in `cmd overlay list`. Match the SDK-specific form
used by `srom_enable_id()`:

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

Reboot after restore. Do not delete `/data/adb/smoothrom` while any backup or
marker file remains. Once `backup/` is empty and no opt-out state is needed,
the directory can be removed:

```bash
ls -A /data/adb/smoothrom/backup/   # must be empty first
rm -rf /data/adb/smoothrom
```

## Rollback to stable v3.0.1

- Annotated tag `v3.0.1` object:
  `9849e8fc7db0dd3d7f337272c08fdc6581997b8f`
- Tag target commit:
  `45f6403e15078b5ce08c3ae4f24681985218fa5e`
- Tag `VERSION=3.0.1`
- Tag `EXPECTED_SHA256=931636171ed15c8353fba169cce413daf394b57223191fb8099ac263c718a6b6`
- Rebuilt artifact: `2020927` bytes, `32` entries

There is no GitHub release object or asset for `v3.0.1` (only `v3.1.0`
pre-release and `v3.0.0` Latest exist). The tag CI run `47991049097` built
reproducibly, then failed `make test` on two checks (stale module name
`SmoothROM v3.0.0 ALL-IN-ONE (Liquid Glass Pro)` and Android 16 release-note
qualification); upload and publish were skipped. The tag rebuild is therefore
the authoritative source for the `v3.0.1` rollback hash; do not republish,
retag, or create a GitHub release for it. Build the rollback ZIP from tag
`v3.0.1` and verify the hash, or use a retained local copy matching the hash:

```sh
make build VERSION=3.0.1
make reproducibility-check VERSION=3.0.1
make verify-release VERSION=3.0.1
sha256sum LXX521_SmoothROM_v3.0.1_ALL_IN_ONE_KSU.zip
```

Then follow the remove → reboot → install → reboot sequence. Cross-manager
moves (KernelSU family to Magisk or back) also require removing the module
first.

## Troubleshooting

### Overlays not disabled after uninstall

In a root shell:

```bash
cmd overlay list | grep 'com.android.shell:srom300'
cmd overlay list | sed -n \
  -e 's/^\[x\][[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  -e 's/^\[ \][[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  -e 's/^---[[:space:]]*com\.android\.shell:\(srom300_[^ ]*\).*/\1/p' \
  | while read -r ov; do cmd overlay disable "$ov" 2>/dev/null; done
```

Reboot to clear runtime overlay state. Check
`/cache/smoothrom_v300_allinone.log` for the `removed <overlay>` lines and any
errors; rotated `.log.1` / `.log.2` files are earlier log output only and hold
no restorable overlay state.

### Settings not restored

Check `/data/adb/smoothrom/backup/`. Missing backup files mean the pre-install
value was not captured (or was already restored). Remaining files mean the
restore failed or the hook did not run; restore them with the manual command
above and inspect the log for `failed`.

### Module still present or skipped after reinstall

A leftover `disable` marker disables the module; remove it only after fixing
the cause, or uninstall and remove the module directory. On reinstall,
`disabled.conf` and `gestures.conf` under `/data/adb/smoothrom` persist by
design. Edit `disabled.conf` line by line to re-enable a specific pack; do not
delete the whole file blindly, because that clears every opt-out at once.
Delete the state directory only after `backup/` is empty and the opt-out state
is no longer wanted.

## Support

Report issues with:

- Device model and Android SDK
- Root manager and version
- Installed version from `/data/adb/modules/smoothrom300-allinone/module.prop`
  and ZIP SHA-256
- Relevant lines from `/cache/smoothrom_v300_allinone.log`
- Steps to reproduce
