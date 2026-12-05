# SmoothROM 2.2.3 (v2.2.3-full) — Release Notes

For the **Lava Play Ultra 5G** (`lxx521`, MT6878). Android 15 (SDK 35) and Android 16 (SDK 36+). Root: KernelSU-Next. Base firmware: **SW_V13** (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`) — required for the bundled patched `init_boot.img`.

Repo: https://github.com/bigfguy8/LXX521-SmoothROM  
**Release:** https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v2.2.3-full

## Artifacts
| File | Purpose |
|------|---------|
| `LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip` | Single flashable ZIP for Manager, recovery, sideload, ADB and fastboot instructions |
| `LXX521_SmoothROM_v2.2.3_full_features_ksu_module.zip` | Main KernelSU module |
| `LXX521_Glass_Bundle_v2.2.3_ksu.zip` | Recommended merged module (`smoothrom-glass-bundle`) — all 13 overlays in one ZIP |
| `LXX521_iOS_Glass_Overlay_v2.2.3_ksu.zip` | Legacy split overlay ZIP — superseded by the bundle |
| `LXX521_SystemUI_Liquid_Glass_v2.2.3_ksu.zip` | Legacy split overlay ZIP — superseded by the bundle |
| `init_boot.img` / `flash_init_boot_fastboot.sh` | Verified patched init_boot + PC fastboot helper |
| `SHA256SUMS.txt` | Checksums — verify before flashing |

## What's new in 2.2.3
- Exact iOS-blue accent palette (`accent1_100/200/500`) that renders on MtkSystemUI and beats the wallpaper dynamic palette.
- SystemUI Liquid Glass module rebuilt with rotating logs.
- Full audit: no unbounded log appends, no duplicate daemons, no recursive crash archives, bounded logcat (~15 MB), temp-file cleanup.
- Module `version=v2.2.3`, `versionCode=2230` (computed from `VERSION` by `build.sh`).

## Flash options
1. **KernelSU / KernelSU-Next Manager** — install the FLASH_ANYWHERE ZIP.
2. **TWRP / OrangeFox** — install the same ZIP; it verifies checksum + SW_V13, checks `/data` decryption, flashes both init_boot slots and installs all modules.
3. **`adb sideload`** — `adb sideload LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip`.
4. **Fastboot (PC)** — extract, run `flash_init_boot_fastboot.sh`, then install the ZIP in KernelSU Manager.
5. **ADB push** — push the ZIP, install in Manager.

## Verification
```bash
sha256sum -c SHA256SUMS.txt
zip -T LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip
```
After boot, in Termux with `su`: `scripts/verify_on_device.sh`.

## Safety
Firmware must be SW_V13. Never flash `preloader`, `nvram`, `nvdata`, `modem`, `persist`. Battery ≥ 70%. Active slot `_a`. Unofficial — use at your own risk.
