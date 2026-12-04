# SmoothROM 2.2.0 — LXX521

Unofficial KernelSU-Next module for the **Lava Play Ultra 5G** (`lxx521`, MT6878/Dimensity 7300). Supports **Android 15 (SDK 35)** and **Android 16 (SDK 36+)** with runtime guards. Built from stock **SW_V13** (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`) — **this firmware is required** for the bundled patched `init_boot.img`.

> ⚠️ Use **v2.2.0**. The original v2.1 ZIP is broken (no root `service.sh`). Module version `v2.2.0`, `versionCode=2200`.
>
> **Download:** https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v2.2.0-clean-2 — the canonical release with exactly the 6 artifacts in `SHA256SUMS.txt`. The old `v2.2.0` release was immutable and carried two duplicate CI ZIPs; do not use it.

## What you get

| Artifact | Purpose |
|----------|---------|
| `LXX521_SmoothROM_v2.2.0_ALL_IN_ONE_recovery.zip` | **One-click TWRP/OrangeFox flash**: patched `init_boot` (both slots) + both modules |
| `init_boot.img` + `flash_init_boot_fastboot.sh` | Fastboot option: flash patched init_boot to both A/B slots |
| `LXX521_SmoothROM_v2.2.0_module_ksu.zip` | KernelSU-Next module: battery, thermal, RAM, I/O, network, gaming, debloat, privacy, UI, diagnostics |
| `LXX521_iOS_Glass_Overlay_v1.0_ksu.zip` | Systemless iOS-style glass tint (4 fabricated RRO overlays) |
| `SHA256SUMS.txt` | Verify every artifact before flashing |

## Flash options (choose ONE)

### Option 1 — All-in-one recovery ZIP (one click)
1. Copy `LXX521_SmoothROM_v2.2.0_ALL_IN_ONE_recovery.zip` to the phone.
2. Boot **TWRP/OrangeFox**.
3. Install → select ZIP → swipe to flash.
4. Reboot to system.

The installer verifies the `init_boot` SHA-256, checks that `/data` is **mounted and decrypted** (unlock it in recovery first), verifies both `init_boot_a` and `init_boot_b` block targets exist, then flashes both slots, installs both modules, removes the old conflicting `smoothrom-v21` module and cleans stale locks.

### Option 2 — Fastboot + KernelSU-Next
```bash
adb reboot bootloader
./flash_init_boot_fastboot.sh       # flashes init_boot_a AND init_boot_b
```
Boot to system, then in **KernelSU-Next → Modules → Install from storage** install:
1. `LXX521_SmoothROM_v2.2.0_module_ksu.zip`
2. `LXX521_iOS_Glass_Overlay_v1.0_ksu.zip`

Reboot. The script verifies the checksum first and **does not auto-reboot**.

### Option 3 — Modules only (root already working)
Install just the two module ZIPs in KernelSU-Next Manager and reboot. No `init_boot` flashing needed.

## Verify before flashing
```bash
sha256sum -c SHA256SUMS.txt     # all artifacts must say OK
```

## After boot — health check
In Termux with `su`, run `check_smoothrom.sh` (included in the repo). It reports SDK/release, active module, four `[x]` iOS Glass overlays, daemon processes, live lock PIDs, log tail and telephony state.

## Tuning features (v2.2.0)
- Dynamic MT6878 discovery: cpufreq policies, `schedutil`/`sugov_ext` governor dirs, I/O queues — **no hardcoded cluster paths**.
- Governor rate limits + boost headroom; ZRAM sized from `MemTotal`, lz4, charging-aware swappiness; bfq/mq-deadline per physical queue.
- Charging-aware big-cluster cap: relaxes when charging **and** CPU below 45 °C; conservative cap when hot.
- 256 KiB log rotation (one `.1` generation) on all `/cache` telemetry logs; crash artifacts pruned after 7 days.
- Android 15 + 16 SDK guards; atomic single-instance locks that exit on INT/TERM.

## Safety
- Only use this `init_boot` on **LXX521 with SW_V13**. Both slots are flashed by the AIO/fastboot paths; active slot is `_a`.
- Unlocking the bootloader wipes data. Battery ≥ 70%.
- Never flash `preloader`, `nvram`, `nvdata`, `modem`, `persist`.
- Keep a verified `vendor_boot.img` backup in `/sdcard/lxx521_backup/`.
- Unofficial — use at your own risk.

**Built on the phone (Termux), tested on device, CI on GitHub Actions.**
