# LXX521 SmoothROM v2.1 Release Notes

**Device:** Lava Play Ultra 5G (LXX521 / MT6878)  
**Android Version:** 14 (API 34)  
**Build Date:** 2026-12-02  
**Chipset:** MediaTek MT6878 (Dimensity 7300)

---

## 📦 Package Summary

| Package | Version | Size | SHA-256 | Purpose |
|---------|---------|------|---------|---------|
| `LXX521_SmoothROM_20261202_fixed_v21.zip` | v2.1 | 45 MB | `3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127` | **Full ROM** - 7 stock partitions + system mods |
| `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` | v2.1 | 12 KB | `1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e` | **OTA-independent** - no partition images, system mods only |
| `LXX521_SmoothROM_20261202_v21_root_module.zip` | v2.1 | 13 KB | `022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd` | **Magisk/KernelSU Module** - auto-applies on boot |
| `LXX521_Stock_Rollback_20261202.zip` | Stock | 45 MB | `584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53` | **Emergency Rollback** - 7 stock partitions |

---

## 📦 Package Details

### 1. `LXX521_SmoothROM_20261202_fixed_v21.zip` (Full ROM - 45 MB)
**Contents:**
- 7 stock partition images (boot, init_boot, vendor_boot, dtbo, vbmeta, vbmeta_system, vbmeta_vendor) — slot _a & _b
- System scripts: `debloat.sh`, `ram_management.sh`, `restore_bloat.sh`, `99-battery-optimize`
- LiquidGlass v2.1 APK (signed, 13 KB)
- Original overlay files (liquid_glass.xml, liquid_glass_colors.xml, liquid_glass_background.xml)
- LiquidGlass v2.1 overlay (liquid_glass_v21.xml, liquid_glass_colors.xml, panel.xml, pill.xml, AndroidManifest.xml)
- TWRP installer with $3 support (TWRP + adb sideload)

**Use case:** Fresh install or full ROM replacement. Flashes all partitions to both slots.

**SHA-256:** `3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127`

---

### 2. `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` (Universal OTA-Safe - 12 KB)
**Contents:**
- **NO partition images** — safe for any LXX521 firmware build
- System scripts: `debloat.sh`, `ram_management.sh`, `restore_bloat.sh`, `99-battery-optimize`
- LiquidGlass v2.1 overlay APK (signed, 13 KB)
- $3-compatible update-binary/updater-script (TWRP + adb sideload)

**Use case:** Apply on top of ANY existing LXX521 firmware. Preserves existing partitions, Magisk/KernelSU root, and bootloader state. Safe for OTA updates.

**Flash via:** TWRP Install or `adb sideload`

**SHA-256:** `1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e`

---

### 3. `LXX521_SmoothROM_20261202_v21_root_module.zip` (Root Module - 13 KB)
**Contents:**
- Magisk/KernelSU module (module.prop, service.sh)
- Scripts: debloat.sh, ram_management.sh, restore_bloat.sh, 99-battery-optimize
- LiquidGlass v2.1 overlay APK

**Use case:** Install via Magisk app or KernelSU. Auto-applies on boot, survives OTA updates.

**Install:** Magisk App → Modules → Install from storage

**SHA-256:** `022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd`

---

### 4. `LXX521_Stock_Rollback_20261202.zip` (Emergency Rollback - 45 MB)
**Contents:** 7 stock partition images (slot _a & _b)
- boot, init_boot, vendor_boot, dtbo, vbmeta, vbmeta_system, vbmeta_vendor

**Use case:** Emergency restore to 100% stock. Flash via TWRP or fastboot.

**SHA-256:** `584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53`

---

## 🔧 Compatibility Rules

| Package | Compatible Firmware | Dynamic Partitions | Root Preservation |
|---------|---------------------|-------------------|-------------------|
| `fixed_v21.zip` | SW_V13 (specific build) | Read-write (flashes all) | Preserves Magisk/KernelSU |
| `universal_ota_safe.zip` | **Any LXX521 OTA** | Read-only (no partition writes) | **Preserves Magisk/KernelSU** |
| `root_module.zip` | Any (Magisk/KernelSU) | Read-only | **Auto-applies on boot** |
| `Stock_Rollback.zip` | Stock only | Read-write (flashes all) | Removes root |

---

## 🚀 Flashing Instructions

### SmoothROM v2.1 Full ROM (fixed_v21.zip)
```bash
# TWRP
Boot TWRP → Install → LXX521_SmoothROM_20261202_fixed_v21.zip → Swipe → Reboot

# adb sideload
adb sideload LXX521_SmoothROM_20261202_fixed_v21.zip
```

### Universal OTA-Safe (Recommended for OTA Updates)
```bash
# TWRP
Boot TWRP → Install → LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip → Swipe → Reboot

# adb sideload
adb sideload LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip
```

### Root Module (Magisk/KernelSU)
```bash
# Magisk App → Modules → Install from storage → LXX521_SmoothROM_20261202_v21_root_module.zip
```

### Emergency Rollback
```bash
# TWRP
Boot TWRP → Install → LXX521_Stock_Rollback_20261202.zip → Swipe → Reboot

# Fastboot
fastboot flash boot boot.img
fastboot flash init_boot init_boot.img
fastboot flash vendor_boot vendor_boot.img
fastboot flash dtbo dtbo.img
fastboot flash vbmeta vbmeta.img
fastboot flash vbmeta_system vbmeta_system.img
fastboot flash vbmeta_vendor vbmeta_vendor.img
```

---

## ✅ Post-Flash Verification

```bash
# Verify scripts installed
adb shell "ls -la /system/bin/debloat.sh /system/bin/ram_management.sh /system/bin/restore_bloat.sh /system/etc/init.d/99-battery-optimize"

# Verify overlay APK
adb shell "ls -la /system/product/overlay/LiquidGlassSystemUIOverlay.apk"

# Verify SELinux context
adb shell "ls -Z /system/product/overlay/LiquidGlassSystemUIOverlay.apk"
# Should show: u:object_r:system_file:s0

# Verify ZRAM active
adb shell "cat /proc/swaps | grep zram"
# Should show: /dev/block/zram0  partition  4194304  0  32767

# Run debloat manually
adb shell "/system/bin/debloat.sh"

# Run RAM management
adb shell "/system/bin/ram_management.sh"

# Run battery optimization
adb shell "/system/etc/init.d/99-battery-optimize"
```

---

## 🔄 Rollback Instructions

```bash
# Fastboot (from stock images in /sdcard/lxx521_device_tree/)
fastboot flash boot /sdcard/lxx521_device_tree/boot.img
fastboot flash init_boot /sdcard/lxx521_device_tree/init_boot.img
fastboot flash vendor_boot /sdcard/lxx521_device_tree/vendor_boot.img
fastboot flash dtbo /sdcard/lxx521_device_tree/dtbo.img
fastboot flash vbmeta /sdcard/lxx521_device_tree/vbmeta.img
fastboot flash vbmeta_system /sdcard/lxx521_device_tree/vbmeta_system.img
fastboot flash vbmeta_vendor /sdcard/lxx521_device_tree/vbmeta_vendor.img

# Or TWRP
# Install → LXX521_Stock_Rollback_20261202.zip → Swipe → Reboot
```

---

## ⚠️ Important Notes

| Warning | Details |
|---------|---------|
| **Bootloader** | Must be unlocked |
| **Backup** | Backup data before flashing |
| **Root** | Preserves Magisk/KernelSU root |
| **OTA Updates** | Universal OTA-safe variant preserves root across OTA |
| **Rollback** | Stock images in `/sdcard/lxx521_device_tree/` |
| **Debloat** | Reversible with `restore_bloat.sh` or `pm enable <pkg>` |
| **OTA Updates** | Will work after flashing universal variant |

---

## 📝 Changelog v2.1

- **LiquidGlass v2.1**: Refined glass tokens (18-22dp radius, 20-36dp blur), morphing animations (420ms/300ms), refined color palette
- **Kernel tuning**: Schedutil up_rate=500ms/down_rate=2s, TEO idle 10ms, CPU boost disabled
- **RAM**: ZRAM 4GB LZ4, ZSWAP LZ4+z3fold 20%, KSM 100 pages/scan, LMKD conservative (0,100,200,300,400,900)
- **Battery**: Dynamic thermal zone lookup (65°C/70°C), GPU cap 600MHz, CPU boost disabled
- **Debloat**: 100+ packages, Mediatek telephony preserved, telemetry/scanning off
- **Root module**: Auto-applies on boot via service.sh
- **Universal OTA-safe**: No partition images, works on any firmware
- **$3 Support**: Works with TWRP Install AND `adb sideload`

---

## 📞 Support

- **GitHub**: https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521
- **KernelSU**: https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521-KernelSU
- **Device**: Lava Play Ultra 5G (LXX521 / MT6878)

---

*Built on: 2026-12-02*  
*Device: Lava Play Ultra 5G (LXX521 / MT6878)*  
*Android: 14 (API 34)*