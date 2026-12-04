# SmoothROM v2.2.0 — Release Notes

For the **Lava Play Ultra 5G** (`lxx521`, MT6878). Android 15 (SDK 35) and Android 16 (SDK 36+). Root: KernelSU-Next. Base firmware: **SW_V13** (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`) — required for the bundled patched `init_boot.img`.

Repo: https://github.com/bigfguy8/LXX521-SmoothROM  
**Release:** https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v2.2.0-clean-2 — canonical artifacts (the old immutable `v2.2.0` release had duplicate CI ZIPs).

## Three ways to flash

| Option | Artifact | What it does |
|--------|----------|--------------|
| **1. TWRP/OrangeFox one-click** | `LXX521_SmoothROM_v2.2.0_ALL_IN_ONE_recovery.zip` | Verifies checksum, checks `/data` mounted/decrypted, flashes patched `init_boot` to **both** slots, installs both modules, removes old `smoothrom-v21`, cleans stale locks |
| **2. Fastboot + KernelSU-Next** | `init_boot.img` + `flash_init_boot_fastboot.sh` | Flashes both slots after checksum verification; install the two module ZIPs in KernelSU-Next Manager after boot |
| **3. Modules only** | `LXX521_SmoothROM_v2.2.0_module_ksu.zip` + `LXX521_iOS_Glass_Overlay_v1.0_ksu.zip` | For devices where root is already working — no `init_boot` flashing |

## v2.2.0 changes
- Dynamic MT6878 tuning: cpufreq policies, `schedutil`/`sugov_ext` governor rate limits and boost headroom, ZRAM (MemTotal-sized, lz4, charging-aware swappiness), I/O scheduler queues — all discovered at runtime, no hardcoded cluster paths.
- Charging-state awareness in `display_freq_cap.sh` / `thermal_monitor.sh`: cap relaxes when plugged in and CPU < 45 °C, stays conservative when hot.
- Automatic 256 KiB log rotation (one `.1` generation) on all `/cache` telemetry logs; crash artifacts kept 7 days.
- Android 15 + 16 SDK guards preserved; ShellCheck clean; `sh -n` clean.
- `battery_health.sh` cleaned up (now uses shared rotating logger).
- Module `version=v2.2.0`, `versionCode=2200` (computed from VERSION via `build.sh`).

## Artifacts and checksums
See `SHA256SUMS.txt` in the release. Key hashes:
```
1e1d3da2fb621c6e71258703fb84a2c4da6965015ada629c7fba4d8f325095d1  LXX521_SmoothROM_v2.2.0_ALL_IN_ONE_recovery.zip
488c46c192d92d330eaffb389df3277b91a30030d039154d72cfc058dacd5f88  LXX521_SmoothROM_v2.2.0_module_ksu.zip
cadd2ffedcfe0e49852ab9b0470a7c7c4d22731c5d4ebaa066d9603b8053387b  init_boot.img
```

## Verified on device (via `su -c`, no reboot)
- Single `smoothrom-lxx521` module, `version=v2.2.0`, `versionCode=2200`
- Daemons running with live lock PIDs; four `ios_glass` overlays `[x]`
- ZRAM 2850734080 bytes + swap active, swappiness 20, rmem/wmem 16 MiB, TFO 3, CUBIC (kernel has no BBR), `sda` scheduler `bfq`, governor `rate_limit_us=1000`
- AIO `update-binary` and fastboot script: ShellCheck clean, `sh -n` clean, executable bit set

Unofficial project — use at your own risk.
