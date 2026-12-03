# SmoothROM v2.1 for Lava Play Ultra 5G (LXX521 / MT6878)

Unofficial performance / debloat / battery / iOS-Glass module set for the
Lava Play Ultra 5G (lxx521, MT6878, Android 15, KernelSU). All packages are
repacked from **stock SW_V13** partition images — no partition was modified.

**GitHub:** https://github.com/bigfguy8/LXX521-SmoothROM-v2.1

---

## 📦 Release Packages (6 ZIPs)

| Package | SHA-256 (short) | Purpose |
|---------|-----------------|---------|
| `LXX521_SmoothROM_20261202_fixed_v21.zip` | `3d1f259d…` | Full ROM — 7 stock partitions + system mods |
| `LXX521_SmoothROM_20261202_v21_all_in_one.zip` | `4b6fec71…` | All-in-One — auto-detects KSU/Magisk/Recovery |
| `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` | `1e95cd5b…` | OTA-independent — no partition images |
| `LXX521_SmoothROM_20261202_v21_root_module.zip` | `022afd11…` | Basic Magisk/KernelSU module |
| `LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` | `252199ed…` | **Full-feature KernelSU module** (18+ scripts) |
| `LXX521_Stock_Rollback_20261202.zip` | `584c107e…` | Emergency rollback — 7 stock partitions |

Full hashes: see `SHA256SUMS.txt`. Verify with `sha256sum -c SHA256SUMS.txt`.

---

## 🎯 KernelSU Module Highlights

The `FULL_FEATURES_KSU_module.zip` runs scripts directly from
`/data/adb/modules/smoothrom-v21/system/bin/` (no `/system/bin` magic-mount dependency).

| Feature | Implementation |
|---------|----------------|
| **Display-aware CPU cap** | `display_freq_cap.sh` — big cluster (`policy4`) capped to **1.5 GHz** on display OFF/DOZE, restored to stock **2.5 GHz** on AWAKE. Logs to `/cache/display_freq_cap.log` |
| **Single-instance guard** | `run_script_once()` in `service.sh` — full-path match (`/data/adb/modules/smoothrom-v21/system/bin/$name`) + PID lockfile `/data/local/tmp/smoothrom_*.pid` + `pgrep -f` full path + `ps` fallback |
| **Smooth** | `schedutil` governor, TEO idle 10ms, CPU boost disabled |
| **Debloat (safe)** | 100+ packages disabled; **telephony packages preserved** (`com.mediatek.telephony`, `com.mediatek.ims`, `com.android.mms.service`) |
| **Battery** | Wakelock blocker, GPU cap 600MHz, dynamic thermal zone 65°C/70°C |
| **RAM** | ZRAM 4GB LZ4, ZSWAP 20%, KSM, LMKD conservative |
| **Monitoring** | battery/thermal/wakelock/boot/crash/logcat loggers in `/cache/` |

---

## 🔐 TrustKernel FBE Decryption Patches (recovery-patches/)

For Android 15 file-based encryption `/data` decryption in TWRP/OrangeFox recovery:

| Patch | Content |
|-------|---------|
| **Patch A** | `prepdecrypt.sh`: `set -eu`, PID lockfile `/data/local/tmp/lxx521_prepdecrypt.pid`, `pgrep -f` full-path guard on `start teed`/keymint/gatekeeper, cleanup trap (unmount on failure) |
| **Patch B** | `PATCH_B_chcon_snippet.sh`: `chcon u:object_r:vendor_file:s0` on injected TEE binaries/libraries |
| **Patch C** | All **16 TrustKernel TEE blobs verified** — SHA-256 match against stock `LAVA_LXX521_SW_V13_HW_V1.0_20260811` device blobs (`/vendor/bin/`, `/vendor/bin/hw/`, `/vendor/lib64/`) |

Test recovery image built: `LXX521_test_recovery_20261203.img`
SHA-256: `ecc14a2181c93457757bec72214afae33a7fdab411bb00f416903d5e7f99026c`

---

## 🚀 Quick Start

### Flash Full ROM (TWRP or adb sideload)
```bash
adb sideload LXX521_SmoothROM_20261202_fixed_v21.zip
```

### OTA-Safe (recommended for OTA updates)
```bash
adb sideload LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip
```

### KernelSU Module
```
Magisk/KernelSU App → Modules → Install from storage → LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip
```

### Emergency Rollback
```bash
adb sideload LXX521_Stock_Rollback_20261202.zip
# OR fastboot flash all 7 stock images from the backup folder
```

### Verify on PC
```bash
sha256sum -c SHA256SUMS.txt
```

---

## 📁 Repository Structure

```
├── README.md                    # this file
├── RELEASE_NOTES.md             # detailed release notes
├── PC_COMMANDS.txt              # exact PC-side commands
├── SHA256SUMS.txt               # checksums for all 6 ZIPs
├── scripts/                     # 20 tuning/debloat/monitoring scripts
│   ├── service.sh               # module entry point (full-path guards)
│   ├── display_freq_cap.sh      # 1.5GHz doze / 2.5GHz awake
│   ├── debloat.sh               # telephony-safe
│   └── …
├── recovery-patches/
│   ├── prepdecrypt.sh           # Patches A–C applied
│   └── PATCH_B_chcon_snippet.sh # SELinux contexts
└── .gitignore                   # excludes *.img *.zip *.tar* *.bin
```

---

## ⚠️ Disclaimer

Unofficial project — use at your own risk. Unlocking bootloader erases data.
Always keep stock `vendor_boot.img` backup. Never flash `preloader`, `nvram`,
`nvdata`, `modem`, or `persist`.

**Device:** Lava Play Ultra 5G (LXX521 / MT6878) · Android 15 (API 34) · KernelSU
