# SmoothROM 2.1 — LXX521 (v2.1.4 hotfix release)

Hey. This is a small, unofficial KernelSU module for the **Lava Play Ultra 5G** (`lxx521`, MT6878/Dimensity 7300). Supports **Android 15 (SDK 35)** and **Android 16 (SDK 36+)**. Built from stock SW_V13.

> ⚠️ **Use the [v2.1.4 release](https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v2.1.4).** It adds dynamic MT6878 tuning (cpufreq governor params, ZRAM, I/O queues), charging-aware frequency caps, and log rotation on top of Android 15 + 16 support and earlier hotfixes. The original v2.1 ZIP is broken — don't use it. Module version stays `v2.1` / `versionCode=210`.

## Why this exists

The phone's system partition is EROFS (read-only), so nothing here writes to `/system`. Root is KernelSU, all tuning runs as a module under `/data/adb`. We don't touch `persist`, `nvram`, `modem`, or `nvdata`. The "Full ROM" ZIP just restores stock partitions if something breaks.

## What you get

| File | Purpose |
|------|---------|
| `LXX521_SmoothROM_20261204_v2.1_full_features_ksu_module.zip` (from **[v2.1.4](https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v2.1.4)**) | Main KernelSU module (battery, thermal, RAM, gaming, debloat, network, privacy, UI, diagnostics). SHA256 `34ecebf9a0ed302aa3d5db68dbbaa09e35ea26183ca32b0c5502252eeb9fb517` |
| `ios-glass-overlay-1.0.zip` | Systemless iOS-style glass tint via `cmd overlay fabricate` — no version upgrade needed; SDK 36+ aware source in `ios-glass-overlay/` |
| `SHA256SUMS.txt` | Checksums — verify before flashing |

**Module features (~20 scripts):**
- `display_freq_cap.sh` — caps big cluster to 1.5 GHz when screen off, restores 2.5 GHz on wake
- `gaming_mode.sh` — performance profile toggle (`on`/`off`/`toggle`/`status`)
- Debloat that leaves telephony alone
- ZRAM/ZSWAP/KSM tuned, persistent logcat, boot analyzer, crash collector, wakelock detector
- Atomic locks everywhere — no double daemons, even with KernelSU-Next double-invocation

**Recovery patches** (`recovery-patches/`) — TrustKernel TEE decryption for TWRP/OrangeFox (3 patches, 16 blobs verified against SW_V13).

## Quick start

```bash
# Verify checksum (always) — from the v2.1.4 release
sha256sum -c SHA256SUMS.txt
# Expect: 34ecebf9a0ed302aa3d5db68dbbaa09e35ea26183ca32b0c5502252eeb9fb517
#         LXX521_SmoothROM_20261204_v2.1_full_features_ksu_module.zip

# Flash module via KernelSU app → Modules → Install from storage
# Or adb sideload (for full ROM zips)
adb sideload LXX521_SmoothROM_20261204_v2.1_full_features_ksu_module.zip
```

## After reboot, check it's alive

```bash
adb shell getprop sys.boot_completed                    # 1
adb shell "cat /cache/display_freq_cap.log | tail"      # 1.5 doze / 2.5 awake
adb shell "cmd overlay list | grep ios_glass"           # four [x] lines
su -c "cat /data/local/tmp/smoothrom_privacy_guard.pid" # live PID
```

Or run the full on-device health check (all privileged commands wrapped in `su -c`):

```bash
./check_smoothrom.sh
# Reports: module, 4 [x] overlays, daemons, live lock PIDs, log tail, telephony
```

## Build your own

```bash
# Update version
echo 2.1 > VERSION

# Build
./build.sh
# Output: LXX521_SmoothROM_YYYYMMDD_v2.1_full_features_ksu_module.zip + .sha256
```

The `VERSION` file is the single source of truth. `build.sh` injects it into the ZIP name, `module.prop`, and the internal `VERSION` file. It also places `service.sh` at the **module root** — KernelSU only executes `<module>/service.sh` from there, not the copy in `system/bin`.

## Links

- **Repo:** https://github.com/bigfguy8/LXX521-SmoothROM
- **TWRP tree:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521
- **KernelSU kernel:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521-KernelSU

## Safety

- Unlocking bootloader wipes data. Back up first.
- Keep a verified `vendor_boot.img` (hash in `/sdcard/lxx521_backup/SHA256SUMS.txt`).
- Never flash `preloader`, `nvram`, `nvdata`, `modem`, `persist`.
- Battery ≥ 70%. Active slot is `_a`.
- Unofficial. Your risk.

---

*Built on the phone (Termux), tested on device, CI on GitHub Actions.*