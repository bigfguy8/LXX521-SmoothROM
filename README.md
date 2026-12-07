# SmoothROM LXX521

Systemless KernelSU customization for the **LAVA LXX521 (MT6878)**, built on
runtime resource overlays (RRO). One module, one ZIP, no firmware writes.

## Requirements

- LAVA LXX521 on stock **SW_V13** firmware
- Android 15 (SDK 35); Android 16 is best-effort
- KernelSU-Next

## Install

1. Download `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip` and `SHA256SUMS.txt`.
2. Verify the archive:
   ```sh
   sha256sum -c SHA256SUMS.txt
   ```
3. Open KernelSU Manager -> Modules -> Install from storage.
4. Select the ZIP, install, and reboot.

The installer removes superseded v2.4.x and v2.5.x module IDs automatically.
Shared-storage wallpapers and tones are additive and are never deleted.

## What it does

- **109 runtime RRO overlays** across framework palette, SystemUI, lock screen,
  status bar, Control Center, notifications, volume, power, brightness,
  navigation, dialogs, charging, edge lighting, live activities, and rounded
  dimensions.
- **Eight selectable styles:** `ios`, `crystal`, `frosted`, `neon`, `aqua`,
  `minimal`, `aurora`, `sunrise`.
- **Media:** 6 original wallpapers, 5 tones, and a boot animation.
- **Opt-in gestures** via `/data/adb/smoothrom/gestures.conf` (`ENABLE=1`).
- **Per-pack opt-out** via `/data/adb/smoothrom/disabled.conf`.

Nothing in `/system`, `/vendor`, or `/product` is written or remounted. The
module uses runtime overlays plus backed-up Secure Settings changes for the
dynamic-palette source and opt-in gestures.

## Verify

```sh
sha256sum -c LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip.sha256
# or, from the release directory:
sha256sum -c SHA256SUMS.txt
```

## Build and test

```sh
make lint      # shellcheck + syntax
make build     # single ALL-IN-ONE ZIP + sidecar checksum
make test      # static, palette, overlay, simulation, lifecycle tests
make sums      # SHA256SUMS.txt
make check     # ZIP layout, metadata, permissions, assets, secrets
make release   # build + test + sums + check
```

Build output:

- `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip`
- `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip.sha256`
- `SHA256SUMS.txt`

## Uninstall

Remove the module in KernelSU Manager and reboot. The uninstall hook disables
the module's overlays, restores any settings it changed, and keeps your
wallpapers and tones in shared storage.

## Safety

- No partition remounts, `setenforce`, `resetprop`, `dd`, or firmware writes.
- No APK signing keys, keystores, or credentials are stored in the repository.
- Overlays are runtime RROs; the release ZIP contains no system app/framework
  payload.

## Repository layout

```text
lib/srom_lib.sh                 shared runtime library
modules/all-in-one-v300/        KernelSU module (scripts, assets, media)
tests/                          static, simulation, and lifecycle tests
.github/workflows/lint.yml      lint + build + test + artifact verification
.github/workflows/build.yml     tag/manual release build
Makefile                        single source of truth for builds
VERSION                         release version (3.0.0)
```

## Disclaimer

Unofficial customization for the Lava LXX521. Not affiliated with Lava,
MediaTek, or Google. Use at your own risk.
