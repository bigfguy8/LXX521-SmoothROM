# SmoothROM v2.2.3-fix — LXX521

Unofficial **KernelSU-Next** module for the **Lava Play Ultra 5G** (`lxx521`, MT6878/Dimensity 7300). Supports **Android 15 (SDK 35)** and **Android 16 (SDK 36+)** with runtime guards. Built from stock **SW_V13** (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`) — **this firmware is required** for the bundled patched `init_boot.img`.

> ⚠️ Use **v2.2.3-fix**. The original v2.1 ZIP is broken (no root `service.sh`). Module version `2.2.3`, versionCode=2230.

> **Download:** https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v2.2.3-fix — active release for v2.2.3-fix (see SHA256SUMS.txt).

## What you get

| Artifact | Purpose |
|----------|---------|
| `LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip` | **One ZIP, every install path** — KernelSU / KernelSU-Next Manager, TWRP/OrangeFox, `adb sideload`, `adb push` + fastboot instructions |
| `LXX521_SmoothROM_v2.2.3_full_features_ksu_module.zip` | Main KernelSU module: battery, thermal, RAM, I/O, network, gaming, debloat, privacy, UI, diagnostics |
| `LXX521_Glass_Bundle_v2.2.3_ksu.zip` | **Recommended** — merged single module (`smoothrom-glass-bundle`), all 13 overlays, one source of truth |
| `LXX521_iOS_Glass_Overlay_v1.0_ksu.zip` | Legacy split overlay ZIP — superseded by the bundle (kept for compatibility) |
| `LXX521_SystemUI_Liquid_Glass_v2.2.3_ksu.zip` | Legacy split overlay ZIP — superseded by the bundle (kept for compatibility) |
| `init_boot.img` + `flash_init_boot_fastboot.sh` | Fastboot option: verified patched init_boot to both A/B slots |
| `SHA256SUMS.txt` | Verify every artifact before flashing |

## Repo layout

```
modules/
├── smoothrom/          # Main tuning module (battery, thermal, RAM, I/O, network, gaming, debloat, privacy, UI, diagnostics)
├── liquid-glass/       # SystemUI Liquid Glass — 3 overlays (network speed, QS buttons, notification text)
├── ios-glass/          # iOS Glass Overlay — 8 overlays (clock, shade, surface, navbar, notification, surface2, accent×2, bg)
├── glass-bundle/       # Merged single module — all 13 overlays in one KernelSU module
├── recovery-patches/   # TrustKernel FBE decryption patches for TWRP/OrangeFox
scripts/                # Legacy scripts directory (deprecated — use modules/)
Makefile                # Build system: make build|test|check|clean|release|lint|version
build.sh                # Builds main module (reads VERSION, injects module.prop)
build_liquid_glass.sh   # Builds liquid-glass module
build_glass_bundle.sh   # Builds merged glass bundle
```

## Overlay ownership (single source of truth)

Run `scripts/audit_overlays.sh` via `su -c` to verify no duplicates/overlaps.

| Owner module | Target resource | Overlay | Value |
|---|---|---|---|
| `ios-glass-overlay` | `com.android.systemui:color/status_bar_clock_color` | `ios_glass_clock` | `#FFEAF6FF` |
| `ios-glass-overlay` | `com.android.systemui:color/shade_scrim_background_dark` | `ios_glass_shade` | `#EB1A2433` |
| `ios-glass-overlay` | `com.android.systemui:color/settingslib_materialColorSurfaceContainerHighest` | `ios_glass_surface` | `#F52A3B52` |
| `ios-glass-overlay` | `com.android.systemui:color/navigation_bar_home_handle_dark_color` | `ios_glass_navbar` | `#FFEAF6FF` |
| `ios-glass-overlay` | `com.android.systemui:color/notification_legacy_background_color` | `ios_glass_notification` | `#F51A2433` |
| `ios-glass-overlay` | `android:color/system_neutral1_900` | `ios_glass_surface2` | `#FF1A2433` |
| `ios-glass-overlay` | `android:color/system_accent1_100/200/500` | `ios_glass_accent{,2,3}` | `#FFA6D5FF` / `#FF6DB3F2` / `#FF0A84FF` |
| `ios-glass-overlay` | `android:color/system_background_dark` | `ios_glass_bg` | `#FF0E1520` |
| `systemui-liquid-glass` | `com.android.systemui:color/connected_network_primary_color` | `sysui_glass_speed` | `#FF0A84FF` |
| `systemui-liquid-glass` | `com.android.systemui:color/qs_dialog_btn_filled_background` | `sysui_glass_qs_btn` | `#F50A84FF` |
| `systemui-liquid-glass` | `com.android.systemui:color/notification_primary_text_color` | `sysui_glass_text` | `#FFF6FAFF` |

**Disabled:** `theme_customization_overlay_packages={}` and `com.android.systemui:neutral/accent/dynamic` (wallpaper dynamic palette).

## Flash options (choose ONE)

### Option 1 — KernelSU / KernelSU-Next Manager
Copy `LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip` to the phone → Modules → Install from storage → select ZIP → reboot. `customize.sh` installs the main module + glass bundle and cleans legacy state.

### Option 2 — TWRP / OrangeFox (one click)
Copy the same ZIP → Install → select → swipe → reboot. The installer verifies SHA-256, confirms SW_V13, checks `/data` is decrypted, flashes `init_boot_a` **and** `init_boot_b`, installs all modules, cleans stale locks.

### Option 3 — ADB sideload
```bash
adb sideload LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip
```

### Option 4 — Fastboot from PC
```bash
adb reboot bootloader
bash flash_init_boot_fastboot.sh     # verifies SHA-256, flashes both slots
```
Boot to Android, then install the same ZIP in KernelSU Manager (Option 1).

### Option 5 — ADB push
```bash
adb push LXX521_SmoothROM_v2.2.3_FLASH_ANYWHERE.zip /sdcard/Download/
```
Then install in KernelSU/KSU-Next Manager (Option 1).

## Verify before flashing
```bash
sha256sum -c SHA256SUMS.txt     # all artifacts must say OK
```

## After boot — health check
In Termux with `su`, run `scripts/verify_on_device.sh` (or `check_smoothrom.sh`). It reports SDK, active module, glass overlays, daemon processes, live lock PIDs, log tail and telephony.

## Tuning features (v2.2.3-fix)
- Exact iOS-blue accent palette (`accent1_100/200/500 = #A6D5FF / #6DB3F2 / #0A84FF`) that renders on MtkSystemUI.
- Dynamic MT6878 discovery: cpufreq policies, `schedutil`/`sugov_ext` governor dirs, I/O queues — no hardcoded cluster paths.
- Governor rate limits + boost headroom; ZRAM sized from `MemTotal`, lz4, charging-aware swappiness; bfq/mq-deadline per physical queue.
- Charging-aware big-cluster cap: relaxes when charging and CPU below 45 °C; conservative cap when hot.
- 256 KiB log rotation on all `/cache` telemetry logs; bounded logcat (~15 MB); no recursive crash archives; no duplicate daemons.
- **Dynamic palette fix**: Android 15's wallpaper-derived overlays (`neutral/accent/dynamic`) disabled at boot so glass tints win rendering.

## Build locally
```bash
make clean && make build && make test && make check
# All 4 modules: syntax OK, checksums OK, zip integrity OK
```
Individual targets: `make smoothrom`, `make liquid`, `make ios`, `make bundle`.

## Safety
- Only use this `init_boot` on **LXX521 with SW_V13**. Active slot is `_a`.
- Never flash `preloader`, `nvram`, `nvdata`, `modem`, `persist`.
- Unlocking the bootloader wipes data. Battery ≥ 70%.
- Backup: `/sdcard/lxx521_backup/`.
- Unofficial — use at your own risk.

## Links
- **Repository:** https://github.com/bigfguy8/LXX521-SmoothROM
- **TWRP/OrangeFox tree:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521
- **KernelSU-Next kernel:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521-KernelSU
- **Releases:** https://github.com/bigfguy8/LXX521-SmoothROM/releases

---

Built on the phone (Termux), tested on device, CI on GitHub Actions.