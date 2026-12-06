# SmoothROM v3.0.0 "Fresh Start" — Release Notes

**Date:** 2026-12-06
**Branch:** `main`
**Target:** LAVA LXX521 (MT6878), Android 15 / SDK 35, build `LAVA_LXX521_SW_V13_HW_V1.0_20260811`

---

## What's New in v3.0.0 "Fresh Start"

### Clean Architecture
- **No legacy v2.x baggage** — completely rewritten module structure
- **Modular KernelSU modules** — 9 independent ZIPs, install what you need
- **Clean module ID:** `smoothrom-lxx521-v3` (was `smoothrom-lxx521`)

### Core Tuning Modules
- **CPU/GPU:** Governor tuning, frequency capping, thermal throttling
- **RAM:** ZRAM/ZSWAP/KSM dynamic sizing, swappiness tuning
- **Thermal:** Charging-aware throttling, temp-aware frequency caps
- **Battery:** Charging-aware swappiness, battery health monitoring
- **Gaming:** Gaming mode with frequency boost, thermal management
- **Debloat:** Safe debloat preserving telephony
- **Network/Privacy:** DNS, firewall, sensor/permission hardening

### Visual & Media
- **6 original wallpapers** (gradient, abstract, minimal)
- **5 original tones** (ringtones, notifications, alarms)
- **Boot animation** (720x1600, 30fps)
- **Fonts** (assets/fonts/README.md)
- **Icon pack guide** (assets/icons/README.md)

### Opt-in Extras
- **Gestures** via `/data/adb/smoothrom/gestures.conf` (ENABLE=1)
- **Per-module opt-out** via `/data/adb/smoothrom/disabled.conf`

---

## Artifacts

| Package | Description |
|---------|-------------|
| `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip` | All modules + wallpapers + tones + boot anim + gestures |
| `..._SystemUI_Ultimate_KSU.zip` | Core tuning only |
| `..._LockScreen_KSU.zip` | Lock screen |
| `..._StatusBar_KSU.zip` | Status bar |
| `..._ControlCenter_KSU.zip` | Control Center |
| `..._Battery_KSU.zip` | Battery |
| `..._Visual_Assets_KSU.zip` | Wallpapers, fonts, icons |
| `..._Sounds_BootAnimation_KSU.zip` | Tones + boot animation |
| `..._Gestures_KSU.zip` | Opt-in gestures |

---

## Install

1. Verify: `sha256sum -c SHA256SUMS.txt`
2. Copy ZIP to phone
3. KernelSU Manager → Modules → Install from storage → select → reboot

## Upgrade / Rollback / Uninstall
- **Upgrade:** Install v3.0.0 over previous
- **Rollback:** Uninstall v3.0.0, reinstall previous ZIP, reboot
- **Uninstall:** Disables overlays, restores settings, keeps shared storage

## Build & Test
```sh
make clean
make build      # 9 ZIPs + SHA256SUMS
make test       # 196+ tests
make sums       # SHA256SUMS.txt
make check      # 116 ZIP checks
```

## Disclaimer
Unofficial KernelSU customization for Lava LXX521. Not affiliated with Lava, MediaTek, or Google. Use at your own risk. No system partitions modified.