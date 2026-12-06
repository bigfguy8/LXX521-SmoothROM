# SmoothROM v2.4.0 — LXX521 (iOS Experience Edition)

Unofficial **KernelSU / KernelSU-Next** customization suite for the
**Lava Play Ultra 5G** (`LXX521`, MediaTek MT6878 / Dimensity 7300).

* **Primary target:** Android 15 (SDK 35)
* **Preliminary target:** Android 16 (SDK 36+)
* **Systemless:** no `/system`, `/vendor` or `/product` writes, EROFS safe

> **Previous releases are preserved by tag/branch.** Note that the v2.3.0 and
> v2.3.1 ZIPs were empty/broken (314 B / 205 B) and are superseded by v2.4.0.
> See `INTEGRATION_AUDIT_v2.4.0_iOS_EXPERIENCE.md`.

---

## What's in v2.4.0

| Module | Contents |
|---|---|
| `LXX521_SmoothROM_v2.4.0_ALL_IN_ONE_KSU.zip` | 36 runtime colour overlays, 6 wallpapers, 5 tones, boot animation, opt-in gestures |
| `..._SystemUI_Ultimate_KSU.zip` | iOS-blue SystemUI + framework palette (11 overlays) |
| `..._iOS_LockScreen_KSU.zip` | Lock-screen colours (9 overlays) |
| `..._iOS_StatusBar_KSU.zip` | Status-bar colours (4 overlays) |
| `..._iOS_ControlCenter_KSU.zip` | QS / shade colours (6 overlays) |
| `..._iOS_Battery_KSU.zip` | Battery and charging colours (6 overlays) |
| `..._iOS_Visual_Assets_KSU.zip` | Six original wallpapers + safe font/icon-pack helpers |
| `..._iOS_Sounds_BootAnimation_KSU.zip` | Five original tones + original boot animation |
| `..._iOS_Gestures_KSU.zip` | Opt-in Secure Settings with backup/restore |

Every overlay is verified at runtime with `cmd overlay lookup`; resources that
are absent from the installed firmware are skipped instead of guessed.

**Not included:** the v2.2.4 kernel/thermal tuning scripts. v2.4.0 is the iOS
visual and media ecosystem; previous tuning releases remain available from
their tags.

---

## Install

1. Verify:
   ```sh
   sha256sum -c SHA256SUMS.txt
   ```
2. Copy the ALL-IN-ONE ZIP or the individual modules to the phone.
3. KernelSU / KernelSU-Next Manager → **Modules** → **Install from storage** →
   select → reboot.

Individual modules can be installed on top of the ALL-IN-ONE build: they share
overlay names and skip values that are already correct, so no duplicates are
created.

## Optional components

* **Wallpapers** → `/sdcard/Pictures/SmoothROM/Wallpapers/`
* **Sounds** → `/sdcard/Ringtones`, `/sdcard/Notifications`, `/sdcard/Alarms`
* **Boot animation** → module `system/media/bootanimation.zip` (applies when
  KernelSU’s systemless overlay is active)
* **Fonts** → see `assets/fonts/README.md`; a matching `fonts.xml` is required
* **Icon pack** → see `assets/icons/README.md`; launcher-owned
* **Gestures** → set `ENABLE=1` in `/data/adb/smoothrom/gestures.conf`, reboot

Full details: `release_notes_v2.4.0.md`.

## Upgrade, rollback, uninstall

* **Upgrade:** install v2.4.0 normally. Superseded pure-visual v2.2.x modules
  are scheduled for removal; legacy `ios_glass_*` / `sysui_glass_*` overlays are
  disabled at boot. The mixed `smoothrom-lxx521` module is not removed
  automatically (it also carries tuning scripts) — the installer warns.
* **Rollback:** uninstall v2.4.0 in KernelSU, reinstall the previous release
  ZIP, reboot. Backed-up gesture/theme settings are restored on uninstall.
* **Uninstall:** removes overlays and restores settings; wallpapers and tones
  copied to shared storage are intentionally kept.

## Build and test

```sh
make clean
make build      # 9 KernelSU ZIPs + sidecar checksums
make test       # 191 checks: static, mocked runtime, lifecycle
make sums       # SHA256SUMS.txt
make check      # 116 ZIP integrity/layout checks
# or: make release
```

The test suite covers:

* shell syntax and `module.prop` metadata;
* 36 unique overlay names/resources and the shared-library contract;
* safety guardrails (no remount/SELinux/system writes);
* mocked `cmd overlay` idempotency, resource gating, legacy cleanup;
* opt-in gesture backup/restore;
* install → upgrade → uninstall → rollback using the real ZIPs.

## Repository layout

```
lib/srom_lib.sh              Shared runtime library (packs, gating, backups)
modules/smoothrom240-*/      v2.4.0 individual modules
modules/all-in-one-v240/     v2.4.0 ALL-IN-ONE module
modules/smoothrom/           Previous v2.2.x tuning sources (preserved)
modules/{liquid-glass,ios-glass,glass-bundle,all-in-one}/
                             Previous v2.2.x visual sources (preserved)
tests/                       Static, simulation and lifecycle tests
tools/                       Generators for wallpapers, tones, boot animation
Makefile                     build / test / check / sums / release
```

## Safety

* Root with KernelSU/KernelSU-Next is required; the module flow does not flash
  `init_boot`, recovery or any other partition.
* Never flash `preloader`, `nvram`, `nvdata`, `modem` or `persist`.
* Keep a backup; unlocking the bootloader wipes data.
* Unofficial — use at your own risk.

## Verification status

Host-side build, static, simulation and lifecycle tests pass. **No physical
LXX521 was available**, so installation and visual output are not device-verified.
Use the checklist in `DEVICE_COMPATIBILITY_v2.4.0.md`.

## Links

* **Repository:** https://github.com/bigfguy8/LXX521-SmoothROM
* **TWRP/OrangeFox tree:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521
* **KernelSU-Next kernel:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521-KernelSU
* **Releases:** https://github.com/bigfguy8/LXX521-SmoothROM/releases
