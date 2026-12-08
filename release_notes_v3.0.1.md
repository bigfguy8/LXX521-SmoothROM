# SmoothROM v3.0.1 "Fresh Start" — Release Notes

**Release date:** 2026-12-07
**Module ID:** `smoothrom300-allinone`
**Version:** v3.0.1 (`versionCode=3010`)
**Device:** LAVA LXX521 (MediaTek MT6878)
**Firmware:** stock `SW_V13` (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`)
**Root:** KernelSU-Next

## Overview

SmoothROM v3.0.1 is a single systemless ALL-IN-ONE KernelSU-Next module.
It applies runtime resource overlays (RRO) that recolor existing framework and
SystemUI resources, and adds original wallpapers, tones, and a boot animation.
It does not write, remount, or modify firmware partitions.

The visual packs are **resource tints**. Names such as “Dynamic Island”,
“live activities”, “charging”, and “edge lighting” describe groups of existing
UI elements whose colors are changed; they do not add new SystemUI features,
new animations, or hardware capabilities.

## On-device validation results (LXX521, SW_V13)

v3.0.0 was installed and validated on the physical device. Two defects were
found and are fixed in v3.0.1:

1. **Boot-time application race.** KernelSU-Next can execute `service.sh`
   before system_server serves `cmd overlay` (observed: service exec at +3.9 s,
   overlay service up at +7 s). v3.0.0's `srom_init` gated on the overlay
   service *before* waiting for boot completion and exited silently, so no
   overlays were applied on that boot. v3.0.1 waits for boot completion first
   and retries the overlay-service gate for up to ~60 s.
2. **Dimension overrides are impossible on this firmware.** `cmd overlay
   fabricate` on SW_V13 rejects every encoded type below 16
   (`Error: dataType is out of range of [16, 31]`), so `TYPE_DIMENSION`
   (0x05) overrides cannot be fabricated at runtime. All five v3.0.0
   dimension overrides failed on-device with that error. v3.0.1 removes them
   and ships colour overlays only. Integer-typed dimension rewrites were
   rejected as a fix because raw integer values are interpreted as pixels and
   reintroduce the original v2.9 defect.

Also fixed: the uninstall hook and service now set their log path before
loading the library, so the documented log
(`/cache/smoothrom_v300_allinone.log`) is the one actually written.

## What’s included

- **103 fabricated colour overlay definitions** covering **96 distinct
  framework and SystemUI colour resources on LXX521 SW_V13**; 7 colour targets
  absent from that firmware are skipped and logged.
- **Eight selectable palettes:** `ios`, `crystal`, `frosted`, `neon`, `aqua`,
  `minimal`, `aurora`, `sunrise`.
- **Framework and SystemUI colour tints** for the framework palette, status
  bar, Quick Settings / Control Center, notification surfaces, lock screen,
  dialogs, volume panel, power menu, brightness controls, battery/charging
  indicators, navigation handle, and related surfaces.
- **6 original wallpapers** (1080×2400 JPEG).
- **5 original tones** (Ogg Vorbis: ringtone, notifications, alarm).
- **Boot animation:** 720×1600, 36 JPEG frames, 12 fps (3 seconds).
- **Opt-in gestures** via `/data/adb/smoothrom/gestures.conf` (`ENABLE=1`).
- **Per-pack opt-out** via `/data/adb/smoothrom/disabled.conf`.
- **State restoration:** the dynamic-palette overlays disabled by the palette
  pack are recorded and re-enabled on uninstall or palette opt-out.
- **Upgrade migration:** superseded v2.4.x–v2.9.x module IDs (including the
  v2.9 `smoothrom250-allinone` directory) are scheduled for removal by the
  installer; orphaned v2.4–v2.9 settings backups are adopted only when the
  live value still matches what the old module applied.

## What this module does not do

- It does not add Dynamic Island, live-activity, charging-animation, or
  edge-lighting features. It only changes colors of resources that already
  exist in the installed firmware.
- It does **not** override dimension resources (navigation-bar height, corner
  radii). This firmware's overlay fabricate API cannot create
  `TYPE_DIMENSION` values.

## Requirements

- LAVA LXX521 on stock `SW_V13` firmware
- Android 15 (SDK 35); the installer rejects older SDKs
- KernelSU-Next. Magisk is not tested.

## Install

1. Download `LXX521_SmoothROM_v3.0.1_ALL_IN_ONE_KSU.zip`, its `.sha256`
   sidecar, and `SHA256SUMS.txt`.
2. Verify the archive:
   ```sh
   sha256sum -c SHA256SUMS.txt
   ```
3. Open KernelSU Manager → Modules → Install from storage.
4. Select the ZIP, install, and reboot.
5. The first boot may restart SystemUI once while overlays are applied.

## Upgrade, rollback, and uninstall

- **Upgrade from v2.4.x through v3.0.0:** install v3.0.1 over the old module
  and reboot. Superseded module IDs are scheduled for removal at
  post-fs-data; their uninstall hooks restore legacy theme and gesture backups
  before v3 applies its own settings. Orphaned `srom240_theme.*`,
  `srom240_gestures.*`, `srom280_gestures.*`, and `srom290_gestures.*`
  backups are adopted on the next boot only when the live value still matches
  what the old module applied.
- **Rollback:** uninstall v3.0.1, reboot, install the previous ZIP, and reboot.
- **Uninstall:** remove the module in KernelSU Manager and reboot. The hook
  disables `srom300_*` overlays, restores backed-up theme and gesture settings,
  re-enables the dynamic-palette overlays that SmoothROM disabled, and keeps
  shared-storage media. State files under `/data/adb/smoothrom` may remain.

## Recovery

- **System boots, UI misbehaves:** open KernelSU Manager, disable or remove
  `smoothrom300-allinone`, and reboot. Prefer **remove** over disable when you
  want the uninstall hook to restore the theme source, gesture settings, and
  dynamic-palette overlays.
- **System does not boot:** use the safe-mode or module-disable procedure
  supported by your KernelSU-Next build (for example, creating
  `/data/adb/modules/smoothrom300-allinone/disable` from an ADB shell or
  recovery environment with `/data` mounted), then reboot. Removing the module
  directory and rebooting is the fallback; runtime overlays do not survive a
  reboot, but Secure Settings changes may need manual restoration.
- **Manual settings recovery:** pre-change values and enabled-overlay markers
  are stored as plain text under `/data/adb/smoothrom/backup/`
  (`srom300_theme.*`, `srom300_gestures.*`, `dynamic.*`). Keep that directory
  until you have confirmed the device is stable.
- **Old release:** reinstall the previous v2.x ZIP only after removing v3.0.1.
  Superseded modules restore their own legacy backups when KernelSU runs their
  uninstall hooks; if a hook was interrupted, v3.0.1 adopts the orphaned
  legacy backups on its next boot without overwriting values the user changed
  afterwards.

## Artifact

| File | Purpose |
|---|---|
| `LXX521_SmoothROM_v3.0.1_ALL_IN_ONE_KSU.zip` | Module, overlays, media, boot animation |
| `LXX521_SmoothROM_v3.0.1_ALL_IN_ONE_KSU.zip.sha256` | Sidecar checksum |
| `SHA256SUMS.txt` | Release checksum manifest |

**SHA-256:** `931636171ed15c8353fba169cce413daf394b57223191fb8099ac263c718a6b6`

**Size:** `2020927` bytes

No firmware image, `init_boot`, APK, keystore, or flashing script is included.

## Verify and build

```sh
sha256sum -c SHA256SUMS.txt

make lint
make build
make test
make sums
make check
make verify-release
```

`make build` uses a deterministic ZIP builder: sorted entries, fixed
timestamps, normalized Unix modes (`0755` directories/scripts, `0644` other
files), and stored entries. Two clean builds must produce the same SHA-256.
`EXPECTED_SHA256` records the audited hash; `make verify-release` fails if a
rebuild differs. The release workflow runs the reproducibility check, tests,
ZIP checks, and the expected-hash gate before publishing.

## Known limitations

- Effects are limited to recoloring resources exposed by the installed
  firmware. On LXX521 SW_V13, 96 of the 103 colour overlay definitions
  resolve; the 7 absent colour targets are skipped. They are not new
  SystemUI features or animations.
- Dimension overrides are not supported: the firmware's `cmd overlay
  fabricate` API rejects `TYPE_DIMENSION` (type IDs must be 16–31).
- Runtime overlays are re-created on every boot by `service.sh`; they do not
  survive a reboot on their own on this firmware.
- Android 16 is untested; resource availability may differ.
- Fonts and icons are optional documentation-only slots and are not bundled.
- Shared-storage wallpapers and tones are intentionally kept on uninstall.
- State files under `/data/adb/smoothrom` may remain after uninstall.
- Uninstall restores the settings values captured before installation; if the
  user changes those settings while the module is installed, the backed-up
  value takes precedence.
- SystemUI is restarted when changes are applied; expect a brief visual reload.
- No OTA survival guarantee.

## Safety

- No `/system`, `/vendor`, or `/product` writes.
- No remounts, `setenforce`, `resetprop`, `dd`, or firmware flashing.
