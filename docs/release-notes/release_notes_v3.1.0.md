# SmoothROM v3.1.0 — Development Notes

> **Development snapshot only.** These notes describe the in-development
> v3.1.0 tree. Tag `v3.1.0` and a GitHub pre-release exist, but v3.1.0 is
> not a stable release. The current stable release remains **v3.0.1**; its
> ZIP, tags, and notes are unchanged.

## Status

- Runtime behaviour is inherited from the v3.0.1 colour-only ALL-IN-ONE
  module (103 colour-tint overlay definitions, 96 resolving on LXX521
  SW_V13; dimension overrides are not fabricated because this firmware's
  `cmd overlay fabricate` API rejects type IDs below 16).
- Boot animation: 720×1600, 36 frames at 12 fps, 3 seconds.
- Verification: **code-verified and simulated** in Termux (`make lint`,
  `make build`, `make sums`, `make check`, `make verify-release`, and the
  `tests/` suites). **Not device-verified** — no compatibility claim is
  made for any root platform without physical LAVA LXX521 hardware testing.

## What's new in development

- Root-platform detection in `customize.sh`, in priority order:
  KernelSU Next (`ksud` plus its log/interface markers) > KernelSU >
  Magisk (`/magisk` or `/sbin/.magisk`) > none (systemless fallback).
- KernelSU Next adapter (`ksu_adapter.sh`) and Magisk adapter
  (`magisk_adapter.sh`): each verifies its platform interface only when
  its platform is detected, and falls back gracefully (warning, install
  continues) when platform components are missing.
- Shared upgrade/persistence logic (`srom_upgrade.sh`): user-settings
  save/restore, additive (never-deleting) media preservation on shared
  storage, atomic rollback snapshot and recovery, and post-upgrade
  settings verification — common to all root platforms.
- Standard KernelSU and no-root installs continue through the existing
  shared `srom_lib.sh` systemless path.

## Requirements

- LAVA LXX521 on stock SW_V13 firmware.
- Android 15 (SDK 35) is the supported target; the installer rejects
  older SDKs. Android 16 is best-effort and untested.
- KernelSU-Next was the v3.0.1 stable target. KernelSU and Magisk
  handling in this development tree is code-supported and simulated
  only; it is not device-tested.

## Development artifact

| File | SHA-256 |
| --- | --- |
| `LXX521_SmoothROM_v3.1.0_ALL_IN_ONE_KSU.zip` (2043158 bytes) | `8eb3b7edc8f0adc274e771dc3b377ac84e06937fd1f3b59bcf65a7b138f96406` |

`EXPECTED_SHA256` records the audited hash above for the current `main`
tree; `make verify-release` fails if the built ZIP does not match it.
Commit `adb21f0` added a SystemUI crash guard to `lib/srom_lib.sh` after
tag `v3.1.0`, which changed the deterministic ZIP; the published `v3.1.0`
pre-release asset remains the tag build (2039390 bytes,
`70d79998733b894b0cf399e250b94fc5eb9896f568a47f8a6ea596fa44431131`).
This development artifact is not a stable release and must not be
published as one.
