# SmoothROM v2.4.1 — LXX521 (Device Validation & Refinement)

Unofficial **KernelSU / KernelSU-Next** customization suite for the
**Lava Play Ultra 5G** (`LXX521`, MediaTek MT6878 / Dimensity 7300).

* **Primary target:** Android 15 (SDK 35)
* **Preliminary target:** Android 16 (SDK 36+)
* **Systemless:** no `/system`, `/vendor` or `/product` writes, EROFS safe

> **Previous releases are preserved by tag/branch and by commit `c0e21d6`.**
> The v2.3.0 and v2.3.1 ZIPs were empty/broken (314 B / 205 B); do not install
> them. v2.4.0 is superseded by v2.4.1, whose changes are safety fixes and
> palette refinement. See `release_notes_v2.4.1.md`.

---

## What's in v2.4.1

| Module | Contents |
|---|---|
| `LXX521_SmoothROM_v2.4.1_ALL_IN_ONE_KSU.zip` | 51 runtime colour overlays (29 active on LXX521 SW_V13), 6 wallpapers, 5 tones, boot animation, opt-in gestures |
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

### v2.4.1 refinements

* Unified foreground white (`0xFFF2F7FF`) across status bar, lock screen and QS
  header; opaque iOS blue for active QS states; consistent glass alpha ladder.
* `disabled.conf` lets you switch off one colour pack without uninstalling.
* Uninstall is scoped: removing one module no longer disturbs the others.
  Removing the ALL-IN-ONE keeps standalone modules' overlays active.
* Lock-screen analog clock, lock icon and shortcut icon now match the primary
  foreground instead of using a second near-white.

Generated palette previews (not device screenshots) are in `docs/v2.4.1/`.

**Not included:** the v2.2.4 kernel/thermal tuning scripts. v2.4.1 is the iOS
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
* **Pack opt-out** → list a pack in `/data/adb/smoothrom/disabled.conf`
  (`systemui`, `lockscreen`, `statusbar`, `controlcenter`, `battery`)

Full details: `release_notes_v2.4.1.md`.

## Upgrade, rollback, uninstall

* **Upgrade:** install v2.4.1 normally. The 36 v2.4.0 resource names are unchanged; v2.4.1 adds 15 firmware-verified names.
  Superseded pure-visual v2.2.x modules are scheduled for removal; legacy
  `ios_glass_*` / `sysui_glass_*` overlays are disabled at boot. The mixed
  `smoothrom-lxx521` module is not removed automatically (it also carries
  tuning scripts) — the installer warns.
* **Rollback:** uninstall v2.4.1 in KernelSU, reinstall the previous release
  ZIP, reboot. Backed-up gesture/theme settings are restored on uninstall.
* **Uninstall:** disables only the removed module's overlays, restores the
  settings that module owns, keeps wallpapers and tones in shared storage, and
  leaves unrelated modules alone.

## Build and test

```sh
make clean
make build      # 9 KernelSU ZIPs + sidecar checksums
make test       # 196 checks: static, mocked runtime, lifecycle
make sums       # SHA256SUMS.txt
make check      # 116 ZIP integrity/layout checks
# or: make release
```

The test suite covers:

* shell syntax and `module.prop` metadata (`v2.4.1` / `2410`);
* 51 unique overlay names/resources and the shared-library contract;
* safety guardrails (no remount/SELinux/system writes);
* mocked `cmd overlay` idempotency, resource gating, legacy cleanup,
  `disabled.conf` opt-out;
* opt-in gesture and theme backup/restore;
* install → upgrade → partial uninstall → final uninstall → rollback using the
  real ZIPs, including unrelated-module safety.

## Repository layout

```
lib/srom_lib.sh              Shared runtime library (packs, gating, backups)
modules/smoothrom240-*/      v2.4.x individual modules
modules/all-in-one-v240/     v2.4.x ALL-IN-ONE module
modules/smoothrom/           Previous v2.2.x tuning sources (preserved)
modules/{liquid-glass,ios-glass,glass-bundle,all-in-one}/
                             Previous v2.2.x visual sources (preserved)
tests/                       Static, simulation and lifecycle tests
tools/                       Generators for assets and palette previews
docs/v2.4.1/                 Generated before/after previews (not screenshots)
device-artifacts/            Local device screenshots (git-ignored, not published)
DEVICE_AUDIT_v2.4.1.txt      Redacted on-device audit
DEVICE_VALIDATION_RESULTS_v2.4.1.md  Physical-device validation report
Makefile                     build / test / check / sums / release
```

## Safety

* Root with KernelSU/KernelSU-Next is required; the module flow does not flash
  `init_boot`, recovery or any other partition.
* Never flash `preloader`, `nvram`, `nvdata`, `modem` or `persist`.
* Keep a backup; unlocking the bootloader wipes data.
* Unofficial — use at your own risk.

## Verification status

Host-side build, static, simulation and lifecycle tests pass (196 + 116 checks).

**Physical LXX521 validation completed on 2026-12-06** (Android 15 / SDK 35,
KernelSU-Next v3.4.2). Verified over ADB: installer, overlay activation
(29 of 51 resources exist on this firmware), palette rendering, `disabled.conf`
opt-out and a short stability window. See `DEVICE_VALIDATION_RESULTS_v2.4.1.md`
and `DEVICE_AUDIT_v2.4.1.txt`.

Still **not** verified: reboot activation of `/system` media and the boot
animation, on-device uninstall/rollback, secure lock-screen styling, a long
battery/thermal soak, and Android 16 (SDK 36) — this device is SDK 35. Real
device screenshots are kept locally under `device-artifacts/` (git-ignored) and
are not published because they show personal notifications. The previews in
`docs/v2.4.1/` remain generated images, not screenshots.

## Links

* **Repository:** https://github.com/bigfguy8/LXX521-SmoothROM
* **TWRP/OrangeFox tree:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521
* **KernelSU-Next kernel:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521-KernelSU
* **Releases:** https://github.com/bigfguy8/LXX521-SmoothROM/releases
