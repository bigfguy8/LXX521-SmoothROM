# SmoothROM 2.1 (v2.1.4 hotfix) — Release Notes

For the Lava Play Ultra 5G (`lxx521`, MT6878). Supports **Android 15 (SDK 35)** and **Android 16 (SDK 36+)** with SDK-aware guards. Built from
stock SW_V13 (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`).

> **Use the [v2.1.4 release](https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v2.1.4).** It adds dynamic MT6878 tuning (cpufreq governor params, ZRAM, I/O queues), charging-aware caps and log rotation on top of Android 15 + 16 support and earlier hotfixes. Module version stays `v2.1` / `versionCode=210`.

## Hotfix artifact (use this one)

| ZIP | SHA-256 | What it does |
|-----|---------|--------------|
| `LXX521_SmoothROM_20261204_v2.1_full_features_ksu_module.zip` | `34ecebf9a0ed302aa3d5db68dbbaa09e35ea26183ca32b0c5502252eeb9fb517` | Working KernelSU module — dynamic MT6878 tuning, charging-aware caps, rotating logs, Android 15 + 16 support |

`ios-glass-overlay-1.0.zip` needs **no version upgrade** — version 1.0, four `[x]` overlays. Its `service.sh` was made SDK 36+ aware (overlay probe + `--user 0` enable fallback); updated source lives in `ios-glass-overlay/`.

Repo: https://github.com/bigfguy8/LXX521-SmoothROM  
Recovery tree: https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521  
Full technical write-up is in `README.md`.

## What you get

Six ZIPs. Hashes are in `SHA256SUMS.txt` — `sha256sum -c SHA256SUMS.txt` gives
6/6 OK.

| ZIP | SHA-256 | What it does |
|-----|---------|--------------|
| `LXX521_SmoothROM_20261202_fixed_2.1.zip` | `3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127` | Full ROM, 7 stock partitions + mods |
| `LXX521_SmoothROM_20261202_2.1_all_in_one.zip` | `4b6fec71843a22a3708dc6b832e5bba481de16b482eb93f7eded5e5ab5c61532` | Detects KernelSU / Magisk / recovery |
| `LXX521_SmoothROM_20261202_2.1_universal_ota_safe.zip` | `1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e` | OTA-safe, no partition images |
| `LXX521_SmoothROM_20261202_2.1_root_module.zip` | `022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd` | Basic root module |
| `LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` | `252199ede0583928278edc71b218979ec297d75bd94abebf54572acd4c70f7fa` | The full KernelSU module |
| `LXX521_Stock_Rollback_20261202.zip` | `584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53` | Emergency rollback, 7 stock partitions |

There's a seventh file on Releases too — `ios-glass-overlay-1.0.zip`,
SHA-256 `b1a145b63aa58fedb6eb086d86c3d6efb428a305c149d3e661707473707f1083`.

## The good bits

**The KernelSU module.** `display_freq_cap.sh` drops the big cluster to 1.5 GHz
when the screen is off or dozing and puts it back to 2.5 GHz when you wake the
phone. `run_script_once()` uses a PID lockfile plus full-path checks so
`privacy_guard.sh` and the frequency daemon never double up. Around twenty
scripts in total — battery, thermals, RAM, gaming, debloat (telephony left
alone), network, privacy, UI and diagnostics.

**ios-glass-overlay.** A systemless module for the translucent iOS-style tint.
It uses `cmd overlay fabricate`, so there's no APK and nothing written to
`/system`. Four overlays — `ios_glass_surface`, `ios_glass_surface2`,
`ios_glass_accent`, `ios_glass_bg` — with the same single-instance guard. The
uninstall script disables them and clears the cached overlay files. Log:
`/cache/ios_glass_overlay.log`.

**Recovery decryption patches.** `recovery-patches/` has three pieces:
`prepdecrypt.sh` (Patch A — `set -eu`, PID lockfile, full-path `pgrep -f`
guard, cleanup trap), `PATCH_B_chcon_snippet.sh` (Patch B — SELinux
`vendor_file` contexts for the injected TEE files), and Patch C — the 16
TrustKernel TEE blobs, SHA-256 matched against stock SW_V13 with zero
mismatches. The test recovery image
`LXX521_test_recovery_20261203.img` (`ecc14a2181c93457757bec72214afae33a7fdab411bb00f416903d5e7f99026c`)
was only built for verification; it was never flashed.

## Installing

```bash
adb sideload LXX521_SmoothROM_20261202_fixed_2.1.zip              # full ROM
adb sideload LXX521_SmoothROM_20261202_2.1_universal_ota_safe.zip  # after OTA
adb sideload LXX521_SmoothROM_20261202_2.1_all_in_one.zip         # auto-detect
```

Modules: KernelSU app → Modules → Install from storage → choose the ZIP →
reboot. That covers both `LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` and
`ios-glass-overlay-1.0.zip`.

## Backup and rollback

Copy `/sdcard/lxx521_backup/` to your PC before you flash anything — it has
the stock images and their own checksums. If you need to go back:

```bash
adb sideload LXX521_Stock_Rollback_20261202.zip
# or fastboot flash boot, init_boot, vendor_boot, dtbo,
#             vbmeta, vbmeta_system, vbmeta_vendor  (stock images)
```

Never flash `preloader`, `nvram`, `nvdata`, `modem` or `persist`. Unlocking the
bootloader wipes user data. Battery at 70% or better.

## Checks we actually ran

| Check | Result |
|-------|--------|
| `sys.boot_completed = 1` | pass |
| ZRAM active | pass |
| Telephony packages still enabled | pass |
| Module scripts running, no EROFS errors | pass |
| One `privacy_guard.sh` instance | pass |
| 1.5 GHz doze / 2.5 GHz awake and restore | pass |
| Four `ios_glass` overlays `[x]` after reboot | pass |
| Six ZIP hashes and 16 TEE blobs | pass |
| Guarded daemons auto-start once each after reboot | pass |

Correction from device testing: KernelSU executes only the **root**
`service.sh`. The original v2.1 ZIP had the script only in `system/bin`, so the
module did nothing after install. The v2.1.1 hotfix places `service.sh` at the
module root (and keeps the `system/bin` copy for the internal launcher). Also
fixed `privacy_guard.sh` so its EXIT trap does not drop the lock while the
clipboard loop is still running — this was causing a second daemon instance.

## Build boundary

On the phone (Termux): text sources, ramdisk test images with `magiskboot`,
runtime checks, git over SSH. On an Arch Linux host: the full TWRP 14.1 build
with `repo sync`, the lxx521 device tree and kernel, the patches applied, and
`mka recoveryimage vendorbootimage`. Binaries stay out of Git and go on
GitHub Releases.

Unofficial project — use at your own risk.
