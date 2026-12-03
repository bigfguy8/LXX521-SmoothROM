# LXX521 SmoothROM v2.1 — Release Notes

**Device:** Lava Play Ultra 5G (LXX521 / MT6878)  
**Android:** 15 (API 35) · KernelSU  
**Build:** SW_V13 stock base · Build date 2026-12-02  
**Chipset:** MediaTek MT6878 (Dimensity 7300)  
**GitHub:** https://github.com/bigfguy8/LXX521-SmoothROM-v2.1

---

## 📦 Package Summary — 6 ZIPs

| Package | SHA-256 | Purpose |
|---------|---------|---------|
| `LXX521_SmoothROM_20261202_fixed_v21.zip` | `3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127` | Full ROM — 7 stock partitions + system mods (45 MB) |
| `LXX521_SmoothROM_20261202_v21_all_in_one.zip` | `4b6fec71843a22a3708dc6b832e5bba481de16b482eb93f7eded5e5ab5c61532` | All-in-One — auto-detects KSU/Magisk/Recovery (45 MB) |
| `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` | `1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e` | OTA-independent — no partition images (12 KB) |
| `LXX521_SmoothROM_20261202_v21_root_module.zip` | `022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd` | Basic Magisk/KernelSU module (13 KB) |
| `LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` | `252199ede0583928278edc71b218979ec297d75bd94abebf54572acd4c70f7fa` | **Full-feature KernelSU module** (16 KB) |
| `LXX521_Stock_Rollback_20261202.zip` | `584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53` | Emergency rollback — 7 stock partitions (45 MB) |

All hashes verified via `sha256sum -c SHA256SUMS.txt` → **6/6 OK**.

---

## 🎯 KernelSU Module — Full Features

Runs scripts directly from `/data/adb/modules/smoothrom-v21/system/bin/` — no
`/system/bin` magic-mount dependency.

### Display-Aware Frequency Cap
- `display_freq_cap.sh`: big cluster (`policy4`) capped to **1.5 GHz** when display OFF/DOZE,
  restored to stock **2.5 GHz** when AWAKE. Verified via screen-off/on test with
  log at `/cache/display_freq_cap.log`.

### Hardened Single-Instance Guard
- `run_script_once()` in `service.sh`: PID lockfile (`/data/local/tmp/smoothrom_*.pid`),
  full-path process match (`/data/adb/modules/smoothrom-v21/system/bin/$name`),
  `pgrep -f` full path, `ps -A -o args | grep -F` fallback. Prevents duplicate
  `privacy_guard.sh` and `display_freq_cap.sh` instances.

### Other Features
| Category | Implementation |
|----------|----------------|
| Smooth | `schedutil` governor, TEO idle 10ms, CPU boost disabled |
| Debloat (safe) | 100+ packages disabled; **telephony preserved** (`com.mediatek.telephony`, `com.mediatek.ims`, `com.android.mms.service`) |
| Battery | Wakelock blocker, GPU cap 600MHz, dynamic thermal zone 65°C/70°C |
| RAM | ZRAM 4GB LZ4, ZSWAP 20%, KSM, LMKD conservative |
| Monitoring | battery/thermal/wakelock/boot/crash/logcat loggers in `/cache/` |

---

## 🔐 TrustKernel FBE Decryption Patches (`recovery-patches/`)

For Android 15 file-based encryption `/data` decryption in TWRP/OrangeFox recovery:

| Patch | Content |
|-------|---------|
| **Patch A** | `prepdecrypt.sh`: `set -eu`, PID lockfile `/data/local/tmp/lxx521_prepdecrypt.pid`, cleanup trap, `pgrep -f` full-path guard on `start teed`/keymint/gatekeeper |
| **Patch B** | `PATCH_B_chcon_snippet.sh`: `chcon u:object_r:vendor_file:s0` on injected TEE binaries/libraries |
| **Patch C** | All **16 TrustKernel TEE blobs** SHA-256 verified against stock `LAVA_LXX521_SW_V13_HW_V1.0_20260811` — **0 mismatches** |

**Test recovery image:** `LXX521_test_recovery_20261203.img`  
SHA-256: `ecc14a2181c93457757bec72214afae33a7fdab411bb00f416903d5e7f99026c`  
(Built by injecting patched files into stock SW_V13 vendor_boot ramdisk — not flashed.)

---

## 🚀 Flashing Instructions

### Full ROM (TWRP / adb sideload)
```bash
adb sideload LXX521_SmoothROM_20261202_fixed_v21.zip
```

### OTA-Safe (recommended for OTA updates)
```bash
adb sideload LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip
```

### KernelSU Module
```
KernelSU/Magisk App → Modules → Install from storage → LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip
```

### Emergency Rollback
```bash
adb sideload LXX521_Stock_Rollback_20261202.zip
# OR: fastboot flash all 7 images from /sdcard/lxx521_backup/
```

---

## ✅ Post-Flash Verification

```bash
adb shell "ls -la /data/adb/modules/smoothrom-v21/service.sh"
adb shell "cat /cache/display_freq_cap.log | tail"
adb shell "cat /proc/swaps | grep zram0"
adb shell "pm list packages -e | grep -E 'mediatek.telephony|mediatek.ims|mms.service'"
adb shell "dmesg | grep -i erofs.*error"
adb shell "cmd overlay list | grep smoothrom"
```

---

## 📊 Verification History (all PASS)

| Check | Status |
|-------|--------|
| Boot completed = 1 | ✅ PASS |
| ZRAM active | ✅ PASS |
| Telephony packages enabled | ✅ PASS |
| Module scripts active (no EROFS errors) | ✅ PASS |
| Inert overlay removed | ✅ PASS |
| Single privacy_guard.sh instance | ✅ PASS |
| 1.5 GHz doze / 2.5 GHz awake cap/restore | ✅ PASS |
| 6 ZIPs integrity + SHA-256 | ✅ PASS |
| 16 TEE blobs vs stock SW_V13 | ✅ PASS (0 mismatches) |

---

## ⚠️ Disclaimer

Unofficial — use at your own risk. Bootloader unlock erases user data.
Never flash `preloader`, `nvram`, `nvdata`, `modem`, `persist`.
Always keep stock `vendor_boot.img` backup.

**Device:** Lava Play Ultra 5G (LXX521 / MT6878) · Android 15 (API 35)
