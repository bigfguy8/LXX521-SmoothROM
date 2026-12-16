# SmoothROM v2.4.0 — iOS Experience Edition

**Release date:** 2026-12-06
**Branch:** `ios-experience-edition` (from `v2.3.1-polish`)
**Device target:** Lava Play Ultra 5G — LXX521 / MediaTek MT6878 (Dimensity 7300)
**Android target:** Android 15 (SDK 35) primary; Android 16 (SDK 36+) preliminary

---

## Important: v2.3.0 / v2.3.1 were broken and are superseded

The previously published `LXX521_SmoothROM_v2.3.0_SystemUI_Ultimate_KSU.zip`
(314 bytes, only empty `system/` folders) and
`LXX521_SmoothROM_v2.3.1_SystemUI_Ultimate_KSU.zip` (205 bytes, only a
35-byte `service.sh`) were **empty/broken packages**. They are superseded by
v2.4.0. **Do not install the v2.3.x ZIPs.**

v2.4.0 is rebuilt from source with a verified module layout and a real
`service.sh`, `customize.sh`, `uninstall.sh` and shared library in every ZIP.

---

## What's new

| Area | Delivered |
|---|---|
| SystemUI | iOS-blue palette and glass surfaces for SystemUI + framework (11 overlays) |
| Lock screen | Clock, PIN/pattern, lock icon, shortcut and hint colours (9 overlays) |
| Status bar | Clock, icon, notification-icon, network and bar-background colours (4 overlays) |
| Control Center | QS tiles, active icons, dialog buttons, shade, notification text (6 overlays) |
| Battery | Battery/charging icon, text, tint and animation colours (6 overlays) |
| Wallpapers | Six original gradient wallpapers (1080×2400), copied to shared storage |
| Sounds | Five original tones: chime, pop, tick, ringtone, alarm |
| Boot animation | Original 720×1600 wordmark animation (`bootanimation.zip`) |
| Gestures | Opt-in Secure Settings only; backed up and restored on uninstall |
| Packaging | ALL-IN-ONE + eight individually removable modules, `SHA256SUMS.txt` |

All 36 colour overlays are fabricated at runtime with
`cmd overlay fabricate` and gated with `cmd overlay lookup`, so a resource that
does not exist on the installed firmware is skipped instead of guessed.
Nothing in `/system`, `/vendor` or `/product` is written or remounted.

---

## Artifacts

| ZIP | Size | SHA-256 |
|---|---|---|
| `LXX521_SmoothROM_v2.4.0_ALL_IN_ONE_KSU.zip` | 1.8 MB | `62bb883146679a16107b7c5802f668f6320aba3be004910ca18aea4a37eebd6a` |
| `LXX521_SmoothROM_v2.4.0_SystemUI_Ultimate_KSU.zip` | 8 KB | `38a7240e16a394dda259c530e200fb3fe09599685deab1576a8ea87c050ec5d0` |
| `LXX521_SmoothROM_v2.4.0_iOS_LockScreen_KSU.zip` | 8 KB | `50f77c2bc9f22cd069d8b05cc17bb60ac3e703a1f85a70bf9936bfd7c362d224` |
| `LXX521_SmoothROM_v2.4.0_iOS_StatusBar_KSU.zip` | 8 KB | `171a9df6bab86e51ee5dbb438a79f0fb9643bebb2835eb423ca83e17acdf0b9a` |
| `LXX521_SmoothROM_v2.4.0_iOS_ControlCenter_KSU.zip` | 8 KB | `0ae74b837aedf74c07a9b08b5bad140db0fe4009b618d25e3cdb0ba25559242b` |
| `LXX521_SmoothROM_v2.4.0_iOS_Battery_KSU.zip` | 8 KB | `639356d3bd6bbd9dc4079d7e2816418a9d88636a128847f0f4dea057e4098bca` |
| `LXX521_SmoothROM_v2.4.0_iOS_Visual_Assets_KSU.zip` | 374 KB | `b4dcc47d95bd098466f669db7c1d1637552233e71ef1594a8ab512ce149dfe3c` |
| `LXX521_SmoothROM_v2.4.0_iOS_Sounds_BootAnimation_KSU.zip` | 1.4 MB | `a0d4bc5b69b18e079a30e06e9cda59afa9bbc4803338f197805cb62ab755eec8` |
| `LXX521_SmoothROM_v2.4.0_iOS_Gestures_KSU.zip` | 9 KB | `95480b00b49a3c92b1ae6eb9fbad25de6433c1bde2d8956bb7fffe4defac96e5` |

`SHA256SUMS.txt` in the repository root covers all nine ZIPs.

---

## Installation

1. Verify the download:
   ```sh
   sha256sum -c SHA256SUMS.txt
   ```
2. Copy **either** the ALL-IN-ONE ZIP **or** the individual modules you want to
   the device.
3. KernelSU / KernelSU-Next Manager → **Modules** → **Install from storage** →
   select the ZIP → reboot.

Installing individual modules on top of the ALL-IN-ONE build is safe: they
share identical overlay names and the library skips overlays that already have
the correct value, so no duplicates are created.

### Optional components

* **Wallpapers** — after reboot, also available in
  `/sdcard/Pictures/SmoothROM/Wallpapers/` (files are never deleted).
* **Sounds** — copied to `/sdcard/Ringtones`, `/sdcard/Notifications` and
  `/sdcard/Alarms`; select them in Settings.
* **Boot animation** — applied only when KernelSU's systemless overlay is
  active. If your setup does not overlay `/system`, the ZIP remains inert.
* **Fonts** — read `assets/fonts/README.md` inside the visual or ALL-IN-ONE ZIP.
  A matching `fonts.xml` is required; the installer refuses otherwise.
* **Icon pack** — Android icon packs are launcher features. Read
  `assets/icons/README.md`; no system partition is touched.
* **Gestures (opt-in)** — edit `/data/adb/smoothrom/gestures.conf`, set
  `ENABLE=1`, keep only the `secure:<key>=<value>` lines you want, and reboot.
  Every original value is backed up and restored when the module is removed.

---

## Upgrade

* **From v2.2.4 or earlier:** install v2.4.0 normally. v2.4.0 disables legacy
  `ios_glass_*` / `sysui_glass_*` overlays at boot, so only one overlay exists
  per resource. Pure-visual legacy modules (`smoothrom-glass-bundle`,
  `ios-glass-overlay`, `systemui-liquid-glass`) are scheduled for removal by
  the installer. The mixed `smoothrom-lxx521` module is **not** removed
  automatically because it also contains tuning scripts; the installer prints
  a warning. Uninstall it manually if you do not need those scripts.
* **From v2.3.x:** those packages were empty/broken. If a module directory
  exists, the installer schedules the known test IDs for removal. Install
  v2.4.0 cleanly afterwards.

## Rollback

1. Uninstall the v2.4.0 module in KernelSU (do **not** delete the module folder
   by hand; uninstall restores backed-up gesture settings and disables all
   `srom240_*` overlays).
2. Reinstall the previous release ZIP you want to return to.
3. Reboot.

The v2.2.4 ALL-IN-ONE ZIP is kept in `modules/all-in-one/` and was exercised by
the rollback test (see the integration audit).

## Uninstall

Uninstalling removes runtime overlays and restores gesture settings. It does
**not** delete wallpapers or tones copied to shared storage, so your files
remain available. Remove those manually if desired.

---

## Verification performed for this release

```
make clean && make build && make test && make check && make sums
```

* All nine ZIPs built, checksums generated, `zip -T` clean.
* Every ZIP contains `module.prop` (v2.4.0 / versionCode 2400),
  `service.sh`, `customize.sh`, `uninstall.sh` and
  `system/bin/srom_lib.sh` with executable bits.
* Static suite: shell syntax, metadata, shared-library contract, 36 unique
  overlay names/resources, safety guardrails, asset presence, opt-in gestures.
* Total `make test`: 191 checks. Mocked Android runtime: 36 overlays on first run, **0** duplicates on second
  run, missing resources skipped, legacy overlays disabled, gesture
  backup/restore verified.
* Mocked lifecycle: install → upgrade → uninstall → rollback to v2.2.4.

**Not performed:** installation or visual inspection on a physical LXX521.
No claim of measured visual or performance improvement is made. See
`DEVICE_COMPATIBILITY_v2.4.0.md` for the on-device checklist.

---

## Known limitations

* Firmware resource names differ between builds. Overlays are runtime-gated;
  resources absent from your firmware are logged as `skip` and have no effect.
* The boot animation needs KernelSU's systemless overlay for `/system`.
* Fonts require user-supplied files and a matching `fonts.xml`; this is
  deliberate to avoid boot failures.
* Icon packs are applied by a launcher that supports them.
* The ALL-IN-ONE ZIP does not include the v2.2.4 kernel/thermal tuning scripts;
  its scope is the iOS Experience visual and media ecosystem.

---

## Files

* `SHA256SUMS.txt` — checksums for every v2.4.0 ZIP
* `INTEGRATION_AUDIT_v2.4.0_iOS_EXPERIENCE.md` — build, conflict and safety audit
* `DEVICE_COMPATIBILITY_v2.4.0.md` — compatibility matrix and on-device checklist
* `lib/srom_lib.sh` — shared runtime library (overlay packs, gating, settings)
* `tests/` — static, runtime-simulation and lifecycle tests
* `tools/` — generators for the bundled wallpapers, tones and boot animation
