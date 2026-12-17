# SmoothROM LXX521

Systemless KernelSU customization for the **LAVA LXX521 (MT6878)**, built on
runtime resource overlays (RRO). One module, one ZIP, no firmware writes.

The module recolors existing framework and SystemUI resources with colour
tints. It does not add new SystemUI features, animations, or hardware effects,
and it does not override dimension resources: this firmware's `cmd overlay
fabricate` API rejects `TYPE_DIMENSION` (type IDs below 16).

## Current status

This README describes the v3.1.1 release-candidate tree on `main`
(merged from `release/v3.1.1-rc`).

| Item | Value |
|---|---|
| `VERSION` in this tree | `3.1.1` (release candidate; not published) |
| Latest tag | `v3.1.0` (2026-12-09) |
| Latest GitHub release (pre-release) | **SmoothROM v3.1.0 — Development Preview** — assets: `LXX521_SmoothROM_v3.1.0_ALL_IN_ONE_KSU.zip`, `.sha256`, `SHA256SUMS.txt` |
| Stable line | v3.0.x — tag `v3.0.1` is the stable target; GitHub's "Latest" release marker currently points at **SmoothROM v3.0.0 — LXX521** (tag `v3.0.0`; `v3.0.1` has no GitHub release object) |
| Archived tags | `v2.2.3-fix` (legacy v2 line) |

`v3.1.1` is a **release candidate**, not a stable release and not yet
published; it requires approval before any tag or release. The published
`v3.1.0` pre-release is unchanged, and the stable line remains v3.0.x
(`v3.0.1` tag). Use the `v3.1.0` pre-release to test KernelSU Next /
KernelSU / Magisk adapter selection today.

Check the live state any time:

- Latest release: <https://github.com/bigfguy8/LXX521-SmoothROM/releases/latest>
- All releases: <https://github.com/bigfguy8/LXX521-SmoothROM/releases>
- Tags: <https://github.com/bigfguy8/LXX521-SmoothROM/tags>

## Requirements

- LAVA LXX521 on stock **SW_V13** firmware
- Android 15 (SDK 35); the installer rejects older SDKs
- Android 16 is best-effort and untested
- KernelSU-Next for the stable v3.0.x line; the v3.1.x line adds standard
  KernelSU and Magisk adapters (see the platform note below)

Other devices and firmware are unsupported. There is no OTA survival guarantee.

## Platform support (v3.1.1 release candidate)

`v3.1.1` is a release candidate on `main` (merged from
`release/v3.1.1-rc`); it has no tag or GitHub release yet. The published
`v3.1.0` pre-release is unchanged, and the stable v3.0.x line (tag `v3.0.1`)
remains the supported stable install.

The v3.1.x installer detects the root platform in this priority order and
delegates only when the corresponding markers are present:

1. **KernelSU Next** — `ksud` executable plus its log/interface markers;
   handled by `modules/all-in-one-v300/ksu_adapter.sh`.
2. **KernelSU** — standard KernelSU executable; handled by the shared
   `srom_lib.sh` systemless path.
3. **Magisk** — `/magisk` or `/sbin/.magisk` (directory or legacy file);
   handled by `modules/all-in-one-v300/magisk_adapter.sh`.
4. **None** — no root-manager markers; the default systemless path applies.

Shared upgrade/persistence helpers (settings save/restore, additive media
copy used by `service.sh` on every boot, rollback snapshot/recovery, and
post-upgrade verification) live in `srom_upgrade.sh` and are common to all
four cases. Every adapter falls back gracefully (warning, install continues)
when its platform components are missing.

**Verification status:** the adapter selection, fallback behaviour,
reproducibility, and ZIP integrity are **code-verified and simulated** on a
clean Linux checkout and in earlier Termux/Linux CI runs: `make lint`,
`make build`, `make reproducibility-check`, `make sums`, `make check`,
`make verify-release`, `make test` (`tests/run.sh`, `tests/simulate.sh`,
`tests/lifecycle.sh`), and `make test-adapters` (`tests/ksu_adapter.sh`,
`tests/magisk_adapter.sh`, `tests/cross_manager.sh`). `tests/check_zips.sh`
runs via `make check`. They are **not device-verified**: no KernelSU Next,
KernelSU, or Magisk compatibility claim is made without physical LAVA
LXX521 hardware testing.

## Install

1. Pick a release from the [Releases page](https://github.com/bigfguy8/LXX521-SmoothROM/releases)
   and download its ZIP, `.sha256` sidecar, and `SHA256SUMS.txt`.
   - Stable v3.0.x: `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip` is the
     current GitHub "Latest" release asset; tag `v3.0.1` is the stable
     v3.0.x target and can be built with `make build` from that tag.
   - Published development preview: `LXX521_SmoothROM_v3.1.0_ALL_IN_ONE_KSU.zip`
     from the `v3.1.0` pre-release.
   - v3.1.1 release candidate: not published; build from this tree and
     await approval before creating a tag or release.
2. Verify the archive:
   ```sh
   sha256sum -c SHA256SUMS.txt
   ```
3. Open KernelSU Manager → Modules → Install from storage.
4. Select the ZIP, install, and reboot.

The installer removes superseded v2.4.x through v2.9.x module IDs automatically.
Shared-storage wallpapers and tones are additive and are never deleted.

## What it does

- **103 colour-tint overlay definitions** across the framework palette and
  SystemUI surfaces: status bar, Quick Settings / Control Center, notification
  surfaces, lock screen, volume, power, brightness, navigation, dialogs,
  battery/charging indicators, and related elements. **96 resolve on LXX521
  SW_V13**; targets absent from the firmware are skipped.
- **Eight selectable styles:** `ios`, `crystal`, `frosted`, `neon`, `aqua`,
  `minimal`, `aurora`, `sunrise`.
- **Media:** 6 original wallpapers (1080×2400 JPEG), 5 tones (Ogg Vorbis), and a
  boot animation (720×1600, 36 frames, 12 fps, 3 seconds).
- **Opt-in gestures** via `/data/adb/smoothrom/gestures.conf` (`ENABLE=1`).
- **Per-pack opt-out** via `/data/adb/smoothrom/disabled.conf`.

Nothing in `/system`, `/vendor`, or `/product` is written or remounted. The
module uses runtime overlays plus backed-up Secure Settings changes for the
dynamic-palette source and opt-in gestures.

The visual packs are colour tints. "Dynamic Island", "live activities",
"charging", and "edge lighting" are labels for groups of existing UI resources,
not new features. The palette pack clears the wallpaper-derived color source for
a deterministic static palette and restores it on uninstall; it does not add
adaptive wallpaper colors.

## Verify

```sh
sha256sum -c LXX521_SmoothROM_v<version>_ALL_IN_ONE_KSU.zip.sha256
# or, from the release directory:
sha256sum -c SHA256SUMS.txt
```

The `v3.1.1` release-candidate artifact built from this tree is audited at
SHA-256
`efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612`
(recorded in `EXPECTED_SHA256`). The published `v3.1.0` pre-release asset is
unchanged and corresponds to tag `v3.1.0` (SHA-256
`70d79998733b894b0cf399e250b94fc5eb9896f568a47f8a6ea596fa44431131`).

## Build and test

```sh
make lint                   # shellcheck + syntax + Python build-script compile
make build                  # deterministic single ALL-IN-ONE ZIP + sidecar
make test                   # static, palette, overlay, simulation, lifecycle
make test-adapters          # Linux: KernelSU + Magisk + cross-manager adapter suites
make sums                   # SHA256SUMS.txt
make check                  # ZIP layout, metadata, permissions, assets, secrets
make verify-release         # require the ZIP to match EXPECTED_SHA256
make reproducibility-check  # two clean builds must have the same SHA-256
make release                # reproducible build + test + check + sums + hash gate
```

`make test-adapters` runs `tests/ksu_adapter.sh`, `tests/magisk_adapter.sh`,
and `tests/cross_manager.sh`; both Linux CI workflows (`lint.yml` and
`build.yml`) invoke it on `ubuntu-latest`. On Windows Git Bash/MSYS,
`chmod +x` fixture files are not reliably reported by `[ -x ]`, so those
suites fail locally. Use `make test` on Windows/MSYS and run
`make test-adapters` on Linux, Termux, or Linux CI.

Build output (name derives from `VERSION`, currently `3.1.1`):

- `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip`
- `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip.sha256`
- `SHA256SUMS.txt`

`tools/build_zip.py` writes sorted entries with fixed timestamps, normalized
modes (`0755` directories/scripts, `0644` other files), and stored compression
so clean builds are byte-identical. `EXPECTED_SHA256` records the audited
artifact hash. The release workflow runs the reproducibility check, test suite,
artifact checks, and `make verify-release` before publishing. Both Linux CI
workflows also run `make test-adapters`.

## Upgrade, rollback, and recovery

- **Upgrade from v2.4.x through v2.9.x:** install the current release over the
  old module and reboot. Superseded module IDs are scheduled for removal; their
  uninstall hooks restore legacy theme and gesture backups before v3 applies its
  own. Orphaned `srom240_theme.*`, `srom240_gestures.*`, `srom280_gestures.*`,
  and `srom290_gestures.*` backups are adopted on the next boot only when the
  live value still matches what the old module applied.
- **Upgrade from v3.0.x:** reinstall the ZIP and reboot. Overlay application is
  idempotent.
- **Rollback:** remove the installed module, reboot, install the previous ZIP,
  and reboot.
- **Uninstall:** remove the module in KernelSU Manager and reboot. The uninstall
  hook disables the module's overlays, restores any settings it changed,
  re-enables the dynamic-palette overlays it disabled, and keeps your
  wallpapers and tones in shared storage. State files under
  `/data/adb/smoothrom` may remain.
- **No boot:** use the safe-mode or module-disable procedure supported by your
  KernelSU-Next build, or create
  `/data/adb/modules/smoothrom300-allinone/disable` from ADB/recovery and
  reboot. If the SystemUI restart fail-safe already created that file, delete
  it only after disabling the offending overlay pack or removing the module.
  Removing the module directory is the fallback. Runtime overlays do not
  survive a reboot, but Secure Settings changes may need manual restoration
  from `/data/adb/smoothrom/backup/`. See `docs/BOOTLOOP_RECOVERY.md`.

## Known limitations

- Tints are limited to resources exposed by the installed firmware; missing
  resources are skipped. On LXX521 SW_V13, 96 of the 103 colour overlay
  definitions resolve.
- Dimension overrides are unsupported: the firmware's `cmd overlay fabricate`
  API rejects `TYPE_DIMENSION` (type IDs must be 16–31).
- Android 16 is untested and may expose a different resource surface.
- Fonts and icons are documentation-only slots; no font or icon files are
  bundled.
- Uninstall restores the settings values captured before installation. If you
  change those settings while the module is installed, the backup wins.
- SystemUI restarts when changes are applied; expect a brief visual reload.
  After 3 restarts within 10 minutes the fail-safe stops issuing `kill -9`
  and creates `/data/adb/modules/smoothrom300-allinone/disable`. Remove that
  file only after fixing the cause (see `docs/BOOTLOOP_RECOVERY.md`).
- No OTA survival guarantee.

## Safety

- No partition remounts, `setenforce`, `resetprop`, `dd`, or firmware writes.
- No APK signing keys, keystores, or credentials are stored in the repository.
- Overlays are runtime RROs; the release ZIP contains no system app/framework
  payload.

## Repository layout

```text
lib/srom_lib.sh                 shared runtime library
modules/all-in-one-v300/        KernelSU module (scripts, assets, media)
modules/smoothrom240-*          legacy v2.4-v2.9 module trees (not built)
archive/                        superseded legacy trees, Phase 2 RRO, Termux evidence
recovery-patches/               FBE decryption / recovery patch helpers
docs/                           recovery, validation, and analysis docs
docs/reports/                   historical audit, compatibility, and device-validation reports
docs/release-notes/             per-version release notes (release_notes_v*.md)
tools/                          deterministic ZIP builder, asset generators, device helpers
tests/                          static, simulation, lifecycle, adapter tests
.github/workflows/lint.yml      lint + reproducible build + test + Linux adapter tests + artifact checks
.github/workflows/build.yml     tag/manual release build + hash gate
Makefile                        single source of truth for builds
EXPECTED_SHA256                 audited release artifact hash
VERSION                         release version (3.1.1 release candidate)
CHANGELOG.md                    release history
CONTRIBUTING.md                 contribution and verification guidance
```

## Disclaimer

Unofficial customization for the Lava LXX521. Not affiliated with Lava,
MediaTek, or Google. Use at your own risk.
