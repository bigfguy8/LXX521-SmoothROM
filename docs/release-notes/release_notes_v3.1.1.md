# SmoothROM v3.1.1 — Release Candidate Notes

> **Release candidate only.** These notes describe the v3.1.1 release
> candidate on `main` (merged from `release/v3.1.1-rc`). No `v3.1.1` tag,
> GitHub release, or published asset exists yet. The existing immutable
> `v3.1.0` pre-release and its asset are unchanged. v3.1.1 is not a stable
> release; the stable tag remains **v3.0.1**.

## Status

- Runtime behaviour builds on the v3.1.0 development line and the v3.0.1
  colour-only ALL-IN-ONE module: 103 colour-tint overlay definitions, 96
  resolving on LXX521 SW_V13. Dimension overrides are not fabricated because
  this firmware's `cmd overlay fabricate` API rejects type IDs below 16.
- Boot animation: 720×1600, 36 frames at 12 fps, 3 seconds.
- Verification: **code-verified and simulated** on a clean Linux checkout
  (`make lint`, `make build`, `make reproducibility-check`, `make test`,
  `make test-adapters`, `make sums`, `make check`, `make verify-release`).
  **Not device-verified** — no compatibility claim is made for any root
  platform without physical LAVA LXX521 hardware testing.

## Changes since v3.1.0

- Added a SystemUI restart crash guard in `lib/srom_lib.sh` (post-tag fix;
  changes the deterministic ZIP). Guard overrides now use `SROM_SYSUI_*`
  with fallback to the earlier `SROM_SYSIUI_*` spelling.
- Archived historical reports and legacy trees; refreshed repository layout.
- Added Linux CI coverage for `make test-adapters` (`tests/ksu_adapter.sh`,
  `tests/magisk_adapter.sh`, and `tests/cross_manager.sh`); the adapter
  suites now exercise the real detection function extracted from
  `customize.sh`.
- Synchronized release metadata and notes for v3.1.1 (`versionCode=3110`).
- Fixed Magisk `/sbin/.magisk` detection to recognize both directories and
  legacy files in `customize.sh` and `magisk_adapter.sh`, and stopped
  adapters from claiming verification complete on fallback paths.
- Repaired `srom_upgrade.sh`: preserves `=` in theme source values, falls
  back to the Android `settings` command, snapshots/restores overlays,
  settings, backup directories, and wallpapers at correct paths, verifies
  live or legacy settings, and is now loaded by `service.sh` for additive
  media preservation.
- Repository polish: dynamic Makefile/help and module banner version text,
  corrected README wording for the merged `main` tree, and updated docs.

## Included v3.1.0 development features

- Root-platform detection in `customize.sh`, in priority order:
  KernelSU Next (`ksud` plus its log/interface markers) > KernelSU >
  Magisk (`/magisk` or `/sbin/.magisk`, directory or file) > none
  (systemless fallback).
- KernelSU Next adapter (`ksu_adapter.sh`) and Magisk adapter
  (`magisk_adapter.sh`) with graceful fallback when platform components are
  missing.
- Shared upgrade/persistence logic (`srom_upgrade.sh`): settings
  save/restore, additive media preservation on shared storage, atomic
  rollback snapshot/recovery, and post-upgrade settings verification.
- Standard KernelSU and no-root installs continue through the shared
  `srom_lib.sh` systemless path.

## Requirements

- LAVA LXX521 on stock SW_V13 firmware.
- Android 15 (SDK 35) is the supported target; the installer rejects older
  SDKs. Android 16 is best-effort and untested.
- KernelSU-Next was the v3.0.1 stable target. KernelSU and Magisk handling
  is code-supported and simulated only; it is not device-tested.

## Release-candidate artifact

| File | SHA-256 |
| --- | --- |
| `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip` (2046822 bytes) | `efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612` |

`EXPECTED_SHA256` records the audited hash above for the v3.1.1 release
candidate tree; `make verify-release` fails if the built ZIP does not match
it. The existing published `v3.1.0` pre-release asset remains the tag build
(2039390 bytes,
`70d79998733b894b0cf399e250b94fc5eb9896f568a47f8a6ea596fa44431131`) and is
not modified.
