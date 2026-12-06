# SmoothROM v2.5.0 "Liquid Glass" — Release Notes

**Date:** 2026-12-06  **Branch:** `ios-ultimate-systemui-v250`  **Target:** LAVA LXX521 (MT6878), Android 15 / SDK 35, build `LAVA_LXX521_SW_V13_HW_V1.0_20260811`

---

## What's new

### Seven selectable Liquid Glass colour themes
A complete design system with light + dark variants, switchable at runtime:

| Style | Character | Primary (light) | Primary (dark) |
|---|---|---|---|
| **iOS** | Apple blue, navy glass | `#0A6FD6` | `#4AA3FF` |
| **Crystal** | Ice-white, pale blue | `#1F7AE0` | `#6FB8FF` |
| **Frosted** | Layered grey-blue glass | `#4A6E96` | `#8FB4D9` |
| **Neon** | Dark glass, cyan/purple | `#0088A8` | `#22E6FF` |
| **Aqua** | Blue-green liquid | `#0087A8` | `#4FD8E8` |
| **Minimal** | Black/white/graphite | `#1A1A1A` | `#F2F2F2` |
| **Aurora** | Purple/teal gradient | `#5B4BD6` | `#9C8CFF` |

**Switch:** edit `/data/adb/smoothrom/style.conf` (`STYLE=ios|crystal|frosted|neon|aqua|minimal|aurora`) and reboot, or reinstall the module.

### Full SystemUI coverage (76 verified colour overlays)
- **Framework Material 3 palette** (44 resources): all `system_*_light` / `system_*_dark` pairs — surfaces, containers, primary/secondary/tertiary, on-colours, outlines. Propagates to SystemUI, Settings, and all Material 3 apps.
- **Notification shade/cards**: ripple + focus accent (alpha blue).
- **Control Center**: tile ripple accent.
- **Status bar**: network-speed label only (clock/icons left to firmware light-bar controller).
- **Lock screen**: shadow, user-switcher glass, PIN focus ring, avatar.
- **Volume panel**: dark glass background in both modes.
- **Power menu**: dark glass grid/lite backgrounds, white text.
- **Brightness slider**: accent overlay.
- **Navigation bar**: corrected handle colours (dark handle on light surfaces, light handle on dark).
- **System dialogs**: accent + backgrounds for both light and dark modes.

### Safety & compatibility
- **Zero invented resource names** — every overlay targets a resource verified on this firmware with `cmd overlay lookup`.
- **No dimensions/drawables** — `cmd overlay fabricate` on this build only accepts value types 16–31 (colours/ints/bools). Shape changes require a real RRO APK (Phase 2).
- **Clock contrast preserved** — removed v2.4.1's forced `#F2F7FF` clock colour; the firmware's light-bar controller now works correctly on both light and dark surfaces.
- **Nav handle fixed** — v2.4.1 set the dark handle to a light colour; now correct.
- **Dynamic palette disabled** — `com.android.systemui:neutral/accent/dynamic` are disabled so the static palette is deterministic.
- **Legacy cleanup** — `srom240_*`, `srom241_*`, `ios_glass_*`, `sysui_glass_*` overlays are disabled on first run.
- **Per-pack opt-out** — add pack name to `/data/adb/smoothrom/disabled.conf` to disable.
- **Backups & rollback** — secure settings backed up before change; uninstall restores them. Wallpapers/tones in shared storage are kept.
- **No auto-reboot** — user must approve any reboot.
- **No partition writes** — fully systemless, KernelSU modules only.

---

## Installation

### Prerequisites
- LAVA LXX521 (MT6878), Android 15 (SDK 35), build `LAVA_LXX521_SW_V13_HW_V1.0_20260811`
- KernelSU-Next (tested with 3.4.2) or Magisk/APatch with RRO support
- Root access granted to the module installer

### Choose one package

| Package | Contents | Use when |
|---|---|---|
| `LXX521_SmoothROM_v2.5.0_ALL_IN_ONE_KSU.zip` | All packs + 6 wallpapers + 5 tones + boot animation + gestures | You want everything in one module |
| `LXX521_SmoothROM_v2.5.0_SystemUI_Ultimate_KSU.zip` | Framework palette + SystemUI/notification/CC/volume/power/brightness/navbar/dialogs | You want the full colour system |
| `LXX521_SmoothROM_v2.5.0_iOS_LockScreen_KSU.zip` | Lock screen accents only | You only want lock screen |
| `LXX521_SmoothROM_v2.5.0_iOS_StatusBar_KSU.zip` | Status bar network-speed accent | You only want status bar |
| `LXX521_SmoothROM_v2.5.0_iOS_ControlCenter_KSU.zip` | Control Center tile ripple | You only want CC |
| `LXX521_SmoothROM_v2.5.0_iOS_Battery_KSU.zip` | Battery saver tint | You only want battery |
| `LXX521_SmoothROM_v2.5.0_iOS_Visual_Assets_KSU.zip` | Wallpapers, fonts, icons | Visual assets only |
| `LXX521_SmoothROM_v2.5.0_iOS_Sounds_BootAnimation_KSU.zip` | Tones + boot animation | Media only |
| `LXX521_SmoothROM_v2.5.0_iOS_Gestures_KSU.zip` | Opt-in gesture config | Gestures only |

### Install (KernelSU app or recovery)
1. Flash the chosen `.zip` via KernelSU module install, or place in `/data/adb/modules/` and reboot.
2. On first boot, the module will:
   - Disable any legacy `srom240_*`, `ios_glass_*`, `sysui_glass_*` overlays.
   - Disable the dynamic palette overlays (`neutral`, `accent`, `dynamic`).
   - Apply the selected style palette (default: `ios`).
   - Copy wallpapers/tones to shared storage (ALL-IN-ONE only).
   - Restart SystemUI via `kill -9` (not `am force-stop`, which is a no-op on this firmware).
3. **Reboot once** to commit the staged v2.4.1 update if it was pending, and to clear inert test overlays.

### Switch style after install
```sh
# On device (Termux, adb shell, or KernelSU terminal)
echo "STYLE=crystal" > /data/adb/smoothrom/style.conf
# Reboot or reinstall the module to apply
```

### Disable a pack
```sh
echo "notifications" >> /data/adb/smoothrom/disabled.conf
# Reboot or reinstall
```

---

## Upgrading from v2.4.1

1. Install the v2.5.0 ALL-IN-ONE (or individual packs) **over** the existing v2.4.1 modules.
2. The v2.5.0 customize.sh will:
   - Schedule removal of stale v2.3.x modules.
   - Detect any v2.4.1 individual modules still installed and schedule their removal (they would re-enable old `srom240_*` overlays).
   - Leave the pending v2.4.1 ALL-IN-ONE `update` marker alone — it commits on the next reboot.
3. Reboot. The v2.5.0 overlays (`srom250_*`) take effect; v2.4.1 overlays (`srom240_*`) are disabled.
4. To rollback: uninstall v2.5.0 modules, reboot. The v2.4.1 ALL-IN-ONE will resume control.

---

## Known limitations

| Area | Limitation | Workaround / Phase |
|---|---|---|
| Real-time blur | No blur property on this firmware; SurfaceFlinger reports "no blur layer reason" | Phase 2: signed RRO APK with blur drawables; Phase 3: LSPosed hook |
| Corner radius / tile shape | Dimensions/drawables not fabricate-able (types 16–31 only) | Phase 2: real RRO APK + reboot |
| Lock clock typography | MTK resources absent (`keyguard_clock_*_color`) | Phase 3: LSPosed / custom SystemUI |
| Dynamic island / spring animations | Requires code/layout changes | Phase 3: LSPosed |
| Notification grouping UI | Stock Android behaviour; not themable via colours | N/A |
| 90 Hz mode | Firmware only exposes 60/120 Hz | N/A |

---

## Artifacts

| File | SHA256 |
|---|---|
| `LXX521_SmoothROM_v2.5.0_ALL_IN_ONE_KSU.zip` | `f73507984e302740eb13456575f8d6632e5ce809b3227ace48f0a1ec4c75df73` |
| `LXX521_SmoothROM_v2.5.0_SystemUI_Ultimate_KSU.zip` | `ab29d85021175f6c41a382185d5143cc24746182def0fdccc38090e41109384d` |
| `LXX521_SmoothROM_v2.5.0_iOS_LockScreen_KSU.zip` | `4c9ffaa9d7867854ca846e3009dd657cc6ea343ed9ec366561a09fa093a7482b` |
| `LXX521_SmoothROM_v2.5.0_iOS_StatusBar_KSU.zip` | `dd350c6a60c274cf7bdd182e29c003d373e54ba63e8c8c059f599db96f7ff800` |
| `LXX521_SmoothROM_v2.5.0_iOS_ControlCenter_KSU.zip` | `8ea017d856630b9b65ff6c857bd23ea0a081c29897c9b7b47693c49c1d43c741` |
| `LXX521_SmoothROM_v2.5.0_iOS_Battery_KSU.zip` | `1051b64c850174c051ffabd51e8416e182ecb27a9af3c8a7a54280d2c2cfad33` |
| `LXX521_SmoothROM_v2.5.0_iOS_Visual_Assets_KSU.zip` | `2c5c7ff7474353d348173816657f447495ea234b7acb86dde19b54ceb0b89f2e` |
| `LXX521_SmoothROM_v2.5.0_iOS_Sounds_BootAnimation_KSU.zip` | `aeffa962a457f5ffbed2d818510e24d80cdde27ff04cd6ea8d77a900b161113b` |
| `LXX521_SmoothROM_v2.5.0_iOS_Gestures_KSU.zip` | `31b70dc9d12a5341f57b3cb555b309a0a8072259414fed2b377ed74a079b0a2d` |

Full list in `SHA256SUMS.txt`.

> **Provenance:** these are the corrected-source hashes (id
> `smoothrom250-allinone` plus the fixed `srom_lib.sh`). The v2.5.0 module
> installed on the audited device is an earlier pre-fix build: ALL-IN-ONE
> `fc99006f…`, id `smoothrom240-allinone`, library without the `android:*`
> dynamic-palette gating. See `PROVENANCE_v2.5.0.md` for the full
> installed-vs-source record.

---

## Documentation

- `PROVENANCE_v2.5.0.md` — installed-artifact vs corrected-source hashes and the pre-fix record
- `COMPATIBILITY_REPORT_v2.5.0_LIQUID_GLASS.md` — full device/root/build/overlay analysis
- `RESOURCE_MAPPING_REPORT_v2.5.0.md` — all 76 overlay → resource mappings with verification notes
- `DEVICE_VALIDATION_RESULTS_v2.4.1.md` — previous on-device validation evidence
- `PACKAGE_AUDIT_v2.4.1.md` — previous package audit (structure unchanged)

---

## Changelog from v2.4.1

| Category | Change |
|---|---|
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

## Credits

- Built and validated on physical LAVA LXX521 (MT6878) with KernelSU-Next 3.4.2
- Resource enumeration via `aapt2` 2.19, verified with `cmd overlay lookup`
- Design inspiration: Apple iOS Liquid Glass / Material 3 dynamic colour