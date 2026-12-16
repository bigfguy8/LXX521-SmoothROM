# SmoothROM v2.5.0 "Liquid Glass" — Release Notes

**Date:** 2026-12-06
**Branch:** `ios-ultimate-systemui-v250`
**Target:** LAVA LXX521 (MT6878), Android 15 / SDK 35, build `LAVA_LXX521_SW_V13_HW_V1.0_20260811`

---

## What's New

### Seven Selectable Liquid Glass Themes
A complete design system with light + dark variants, switchable at runtime:

| Style | Character | Primary (light) | Primary (dark) |
|-------|-----------|-----------------|----------------|
| **iOS** | Apple blue, navy glass | `#0A6FD6` | `#4AA3FF` |
| **Crystal** | Ice-white, pale blue | `#1F7AE0` | `#6FB8FF` |
| **Frosted** | Layered grey-blue glass | `#4A6E96` | `#8FB4D9` |
| **Neon** | Dark glass, cyan/purple | `#0088A8` | `#22E6FF` |
| **Aqua** | Blue-green liquid | `#0087A8` | `#4FD8E8` |
| **Minimal** | Black/white/graphite | `#1A1A1A` | `#F2F2F2` |
| **Aurora** | Purple/teal gradient | `#5B4BD6` | `#9C8CFF` |

**Switch:** edit `/data/adb/smoothrom/style.conf` (`STYLE=ios|crystal|frosted|neon|aqua|minimal|aurora`) and reboot, or reinstall the module.

### Full SystemUI Coverage (76 Verified Colour Overlays)
- **Framework Material 3 palette** (44 light/dark pairs): surfaces, containers, primary/secondary/tertiary, on-colours, outlines — propagates to SystemUI, Settings, all Material 3 apps
- **Notification shade/cards**: ripple + focus accent (alpha blue)
- **Control Center**: tile ripple accent
- **Status bar**: network-speed label only (clock/icons left to firmware light-bar controller)
- **Lock screen**: shadow, user-switcher glass, PIN focus ring, avatar
- **Volume panel**: dark glass background in both modes
- **Power menu**: dark glass grid/lite backgrounds, white text
- **Brightness slider**: accent overlay
- **Navigation bar**: corrected handle colours (dark handle on light surfaces, light handle on dark)
- **System dialogs**: accent + backgrounds for both light and dark modes

### Safety & Compatibility
- **Zero invented resource names** — every overlay targets a resource verified on this firmware with `cmd overlay lookup`
- **No dimensions/drawables** — `cmd overlay fabricate` only accepts value types 16–31 (colours/ints/bools)
- **Clock contrast preserved** — removed v2.4.1's forced `#F2F7FF`; firmware light-bar controller works correctly
- **Nav handle fixed** — v2.4.1 inverted colours; now correct
- **Dynamic palette disabled** — `com.android.systemui:neutral/accent/dynamic` disabled so static palette is deterministic
- **Legacy cleanup** — `srom240_*`, `srom241_*`, `ios_glass_*`, `sysui_glass_*` overlays disabled on first run
- **Per-pack opt-out** — add pack name to `/data/adb/smoothrom/disabled.conf` to disable
- **Backups & rollback** — secure settings backed up before change; uninstall restores them
- **No auto-reboot** — user must approve any reboot

---

## Artifacts

| Package | SHA-256 |
|---------|---------|
| `LXX521_SmoothROM_v2.5.0_ALL_IN_ONE_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_SystemUI_Ultimate_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_LockScreen_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_StatusBar_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_ControlCenter_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_Battery_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_Visual_Assets_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_Sounds_BootAnimation_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_Gestures_KSU.zip` | *see SHA256SUMS.txt* |

Full checksums in `SHA256SUMS.txt`.

---

## Changelog from v2.4.1

| Category | Change |
|----------|--------|
| **Palette** | New `srom_style_load()` with 7 selectable styles; 44 framework light/dark pairs |
| **Overlays** | Prefix `srom250_*`; 76 total (was 29 `srom240_*`) |
| **Status bar** | Removed forced clock colour; only network-speed label tinted |
| **Nav bar** | Fixed handle colours (dark-on-light, light-on-dark) |
| **SystemUI restart** | Uses `kill -9` (reliable) instead of `am force-stop` (no-op) |
| **Legacy cleanup** | Disables `srom240_*`, `srom241_*`, `ios_glass_*`, `sysui_glass_*` on first run |
| **Dynamic palette** | Disables `com.android.systemui:neutral/accent/dynamic` |
| **Packs** | New: palette, notifications, volume, power, brightness, navbar, dialogs |
| **Tests** | All simulation/lifecycle/check tests updated for v2.5.0 |
| **Makefile** | Version 2.5.0, 9 ZIPs, `srom250_*` naming |

---

## Installation

### Prerequisites
- LAVA LXX521 (MT6878), Android 15 (SDK 35), build `LAVA_LXX521_SW_V13_HW_V1.0_20260811`
- KernelSU-Next (tested with 3.4.2) or Magisk/APatch with RRO support
- Root access granted to the module installer

### Choose One Package

| Package | Contents | Use When |
|---------|----------|----------|
| `..._ALL_IN_ONE_KSU.zip` | All packs + 6 wallpapers + 5 tones + boot animation + gestures | You want everything |
| `..._SystemUI_Ultimate_KSU.zip` | Framework palette + SystemUI/notification/CC/volume/power/brightness/navbar/dialog accents | Full colour system |
| `..._iOS_LockScreen_KSU.zip` | Lock screen accents only | Only want lock screen |
| `..._iOS_StatusBar_KSU.zip` | Status bar network-speed accent | Only want status bar |
| `..._iOS_ControlCenter_KSU.zip` | Control Center tile ripple | Only want CC |
| `..._iOS_Battery_KSU.zip` | Battery saver accent | Only want battery |
| `..._iOS_Visual_Assets_KSU.zip` | Wallpapers, fonts, icons | Visual assets only |
| `..._iOS_Sounds_BootAnimation_KSU.zip` | Tones + boot animation | Media only |
| `..._iOS_Gestures_KSU.zip` | Opt-in gesture config | Gestures only |

### Install (KernelSU app or recovery)
1. Flash the chosen `.zip` via KernelSU module install, or place in `/data/adb/modules/` and reboot.
2. On first boot, the module will:
   - Disable legacy `srom240_*`, `srom241_*`, `ios_glass_*`, `sysui_glass_*` overlays
   - Disable dynamic palette overlays (`neutral`, `accent`, `dynamic`)
   - Apply the selected style palette (default: `ios`)
   - Copy wallpapers/tones to shared storage (ALL-IN-ONE only)
   - Restart SystemUI via `kill -9` (not `am force-stop`, which is a no-op on this firmware)
3. **Reboot once** to commit any staged v2.4.1 update and clear inert test overlays.
4. **Optional:** Change style via `/data/adb/smoothrom/style.conf` (`STYLE=ios|crystal|frosted|neon|aqua|minimal|aurora`), then reinstall or reboot.

### Switch Style After Install
```sh
# On device (Termux, adb shell, or KernelSU terminal)
echo "STYLE=crystal" > /data/adb/smoothrom/style.conf
# Reboot or reinstall the module to apply
```

### Disable a Pack
```sh
echo "notifications" >> /data/adb/smoothrom/disabled.conf
# Reboot or reinstall
```

---

## Upgrading from v2.4.1

1. Install the v2.5.0 ALL-IN-ONE (or individual packs) **over** the existing v2.4.1 modules.
2. The v2.5.0 customize.sh will:
   - Schedule removal of stale v2.3.x modules
   - Detect any v2.4.1 individual modules and schedule their removal (they would re-enable old `srom240_*` overlays)
   - Leave the pending v2.4.1 ALL-IN-ONE `update` marker alone — it commits on next reboot
3. Reboot. The v2.5.0 overlays (`srom250_*`) take effect; v2.4.1 overlays (`srom240_*`) are disabled.
4. To rollback: uninstall v2.5.0 modules, reboot. The v2.4.1 ALL-IN-ONE (staged as `update`) will resume control.

---

## Known Limitations

| Area | Limitation | Workaround / Phase |
|------|------------|-------------------|
| Real-time blur | No blur property on this firmware | Phase 2: signed RRO APK with blur drawables |
| Corner radius / tile shape | Dimensions/drawables not fabricate-able | Phase 2: real RRO APK + reboot |
| Lock clock typography | MTK resources absent | Phase 3: LSPosed / custom SystemUI |
| Dynamic island / spring animations | Requires code/layout changes | Phase 3: LSPosed hooks |
| Real-time blur/animations | No blur property/support evidence | Phase 3: LSPosed hooks |
| 90 Hz mode | Firmware only exposes 60/120 Hz | N/A |

---

## Artifacts

| File | SHA256 |
|------|--------|
| `LXX521_SmoothROM_v2.5.0_ALL_IN_ONE_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_SystemUI_Ultimate_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_LockScreen_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_StatusBar_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_ControlCenter_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_Battery_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_Visual_Assets_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_Sounds_BootAnimation_KSU.zip` | *see SHA256SUMS.txt* |
| `LXX521_SmoothROM_v2.5.0_iOS_Gestures_KSU.zip` | *see SHA256SUMS.txt* |

Full list in `SHA256SUMS.txt`.

---

## Documentation

- `COMPATIBILITY_REPORT_v2.5.0_LIQUID_GLASS.md` — full device/root/build/overlay analysis
- `RESOURCE_MAPPING_REPORT_v2.5.0.md` — all 76 overlay → resource mappings with verification notes
- `ADB_TEST_REPORT_v2.5.0.md` — pre-install validation evidence
- `PHASE2_RRO_BUILD_REPORT.md` — Phase 2 RRO APK build documentation
- `PHASE2_RRO_BUILD_REPORT.md` — Phase 2 RRO APK build documentation

---

## Credits

- Built and validated on physical LAVA LXX521 (MT6878) with KernelSU-Next 3.4.2
- Resource enumeration via `aapt2` 2.19, verified with `cmd overlay lookup`
- Design inspiration: Apple iOS Liquid Glass / Material 3 dynamic colour