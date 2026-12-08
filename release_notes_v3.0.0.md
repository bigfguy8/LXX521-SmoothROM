# SmoothROM v3.0.0 "Fresh Start" — Release Notes

> **Superseded by v3.0.1** — on-device validation found that v3.0.0's
> dimension overrides cannot be fabricated by this firmware's overlay API
> (`cmd overlay fabricate` rejects type IDs below 16) and that `service.sh`
> could run before the overlay service was available and silently apply
> nothing. Install **v3.0.1** instead; the notes below are retained for the
> historical v3.0.0 release.

**Release date:** 2026-12-07
**Module ID:** `smoothrom300-allinone`
**Version:** v3.0.0 (`versionCode=3000`)
**Device:** LAVA LXX521 (MediaTek MT6878)
**Firmware:** stock `SW_V13` (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`)
**Root:** KernelSU-Next

## Overview

SmoothROM v3.0.0 is a single systemless ALL-IN-ONE KernelSU-Next module.
It applies runtime resource overlays (RRO) that recolor existing framework and
SystemUI resources, overrides five dimension resources, and adds original
wallpapers, tones, and a boot animation. It does not write, remount, or modify
firmware partitions.

The visual packs are **resource tints**. Names such as “Dynamic Island”,
“live activities”, “charging”, and “edge lighting” describe groups of existing
UI elements whose colors are changed; they do not add new SystemUI features,
new animations, or hardware capabilities.

## What’s included

- **Up to 108 fabricated runtime RRO overlay definitions** covering **103
  distinct framework and SystemUI resources**. **101 resolve on LXX521
  SW_V13**; 7 colour targets absent from that firmware are skipped.
  - 103 colour overlay definitions.
  - 5 dimension overlays.
- **Eight selectable palettes:** `ios`, `crystal`, `frosted`, `neon`, `aqua`,
  `minimal`, `aurora`, `sunrise`.
- **Framework and SystemUI colour tints** for the framework palette, status
  bar, Quick Settings / Control Center, notification surfaces, lock screen,
  dialogs, volume panel, power menu, brightness controls, battery/charging
  indicators, navigation handle, and related surfaces.
- **Five dimension overrides:** navigation-bar height (72dp), notification
  corner radius (28dp), and Quick Settings, dialog, and volume-slider corner
  radii (24dp). Values are fabricated as Android `TYPE_DIMENSION` values.
- **6 original wallpapers** (1080×2400 JPEG).
- **5 original tones** (Ogg Vorbis: ringtone, notifications, alarm).
- **Boot animation:** 720×1600, 36 JPEG frames, 12 fps (3 seconds).
- **Opt-in gestures** via `/data/adb/smoothrom/gestures.conf` (`ENABLE=1`).
- **Per-pack opt-out** via `/data/adb/smoothrom/disabled.conf`.
- **State restoration:** the dynamic-palette overlays disabled by the palette
  pack are recorded and re-enabled on uninstall or palette opt-out.

## What this module does not do

- It does not add Dynamic Island, live-activity, charging-animation, or
  edge-lighting features. It only changes colors of resources that already
  exist in the installed firmware.
- It does not provide adaptive wallpaper-derived colors. The palette pack
  deliberately clears the wallpaper color source so the selected static
  palette is deterministic, and restores the original setting on uninstall.
- It does not install an APK, framework JAR, kernel module, or firmware image.
- It does not support devices or firmware other than the LAVA LXX521 on stock
  `SW_V13`.

## Compatibility

- LAVA LXX521 on stock **SW_V13** firmware
  (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`).
- Android 15 / **SDK 35** is the primary, documented target. The installer
  requires SDK 35 or newer.
- Android 16 / SDK 36 is **best-effort and untested**. Resources that are
  absent on the installed firmware are skipped.
- KernelSU-Next. Magisk is not tested.
- Other devices and firmware are unsupported.
- No OTA survival guarantee; reinstall after a ROM update.

## Install

1. Download the ZIP, its `.sha256` sidecar, and `SHA256SUMS.txt`.
2. Verify:
   ```sh
   sha256sum -c SHA256SUMS.txt
   ```
3. Open KernelSU Manager → Modules → Install from storage.
4. Select the ZIP, install, and reboot.
5. The first boot may restart SystemUI once while overlays are applied.

## Upgrade, rollback, and uninstall

- **Upgrade from v2.4.x through v2.9.x:** install v3.0.0 over the old module
  and reboot. Superseded module IDs are scheduled for removal at
  post-fs-data; their uninstall hooks restore legacy theme and gesture backups
  before v3 applies its own settings.
- **Upgrade from v3.0.0:** reinstall the ZIP and reboot. Overlay application is
  idempotent.
- **Rollback:** uninstall v3.0.0, reboot, install the previous ZIP, and reboot.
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
  directory and rebooting is the fallback; the module's runtime overlays do not
  survive a reboot, but Secure Settings changes may need manual restoration.
- **Manual settings recovery:** pre-change values and enabled-overlay markers
  are stored as plain text under `/data/adb/smoothrom/backup/`
  (`srom300_theme.*`, `srom300_gestures.*`, `dynamic.*`). Keep that directory
  until you have confirmed the device is stable.
- **Old release:** reinstall the previous v2.x ZIP only after removing v3.0.0.
  Superseded modules restore their own legacy backups when KernelSU runs their
  uninstall hooks; if a hook was interrupted, v3.0.0 adopts the orphaned
  `srom240_theme.*`, `srom240_gestures.*`, `srom280_gestures.*`, and
  `srom290_gestures.*` backups on its next boot without overwriting values the
  user changed afterwards.

## Artifact

| File | Purpose |
|---|---|
| `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip` | Module, overlays, media, boot animation |
| `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip.sha256` | Sidecar checksum |
| `SHA256SUMS.txt` | Release checksum manifest |

**SHA-256:** `39a813a84253b279af4eb876b3a190a338501abba8776f230d58555b472e94c5`

**Size:** `2023434` bytes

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
  firmware and overriding the five listed dimensions. On LXX521 SW_V13, 101 of
  the 108 overlay definitions resolve; the 7 absent colour targets are
  skipped. They are not new SystemUI features or animations.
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
- No system app or framework payload.
- Remove the module before major ROM updates and keep the previous release ZIP
  available for rollback.

## Disclaimer

Unofficial KernelSU-Next customization for the LAVA LXX521. Not affiliated
with Lava, MediaTek, or Google. Use at your own risk.
