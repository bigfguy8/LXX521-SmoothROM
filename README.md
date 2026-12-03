# SmoothROM v2.1 — LXX521 Technical README

Unofficial performance, debloat, battery and iOS-Liquid-Glass module set for the
**Lava Play Ultra 5G (lxx521 / MT6878)** running **Android 15 (API 35)** with
**KernelSU**. Packages are repacked from **stock SW_V13** partition images;
no partition is modified by the module itself.

- **This repo:** <https://github.com/bigfguy8/LXX521-SmoothROM>
- **Related TWRP/OrangeFox tree:** <https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521>
- **KernelSU root project:** <https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521-KernelSU>
- **Target device:** Lava Play Ultra 5G — lxx521, MediaTek Dimensity 7300 (MT6878)
- **Platform:** Android 15 / AP3A.240905.015.A2 / kernel 6.1.115-android14-11 / KernelSU
- **Base:** LAVA_LXX521_SW_V13_HW_V1.0_20260811 (stock)

---

## Table of Contents

1. [Target & Boundary](#1-target--boundary)
2. [Release Packages](#2-release-packages)
3. [Checksum Verification](#3-checksum-verification)
4. [KernelSU Module Internals](#4-kernelsu-module-internals)
5. [iOS Glass Overlay (Fabricated RRO)](#5-ios-glass-overlay-fabricated-rro)
6. [Recovery Decryption Patches](#6-recovery-decryption-patches)
7. [Build Boundaries (Phone vs Arch Linux Host)](#7-build-boundaries-phone-vs-arch-linux-host)
8. [Flashing & Rollback](#8-flashing--rollback)
9. [Post-Flash Verification](#9-post-flash-verification)
10. [Repository Layout](#10-repository-layout)
11. [Safety Precautions](#11-safety-precautions)

---

## 1. Target & Boundary

| Property | Value |
|----------|-------|
| Device | Lava Play Ultra 5G |
| Codename | `lxx521` |
| SoC | MediaTek MT6878 (Dimensity 7300) |
| Android | 15 (API 35), build `AP3A.240905.015.A2` |
| Kernel | `6.1.115-android14-11-g6b18f0b574ab` |
| Root | KernelSU (LKM, KMI `android14-6.1`) |
| Stock base | SW_V13 (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`) |

**Boundary:** This project changes runtime tuning via a KernelSU module and
provides TWRP/OrangeFox ramdisk patches for FBE decryption. It does **not**
relock the bootloader, overwrite persist/nvram/modem, or rewrite system
partitions. The "Full ROM" ZIP flashes the stock partitions verbatim (both
slots) so it can recover a bad state.

---

## 2. Release Packages

Text sources live in this repo. Binary artifacts are **not committed** — they
are provided as release ZIPs and listed in `SHA256SUMS.txt`.

| Package | Purpose | Size |
|---------|---------|------|
| `LXX521_SmoothROM_20261202_fixed_v21.zip` | Full ROM — 7 stock partitions + system mods | 45 MB |
| `LXX521_SmoothROM_20261202_v21_all_in_one.zip` | Auto-detects KernelSU / Magisk / recovery ($3) | 45 MB |
| `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` | OTA-independent, no partition images | 12 KB |
| `LXX521_SmoothROM_20261202_v21_root_module.zip` | Basic Magisk/KernelSU module | 13 KB |
| `LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` | **Full-feature KernelSU module** | 16 KB |
| `LXX521_Stock_Rollback_20261202.zip` | Emergency rollback — 7 stock partitions | 45 MB |

All packages are built from genuine SW_V13 Android 15 images (verified via
headers, AVB footers, and build fingerprint). Test artifact
`LXX521_test_recovery_20261203.img` has SHA-256
`ecc14a2181c93457757bec72214afae33a7fdab411bb00f416903d5e7f99026c` and is a
ramdisk-level proof-of-concept — it was never flashed.

---

## 3. Checksum Verification

`SHA256SUMS.txt` contains authoritative SHA-256 hashes for all six release
ZIPs. Verify on phone or PC:

```bash
# Termux / Git Bash
sha256sum -c SHA256SUMS.txt      # all 6 lines: OK

# Windows PowerShell
certutil -hashfile LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip SHA256
```

| Full hash | Value |
|-----------|-------|
| fixed_v21 | `3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127` |
| all_in_one | `4b6fec71843a22a3708dc6b832e5bba481de16b482eb93f7eded5e5ab5c61532` |
| universal_ota_safe | `1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e` |
| root_module | `022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd` |
| FULL_FEATURES_KSU_module | `252199ede0583928278edc71b218979ec297d75bd94abebf54572acd4c70f7fa` |
| Stock_Rollback | `584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53` |

---

## 4. KernelSU Module Internals

The full-feature module executes scripts directly from
`/data/adb/modules/smoothrom-v21/system/bin/` with no dependency on
`/system/bin` magic-mount. `service.sh` waits for `sys.boot_completed=1`
before launching anything.

### 4.1 Display-Aware Frequency Cap — `display_freq_cap.sh`

| Display state | `policy4/scaling_max_freq` |
|---------------|----------------------------|
| AWAKE | **2,500,000 Hz** (stock `cpuinfo_max_freq`) |
| OFF / DOZE | **1,500,000 Hz** (mid-tier from `scaling_available_frequencies`) |

State transitions are logged to `/cache/display_freq_cap.log`. A trap
restores the stock maximum on exit so a killed daemon never leaves the big
cluster capped.

### 4.2 Hardened `run_script_once()` Full-Path Guard

`service.sh` uses a single-instance helper for daemons that must not
duplicate (`privacy_guard.sh`, `display_freq_cap.sh`):

1. PID lockfile — `/data/local/tmp/smoothrom_<name>.pid`; if the PID is alive
   **and** `/proc/<pid>/cmdline` contains the exact script path, skip.
2. `pgrep -f "$script_path"` full-path match — a bare name cannot suppress
   the real script.
3. `ps -A -o args | grep -F "$script_path"` fallback (no pgrep dependency).

### 4.3 Script Inventory

| Category | Scripts |
|----------|---------|
| Battery/power | `99-battery-optimize`, `battery_health.sh`, `battery_health_logger.sh`, `thermal_guard.sh`, `thermal_monitor.sh`, `display_freq_cap.sh` |
| RAM/perf | `ram_management.sh`, `gaming_mode.sh`, `gaming_mode_toggle.sh` |
| Debloat | `debloat.sh`, `restore_bloat.sh` (telephony packages preserved) |
| Network/privacy | `network_optimizer.sh`, `network_privacy.sh`, `privacy_guard.sh`, `ui_enhancements.sh` |
| Diagnostics | `boot_analyzer.sh`, `crash_collector.sh`, `wake_lock_detector.sh`, `logcat_persistent.sh` |

Logs are written under `/cache/` (`battery_health.log`, `thermal.log`,
`boot_analysis.log`, `display_freq_cap.log`, `logcat_persistent.txt`).

---

## 5. iOS Glass Overlay (Fabricated RRO)

`ios-glass-overlay/` is a standalone, **systemless** KernelSU module that
creates translucent iOS-style tinting via Android 15's **fabricated overlay**
API — `cmd overlay fabricate`. No APK, no `/system` writes (safe on read-only
EROFS), and the resource values genuinely change at runtime.

| Property | Value |
|----------|-------|
| Target | `android` framework color resources |
| Method | `cmd overlay fabricate --target android --name <name> android:color/<res> 0x1c 0xAARRGGBB` |
| Overlays | `ios_glass_surface`, `ios_glass_surface2`, `ios_glass_accent`, `ios_glass_bg` |
| Effects | Neutral surface tint `#ff101418`, secondary `#ff151a1f`, iOS-blue accent `#ff0a84ff`, dark bg `#ff080b0e` |
| Single-instance guard | PID lockfile `/data/local/tmp/ios_glass_overlay.pid` + `/proc/<pid>/cmdline` full-path match; detects stale PIDs |
| Cleanup | `uninstall.sh` disables overlays, removes `.frro`/idmap from `/data/resource-cache/`, clears lockfile |
| Logging | `/cache/ios_glass_overlay.log` |
| Release ZIP | `ios-glass-overlay-1.0.zip` (kept outside Git via `.gitignore`) |

Verified on-device: all 4 overlays show `[x]` enabled, resource lookups return
the new values, duplicate launch is skipped, and removal cleans up frro files.
Flash the ZIP via KernelSU → Modules → Install from storage → reboot.

---

## 6. Recovery Decryption Patches (`recovery-patches/`)

For custom TWRP/OrangeFox builds on Android 15 FBE. Applied to the recovery
ramdisk before `Decrypt_Data()` in `partitionmanager.cpp`.

| Patch | File | Content |
|-------|------|---------|
| A | `prepdecrypt.sh` | `set -eu`, PID lockfile `/data/local/tmp/lxx521_prepdecrypt.pid`, `pgrep -f` full-path guard on `start teed`/keymint/gatekeeper, cleanup trap (unmount on failure) |
| B | `PATCH_B_chcon_snippet.sh` | `chcon u:object_r:vendor_file:s0` on injected TEE binaries and libraries |
| C | verified blobs | **16 TrustKernel TEE blobs** SHA-256 matched against stock `LAVA_LXX521_SW_V13_HW_V1.0_20260811` device files (`/vendor/bin/`, `/vendor/bin/hw/`, `/vendor/lib64/`) — **0 mismatches** |

TEE stack order: `teed` → KeyMint 3.0 (`trustkernel`) → Gatekeeper (`trustkernel`).
T6 data lives on tmpfs (`/tmp/vendor/t6/...`) and never touches encrypted
`/data`. Boot command line uses `androidboot.selinux=permissive`.

Test recovery image built by injecting the patched files into stock
`vendor_boot_a.img` ramdisk: `LXX521_test_recovery_20261203.img` — SHA-256
`ecc14a2181c93457757bec72214afae33a7fdab411bb00f416903d5e7f99026c`.
This is a verification artifact, not a flash recommendation.

---

## 7. Build Boundaries (Phone vs Arch Linux Host)

### On the phone (Termux, this repo)
- Text sources: scripts, patches, docs, checksums.
- Ramdisk-level test images via `magiskboot unpack/repack` (available in Termux).
- Runtime verification via `adb shell` / root shell: boot, ZRAM, telephony,
  governor, frequency cap, EROFS errors, overlay state.
- Git commits/pushes via SSH (`git@github.com:...`).

### On the Arch Linux host (required for a real TWRP build)
- Full TWRP source: `repo init -u https://github.com/minimal-manifest-twrp/... -b twrp-14.1 && repo sync`.
- Device tree from `fahimfrk/Dimensity7300-Device-Tree-Lava-Play-Ultra`.
- Kernel prebuilts from `SiliconxLab/android_device_lava_lxx521-kernel`.
- Apply `recovery-patches/0001-prepdecrypt-before-decrypt.patch` to
  `bootable/recovery/partitionmanager.cpp` and wire in `prepdecrypt.sh` +
  `init.recovery.trustkernel.rc`.
- Build with `lunch twrp_lxx521-ap2a-eng && mka recoveryimage vendorbootimage`.
- Verify output with `sha256sum` before flashing.

**Important:** binary artifacts (`*.img`, `*.zip`, `*.tar*`, `*.bin`, `*.apk`,
`*.ko`, `*.lz4`, `*.cpio`) are excluded by `.gitignore` — they belong in
GitHub Releases, not in Git.

---

## 8. Flashing & Rollback

```bash
# Full ROM (TWRP or adb sideload)
adb sideload LXX521_SmoothROM_20261202_fixed_v21.zip

# OTA-safe (recommended after an OTA update — preserves root/partitions)
adb sideload LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip

# All-in-one (auto-detects KernelSU / Magisk / recovery)
adb sideload LXX521_SmoothROM_20261202_v21_all_in_one.zip
```

KernelSU module: KernelSU app → Modules → Install from storage →
`LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` → reboot.

Emergency rollback:
```bash
adb sideload LXX521_Stock_Rollback_20261202.zip
# or: fastboot flash {boot,init_boot,vendor_boot,dtbo,vbmeta,vbmeta_system,vbmeta_vendor} <stock .img>
```
Stock images are backed up at `/sdcard/lxx521_backup/`.

---

## 9. Post-Flash Verification

```bash
adb shell getprop sys.boot_completed                    # 1
adb shell "cat /proc/swaps | grep zram0"                # active
adb shell "pm list packages -e | grep -E 'mediatek.telephony|mediatek.ims|mms.service'"
adb shell "cat /cache/display_freq_cap.log | tail"      # 1.5GHz doze / 2.5GHz awake
adb shell "dmesg | grep -i erofs.*error"                # empty
adb shell "cmd overlay list | grep smoothrom"           # inert overlay removed
adb shell "ps -A | grep smoothrom-v21/system/bin"       # single instances
```

All checks were **PASS** in the final audit (boot, ZRAM, telephony, frequency
cap, zero EROFS errors, single daemon instances, 6 ZIP integrity, 16 TEE hash
matches).

---

## 10. Repository Layout

```
├── README.md                 # this document
├── RELEASE_NOTES.md          # detailed release notes + verification history
├── PC_COMMANDS.txt           # exact Windows/Termux commands
├── SHA256SUMS.txt            # hashes for all 6 release ZIPs
├── .gitignore                # excludes *.img *.zip *.tar* *.bin *.apk *.ko *.lz4 *.cpio
├── scripts/                  # 20 KernelSU module scripts
│   ├── service.sh            # entry point, full-path run_script_once()
│   ├── display_freq_cap.sh   # 1.5 GHz doze / 2.5 GHz awake
│   ├── debloat.sh            # telephony-safe debloat
│   └── …
└── recovery-patches/
    ├── prepdecrypt.sh        # Patch A (set -eu, lockfile, pgrep, trap)
    └── PATCH_B_chcon_snippet.sh  # Patch B (SELinux contexts)
```

---

## 11. Safety Precautions

- **Bootloader unlock erases user data** — back up first.
- Keep a verified copy of stock `vendor_boot.img` (SHA-256 in
  `/storage/emulated/0/lxx521_backup/SHA256SUMS.txt`).
- **Never flash** `preloader`, `nvram`, `nvdata`, `modem`, or `persist`.
- Confirm `sha256sum -c SHA256SUMS.txt` before any flash.
- Battery ≥ 70%; use the correct active slot (`_a` confirmed on this device).
- This is an unofficial project — proceed at your own risk.
