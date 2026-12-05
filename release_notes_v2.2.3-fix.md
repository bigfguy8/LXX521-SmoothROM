## SmoothROM v2.2.3-fix — LXX521

SmoothROM v2.2.3-fix for Lava Play Ultra 5G (LXX521, MT6878, Android 15/16, KernelSU-Next)

## What's Fixed (Human-Readable)

### 🛡️ Safety First
- Every service script now runs with `set -eu` — failures surface immediately
- Log rotation (`smoothrom_log_rotate`) wired into all modules (256 KiB cap, 1 rotation)
- `set -eu` on all service scripts: smoothrom, liquid-glass, ios-glass, glass-bundle

### 🏗️ Module Restructure
- Clean `modules/` tree: smoothrom/, liquid-glass/, ios-glass/, glass-bundle/, recovery-patches/
- `Makefile` with targets: `build`, `test`, `check`, `clean`, `release`, `lint`, `version`
- Individual module targets: `make smoothrom`, `liquid`, `ios`, `bundle`

### 📚 Shared Tuning Library
- New `modules/smoothrom/tuning_common.sh` (7 functions, ~120 lines)
- Replaces 3 duplicate `tuning_compat.sh` copies
- Functions: `smoothrom_policies`, `smoothrom_governor_dirs`, `smoothrom_write`,
  `smoothrom_is_charging`, `smoothrom_max_cpu_temp_mc`, `smoothrom_io_scheduler`,
  `smoothrom_log_rotate` (256 KiB + 1 rotation)

### 🎨 Overlay Visibility Fix
- Android 15's wallpaper dynamic overlays (`com.android.systemui:neutral/accent/dynamic`) were stealing our framework palette resources
- Fix: disable them at boot, then re-enable our glass tints so they win rendering
- Verified on device: active QS tiles now render exact iOS blue (`#a6d5ff`, `#6db3f2`, `#0a84ff`)

### 🔨 Build Improvements
- All build scripts read version from `VERSION` file, inject into `module.prop` + ZIP names
- VersionCode math: `2.2.3` → `2230` (strip dots × 10)
- SHA-256 sidecars auto-generated

## Built Artifacts (v2.2.3)

| Module | ZIP | Version |
|--------|-----|---------|
| SmoothROM main | `LXX521_SmoothROM_20261206_v2.2.3_full_features_ksu_module.zip` | v2.2.3 / 2230 |
| SystemUI Liquid Glass | `LXX521_SystemUI_Liquid_Glass_v2.2.3_ksu.zip` | v2.2.3 / 2230 |
| iOS Glass Overlay | `LXX521_iOS_Glass_Overlay_v1.0_ksu.zip` | v1.0 / 10 |
| Glass Bundle (13 overlays) | `LXX521_Glass_Bundle_v2.2.3_ksu.zip` | v2.2.3 / 2230 |

## SHA-256 Checksums

```
68ff10ee354b236743f9447702dccab655f918bd92c602adc1fe4889ccbd8728  LXX521_Glass_Bundle_v2.2.3_ksu.zip
35d19fae5eb2bc2976866f875492dac57116167fc6443b687b441c809f8e8672  LXX521_iOS_Glass_Overlay_v1.0_ksu.zip
7729ca67e4c4dca581a4c178e9e4595da8e7e7561097d4ff1cbb077ead6dc392  LXX521_SmoothROM_20261206_v2.2.3_full_features_ksu_module.zip
eba227a82c6fc06c8faea26e5e87a0ba905a98ccb88a9e36e137bd3af49967e7  LXX521_SystemUI_Liquid_Glass_v2.2.3_ksu.zip
```

## Verified On Device
- 13/13 overlays active
- Dynamic palette disabled (`neutral/accent/dynamic`)
- Custom colors resolving: `neutral1_900=#1a2433`, `accent1_100=#a6d5ff`, `accent1_500=#0a84ff`
- Active QS tiles render exact iOS blue (`#a6d5ff` / `#6db3f2`)

## Installation

### Option 1: KernelSU / KernelSU-Next Manager (Recommended)
1. Copy `LXX521_Glass_Bundle_v2.2.3_ksu.zip` to the phone
2. Open KernelSU Manager → Modules → Install from storage
3. Select the ZIP → Reboot

### Option 2: TWRP / OrangeFox
1. Copy `LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip` to the phone
2. Boot to recovery → Install → Select ZIP → Swipe to flash
3. Reboot

### Option 3: ADB Sideload
```bash
adb sideload LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip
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

Built from commit 054590e (tag v2.2.3-fix)
