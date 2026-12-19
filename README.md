# SmoothROM LXX521 — Quick Start

Systemless colour tints, wallpapers, tones, and a boot animation for the
**LAVA LXX521 on stock firmware `SW_V13`**. Nothing is written to firmware
partitions.

## Artifact

| | |
|---|---|
| File | `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip` |
| Size | `2,046,822` bytes |
| SHA-256 | `efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612` |
| Module ID | `smoothrom300-allinone` |

This tree is the **v3.1.1 release candidate** (not tagged or published yet).
The published v3.1.0 preview and v3.0.1 stable release are unchanged.

## What it does (real scope)

- **Colour tints:** 103 runtime overlay definitions recolour existing
  framework and SystemUI elements. **96 resolve on LXX521 SW_V13**; missing
  targets are skipped.
- **Styles:** eight selectable palettes: `ios`, `crystal`, `frosted`, `neon`,
  `aqua`, `minimal`, `aurora`, `sunrise`.
- **Media:** 6 original wallpapers (1080×2400 JPEG), 5 tones (Ogg Vorbis), and
  a 3-second boot animation (720×1600, 36 frames, 12 fps).
- **Systemless:** no `/system`, `/vendor`, or `/product` writes or remounts.
  It uses runtime overlays plus backed-up Secure Settings for the
  dynamic-palette source and opt-in gestures.
- **Real limits:** these are colour tints on existing UI elements, not new
  features. "Dynamic Island", "live activities", "charging", and "edge
  lighting" are names for tint groups. Dimension overrides are rejected by
  this firmware and are not included. Font and icon slots are empty
  placeholders. Android 16 is best-effort and untested.
- **Honest verification:** code-verified and simulated on Linux/Termux; not
  device-verified for every root manager.

## Before you flash (prerequisites)

- **Device/firmware:** LAVA LXX521 only, stock `SW_V13`.
- **Android version:** Android 15 (SDK 35). The installer rejects older SDKs.
- **Root manager:** one working root manager already installed:
  **KernelSU Next, KernelSU, APatch, or Magisk**. KernelSU Next, KernelSU,
  and Magisk handling is code-simulated only. APatch uses the shared
  KernelSU-compatible fallback and is untested. No compatibility claim is
  made without physical device testing.
- **Safety net:** USB debugging (`adb`) or custom recovery access, plus a
  current backup of your data.
- **Verify the ZIP** in the folder containing the download:

  ```sh
  sha256sum LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip
  ```

  It must print:

  ```text
  efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612  LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip
  ```

  Or check the sidecar file:

  ```sh
  sha256sum -c LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip.sha256
  ```

  Do not install if verification fails.

## Step-by-step install

1. Copy the verified ZIP to the phone.
2. Open your root manager and choose the ZIP:
   - **KernelSU / KernelSU Next / APatch:** Modules → Install (or Install from
     storage) → select the ZIP.
   - **Magisk:** Modules → Install from storage → select the ZIP.
3. Confirm the install, then **reboot once** when prompted.
4. Verify after booting, from a checkout of this repository:
   - **On the phone (Termux):**

     ```sh
     sh tools/check_smoothrom.sh
     ```

     This shows the module entry, active `srom300_*` overlays, running state,
     and log tail. The `ksud module list` section applies only where `ksud`
     exists (KernelSU / KernelSU Next); on APatch or Magisk use the manager's
     module list.
   - **From a computer with `adb`:**

     ```sh
     sh tools/test_after_reboot.sh
     ```

     **This script runs `adb reboot` itself**, then compares pre-reboot and
     post-reboot overlay counts, values, and logs. Run it only when you are
     ready for that extra reboot.

   A healthy install shows `com.android.shell:srom300_*` overlays and
   `ALL-IN-ONE complete` near the end of
   `/cache/smoothrom_v300_allinone.log`.

### Upgrade instead of a fresh install

Install this ZIP over the existing SmoothROM module in the same root manager,
then reboot once. The installer detects the upgrade, schedules superseded
legacy modules for removal, and preserves your settings and shared-storage
wallpapers/tones. Do not uninstall first if you want to keep those settings.

## Customize safely

Settings and state live in `/data/adb/smoothrom/` (root access required).

- **Change style:** create `/data/adb/smoothrom/style.conf` with one line,
  for example `STYLE=frosted`, then reboot. Valid values: `ios`, `crystal`,
  `frosted`, `neon`, `aqua`, `minimal`, `aurora`, `sunrise`.
- **Turn off individual packs:** put one pack name per line in
  `/data/adb/smoothrom/disabled.conf`, then reboot. Pack names:
  `palette`, `systemui`, `dynamic_island`, `floating_panels`, `lockscreen`,
  `controlcenter`, `statusbar`, `live_activities`, `charging`,
  `edge_lighting`, `volume`, `power`, `battery`, `brightness`, `navbar`,
  `dialogs`.
- **Gestures (off by default):** edit `/data/adb/smoothrom/gestures.conf`,
  set `ENABLE=1`, keep only the `secure:` lines you want, then reboot.
  Original values are backed up in `/data/adb/smoothrom/backup/` and restored
  on uninstall.

### Crash-loop protection (`SROM_SYSUI_*`)

Applying overlays restarts SystemUI. If a bad overlay makes SystemUI crash
repeatedly, the guard counts restarts in `/data/adb/smoothrom/sysui-restarts`.
After **3 restarts within 10 minutes**, it stops killing SystemUI and creates
`/data/adb/modules/smoothrom300-allinone/disable`. On the next boot the root
manager skips the module.

| Setting | Default | Meaning |
|---|---|---|
| `SROM_SYSUI_MAX_RESTARTS` | `3` | Restarts allowed before blocking further SystemUI kills |
| `SROM_SYSUI_RESTART_WINDOW` | `600` | Time window in seconds (10 minutes) |
| `SROM_SYSUI_GUARD_FILE` | `/data/adb/smoothrom/sysui-restarts` | Restart timestamp file |

The older `SROM_SYSIUI_*` names still work as fallbacks. Defaults are right
for normal use; only export these names before `service.sh` starts if you are
wrapping or debugging module startup.

### One-step disable and rollback

- **Disable now (keeps files):** disable the module in your root manager, or
  from a computer with `adb`:

  ```sh
  adb shell su -c "touch /data/adb/modules/smoothrom300-allinone/disable"
  ```

  On the phone in Termux, omit `adb shell`:

  ```sh
  su -c "touch /data/adb/modules/smoothrom300-allinone/disable"
  ```

  Reboot afterwards. The module is skipped on the next boot. Remove that
  file only after you fix the offending pack or uninstall the module.
- **Clean rollback / uninstall:** root manager → Modules → SmoothROM v3.1.1
  → Uninstall, then reboot. The uninstall hook disables all `srom300_*`
  overlays, restores captured settings, re-enables the dynamic palette, and
  keeps your wallpapers and tones in shared storage. State files under
  `/data/adb/smoothrom/` may remain.
- **Bootloop or no boot:** see [docs/BOOTLOOP_RECOVERY.md](docs/BOOTLOOP_RECOVERY.md).

## For contributors

```sh
make check
make verify-release
```

`make check` validates the built ZIP layout, metadata, permissions, assets,
and secrets. `make verify-release` requires the ZIP to match
`EXPECTED_SHA256`. Full build and test commands, rules, and release steps are
in [CONTRIBUTING.md](CONTRIBUTING.md).

## Disclaimer

Unofficial customization for the LAVA LXX521. Not affiliated with Lava,
MediaTek, or Google. Use at your own risk.
