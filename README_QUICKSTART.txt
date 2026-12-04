LXX521 SmoothROM 2.1 - Complete Project Package
=================================================

DEVICE: Lava Play Ultra 5G (LXX521 / MT6878)
Android: 15 + 16 (SDK 35/36+) | Chipset: MediaTek MT6878 (Dimensity 7300)

USE THE FIXED v2.1.4 RELEASE: https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v2.1.4
  LXX521_SmoothROM_20261204_v2.1_full_features_ksu_module.zip
  SHA256: 34ecebf9a0ed302aa3d5db68dbbaa09e35ea26183ca32b0c5502252eeb9fb517
  (original v2.1 ZIP is broken - module never starts. Module version stays v2.1/210.)
  ios-glass-overlay-1.0.zip: no upgrade needed.

==================================================
QUICK START - PULL TO PC
==================================================
# Single command to pull everything:
adb pull /sdcard/LXX521_SmoothROM_2.1_Complete_Project ~/LXX521_SmoothROM_2.1_Complete_Project

# Then verify:
cd ~/LXX521_SmoothROM_2.1_Complete_Project
./verify.sh

==================================================
PACKAGE SUMMARY
==================================================
| File                                                    | Size   | Purpose                                    |
|---------------------------------------------------------|--------|--------------------------------------------|
| LXX521_SmoothROM_20261202_fixed_2.1.zip                | 45 MB  | Full ROM (7 partitions + mods)            |
| LXX521_SmoothROM_20261202_2.1_universal_ota_safe.zip  | 12 KB  | OTA-independent (no partitions)           |
| LXX521_SmoothROM_20261202_2.1_root_module.zip         | 13 KB  | Magisk/KernelSU Module                    |
| LXX521_Stock_Rollback_20261202.zip                    | 45 MB  | Emergency Rollback                        |
| LXX521_SmoothROM_20261202_2.1_all_in_one.zip          | 45 MB  | All-in-One (auto-detects KSU/Magisk/Recovery) |

==================================================
SHA256 CHECKSUMS
==================================================
LXX521_SmoothROM_20261202_fixed_2.1.zip           3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127
LXX521_SmoothROM_20261202_2.1_universal_ota_safe.zip  1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e
LXX521_SmoothROM_20261202_2.1_root_module.zip     022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd
LXX521_Stock_Rollback_20261202.zip                584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53
LXX521_SmoothROM_20261202_2.1_all_in_one.zip      4b6fec71843a22a3708dc6b832e5bba481de16b482eb93f7eded5e5ab5c61532

==================================================
FLASH INSTRUCTIONS
==================================================
# Full ROM (TWRP or adb sideload):
adb sideload LXX521_SmoothROM_20261202_fixed_2.1.zip

# Universal OTA-Safe (recommended for OTA):
adb sideload LXX521_SmoothROM_20261202_2.1_universal_ota_safe.zip

# Root Module (Magisk/KernelSU):
Magisk App -> Modules -> Install from storage -> root_module.zip

# Emergency Rollback:
adb sideload LXX521_Stock_Rollback_20261202.zip
# OR fastboot flash all 7 images from device_tree/

# All-in-One (auto-detects KSU/Magisk/Recovery):
adb sideload LXX521_SmoothROM_20261202_2.1_all_in_one.zip

# 🔧 CRITICAL: Clean stale locks from previous version (prevents double-invocation errors)
rm -rf /data/local/tmp/smoothrom_*.lock
echo "Stale locks cleaned"

==================================================
VERIFICATION
==================================================
# Run verification script:
./verify.sh

# Or manually:
sha256sum LXX521_SmoothROM_20261202_*.zip
