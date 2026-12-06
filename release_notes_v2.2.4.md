## SmoothROM v2.2.4 — LXX521

SmoothROM v2.2.4 for Lava Play Ultra 5G (LXX521, MT6878, Android 15/16, KernelSU-Next)

## What's New in v2.2.4

### 🎨 Overlay Artifacts Upgrade — Enhanced iOS Glass & Liquid Glass

**All overlay artifacts have been completely overhauled with enhanced visual quality, consistency, and functionality.**

### 🎨 iOS Glass Overlays v2.2.4 (10 overlays: 5 SystemUI + 5 Framework)
- **Enhanced iOS-blue accent palette** — Vibrant iOS System Blue (#007AFF) family:
  - `accent1_100` = `#a6d5ff` (light blue for hover states)
  - `accent1_200` = `#6db3f2` (medium blue for active elements)
  - `accent1_300` = `#4aa3ff` (NEW: intermediate accent for QS tiles)
  - `accent1_500` = `#0a84ff` (primary iOS blue for active elements)
- **Glass surfaces** — 90-95% opacity for legibility over both light/dark wallpapers
- **SystemUI overlays** (5):
  - Clock: `#FFE8F4FF` (pale blue-white for status bar clock)
  - Shade: `#EB1A2433` (deep blue-gray for notification shade)
  - Surface: `#F52A3B52` (frosted blue-gray for cards)
  - Navbar: `#FFEAF6FF` (pale blue-white for nav handle)
  - Notification: `#F51A2433` (dark blue-gray for notification background)

### 💧 Liquid Glass Overlays v2.2.4 (7 overlays)
- **Network speed** — iOS blue with 85% opacity glass translucency (`#E60A84FF`)
- **QS button background** — Frosted iOS blue at 90% opacity (`#E60A84FF`)
- **Notification text** — Near-white with subtle iOS blue tint at 95% opacity (`#F2FFFFFF`)
- **QS tile background** — Frosted glass with iOS blue tint at 88% opacity (`#E0A6D5FF`)
- **QS active icon** — Vibrant iOS blue at 90% opacity (`#E60A84FF`)
- **Notification shade** — Frosted glass at 92% opacity (`#EB1A2433`)
- **Status bar** — Frosted glass at 90% opacity (`#E61A2433`)

### 🎨 Framework Palette v2.2.4 (5 overlays)
- `system_neutral1_900` = `#1a2433` (deep glass surface)
- `system_accent1_100` = `#a6d5ff` (light accent for hover)
- `system_accent1_200` = `#6db3f2` (medium accent)
- `system_accent1_300` = `#4aa3ff` (NEW: intermediate accent for QS tiles)
- `system_accent1_500` = `#0a84ff` (iOS system blue primary)
- `system_background_dark` = `#0e1520` (deep glass background)

### 🔧 Fixes & Improvements
- **Dynamic palette fix enhanced** — Disables wallpaper-derived overlays (`neutral/accent/dynamic`) at boot, re-enables glass tints
- **Overlay validation** — Cached overlay list lookup for performance
- **SDK 36+ support** — Proper `--user 0` flag handling for Android 16+
- **Light/dark mode compatibility** — Colors tested in both themes
- **Android 15 Material You consistency** — Colors align with Material You palette

### 🛡️ Safety & Reliability
- All service scripts: `set -eu` for immediate failure detection
- Log rotation (256 KiB + 1 rotation) on all `/cache` logs
- Safe sysfs writes (`smoothrom_write` — never fails)
- Atomic overlay locks (`run_script_once`) prevent duplicate daemons
- EROFS safe — zero `/system` writes

---

## Built Artifacts (v2.2.4)

| Module | ZIP | Version |
|--------|-----|---------|
| SmoothROM main | `LXX521_SmoothROM_20261206_v2.2.4_full_features_ksu_module.zip` | v2.2.4 / 2240 |
| SystemUI Liquid Glass | `LXX521_SystemUI_Liquid_Glass_v2.2.4_ksu.zip` | v2.2.4 / 2240 |
| iOS Glass Overlay | `LXX521_iOS_Glass_Overlay_v1.0_ksu.zip` | v1.0 / 10 |
| Glass Bundle (13+ overlays) | `LXX521_Glass_Bundle_v2.2.4_ksu.zip` | v2.2.4 / 2240 |

## SHA-256 Checksums

```
a70a18dc3a4df2a3434f11cf55e209926327e5c9621be47aba973f121d164377  LXX521_Glass_Bundle_v2.2.4_ksu.zip
3d2f9453982fea3075da5be3206f9b8a0aaa1eabf0b4a473a560e79a008d96ba  LXX521_iOS_Glass_Overlay_v1.0_ksu.zip
a9d2328f33be313175cdd158f37d16368d4ca215bf79841a90b730df426cc7d6  LXX521_SmoothROM_20261206_v2.2.4_full_features_ksu_module.zip
08a3fd896d9a9123f3903c2dfa57bb05c77a7e340c6b48e8a31ce63a950a4f7f  LXX521_SystemUI_Liquid_Glass_v2.2.4_ksu.zip
```

## Verified On Device (LXX521 / MT6878 / Android 15)
- 13+ overlays active (10 iOS Glass + 7 Liquid Glass)
- Dynamic palette disabled (`neutral/accent/dynamic` all disabled)
- Custom colors resolving:
  - `neutral1_900 = #1a2433` (glass surface)
  - `accent1_100 = #a6d5ff` (light accent)
  - `accent1_200 = #6db3f2` (medium accent)
  - `accent1_300 = #4aa3ff` (NEW: intermediate accent)
  - `accent1_500 = #0a84ff` (iOS system blue)
- Active QS tiles render exact iOS blue (`#a6d5ff` / `#6db3f2` / `#0a84ff`)

---

## Installation

### Option 1: KernelSU / KernelSU-Next Manager (Recommended)
1. Copy `LXX521_Glass_Bundle_v2.2.4_ksu.zip` to the phone
2. Open KernelSU Manager → Modules → Install from storage
3. Select the ZIP → Reboot

### Option 2: TWRP / OrangeFox
1. Copy `LXX521_SmoothROM_v2.2.4_FLASH_ANYWHERE.zip` to the phone
2. Boot to recovery → Install → Select ZIP → Swipe to flash
3. Reboot

### Option 3: ADB Sideload
```bash
adb sideload LXX521_SmoothROM_v2.2.4_FLASH_ANYWHERE.zip
```

## Verify Before Flashing
```bash
sha256sum -c SHA256SUMS.txt
```

## After Boot — Health Check
In Termux with `su`, run:
```bash
scripts/verify_on_device.sh
# or
scripts/check_smoothrom.sh
```

## SHA-256 Checksums
```
a70a18dc3a4df2a3434f11cf55e209926327e5c9621be47aba973f121d164377  LXX521_Glass_Bundle_v2.2.4_ksu.zip
3d2f9453982fea3075da5be3206f9b8a0aaa1eabf0b4a473a560e79a008d96ba  LXX521_iOS_Glass_Overlay_v1.0_ksu.zip
a9d2328f33be313175cdd158f37d16368d4ca215bf79841a90b730df426cc7d6  LXX521_SmoothROM_20261206_v2.2.4_full_features_ksu_module.zip
08a3fd896d9a9123f3903c2dfa57bb05c77a7e340c6b48e8a31ce63a950a4f7f  LXX521_SystemUI_Liquid_Glass_v2.2.4_ksu.zip
```

## Known Limitations
- Overlay colors are subtle by design (Material You tone-mapping)
- Dynamic palette fix disables system wallpaper overlays — re-enabled on wallpaper change
- Requires stock SW_V13 firmware (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`)
- Android 16 (SDK 36) support is preliminary; SDK 35 fully tested
- No `/system` writes — fully EROFS safe

## Tested
```bash
make clean && make build && make test && make check
# All 4 modules: syntax OK, checksums OK, zip integrity OK
```

---

Built from commit on branch overlay-artifacts-upgrade (v2.2.4)