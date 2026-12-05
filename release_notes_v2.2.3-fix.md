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
| SmoothROM main | `LXX521_SmoothROM_20261205_v2.2.3_full_features_ksu_module.zip` | v2.2.3 / 2230 |
| SystemUI Liquid Glass | `LXX521_SystemUI_Liquid_Glass_v2.2.3_ksu.zip` | v2.2.3 / 2230 |
| iOS Glass Overlay | `LXX521_iOS_Glass_Overlay_v1.0_ksu.zip` | v1.0 / 10 |
| Glass Bundle (13 overlays) | `LXX521_Glass_Bundle_v2.2.3_ksu.zip` | v2.2.3 / 2230 |

## Verified On Device
- 13/13 overlays active
- Dynamic palette disabled (`neutral/accent/dynamic`)
- Custom colors resolving: `neutral1_900=#1a2433`, `accent1_100=#a6d5ff`, `accent1_500=#0a84ff`
- Active QS tiles render exact iOS blue (`#a6d5ff` / `#6db3f2`)

## Tested
```bash
make clean && make build && make test && make check
# All 4 modules: syntax OK, checksums OK, zip integrity OK
```

---

Built from commit 9018096 on branch fix-all-safety.