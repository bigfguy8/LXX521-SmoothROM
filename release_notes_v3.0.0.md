# SmoothROM v3.0.0 "Fresh Start" — Release Notes

**Date:** 2026-12-07
**Branch:** `main`
**Module ID:** `smoothrom300-allinone`
**Target:** LAVA LXX521 (MT6878), Android 15 / SDK 35,
build `LAVA_LXX521_SW_V13_HW_V1.0_20260811`

---

## What's New in v3.0.0 "Fresh Start"

### One module, one artifact
- Single ALL-IN-ONE KernelSU module: `smoothrom300-allinone`
- No split modules and no separate APK installation step
- Automatic removal of superseded v2.4.x / v2.5.x module IDs on install

### Liquid Glass Pro
- **109 runtime RRO overlays** covering the framework palette and SystemUI
- Dynamic Island notifications, floating glass panels, live activity cards
- Immersive lock screen, glass Control Center, status bar, and dialogs
- Charging animations, edge lighting, premium volume HUD
- Customizable translucent navigation bar and rounded dimensions
- **Eight styles:** `ios`, `crystal`, `frosted`, `neon`, `aqua`, `minimal`,
  `aurora`, `sunrise`

### Media and extras
- **6 original wallpapers**
- **5 original tones** (ringtones, notifications, alarms)
- **Boot animation** (720x1600, 30fps)
- **Opt-in gestures** via `/data/adb/smoothrom/gestures.conf` (`ENABLE=1`)
- **Per-pack opt-out** via `/data/adb/smoothrom/disabled.conf`

### Systemless and safe
- No `/system`, `/vendor`, or `/product` writes
- No remounts, `setenforce`, `resetprop`, `dd`, or firmware flashing
- EROFS safe
- Secure Settings (dynamic-palette source and opt-in gestures) are backed up
  before being changed

---

## Artifact

| Package | Description |
|---------|-------------|
| `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip` | Module, overlays, wallpapers, tones, boot animation, gestures |
| `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip.sha256` | Sidecar checksum |
| `SHA256SUMS.txt` | Release checksum manifest |

No firmware image, init_boot, or flashing script is included.

---

## Requirements

- LAVA LXX521 on stock SW_V13 firmware
- Android 15 (SDK 35); Android 16 is best-effort
- KernelSU-Next

---

## Install

1. Verify the archive:
   ```sh
   sha256sum -c SHA256SUMS.txt
   ```
2. Copy the ZIP to the phone.
3. KernelSU Manager -> Modules -> Install from storage.
4. Select the ZIP, install, and reboot.

## Upgrade / Rollback / Uninstall

- **Upgrade:** install v3.0.0 over the previous version and reboot.
- **Rollback:** uninstall v3.0.0, install the previous ZIP, and reboot.
- **Uninstall:** remove the module in KernelSU Manager and reboot. The uninstall
  hook disables the module's overlays, restores settings it changed, and keeps
  shared-storage wallpapers and tones.

---

## Build and Test

```sh
make lint      # shellcheck + syntax
make build     # one ALL-IN-ONE ZIP + sidecar checksum
make test      # static, palette, overlay, simulation, lifecycle
make sums      # SHA256SUMS.txt
make check     # ZIP layout, metadata, permissions, assets, secrets
make release   # build + test + sums + check
```

The test suite covers:

- module metadata, version, migration list, and shared-library contract
- palette completeness for all eight styles
- overlay name uniqueness and conflicting shared-resource detection
- mocked runtime: overlay fabrication, idempotency, prefix cleanup,
  `disabled.conf`, and theme/gesture backup and restore
- end-to-end install, upgrade, uninstall, and rollback against the real ZIP
- ZIP integrity, embedded library hash, permissions, assets, checksums, and
  secret scans

---

## Notes

- Overlays are runtime RROs; no APK is signed or installed.
- Gestures are inactive by default.
- Wallpapers and tones are copied additively and kept on uninstall.

## Disclaimer

Unofficial KernelSU customization for the Lava LXX521. Not affiliated with
Lava, MediaTek, or Google. Use at your own risk. No system partitions are
modified.
