# Contributing to SmoothROM LXX521

Thanks for helping improve SmoothROM for the **LAVA LXX521 on stock `SW_V13`**
(Android 15, SDK 35). The project ships one deterministic systemless ZIP built
from `modules/all-in-one-v300/` plus `lib/srom_lib.sh`.

Current release-candidate artifact:

| | |
|---|---|
| File | `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip` |
| Size | `2,046,822` bytes |
| SHA-256 | `efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612` |
| Module ID | `smoothrom300-allinone` |

This tree is the v3.1.1 release candidate; no `v3.1.1` tag or release exists
yet. The published v3.1.0 preview and v3.0.1 stable assets are unchanged.

## Ground rules

- Target device/firmware only: LAVA LXX521 on stock `SW_V13`, Android 15
  (SDK 35). Android 16 is best-effort and untested.
- Do not add `/system`, `/vendor`, or `/product` writes, partition remounts,
  `setenforce`, `resetprop`, `dd`, or firmware flashing steps.
- Do not commit signing keys, keystores, credentials, or personal device
  fingerprints/evidence. Historical device evidence stays out of release
  sources.
- Keep the single ZIP release model intact: `modules/all-in-one-v300/` plus
  `lib/srom_lib.sh`, built through `Makefile` and `tools/build_zip.py`.
- Be precise about compatibility: KernelSU Next, KernelSU, and Magisk
  handling is code-simulated only. APatch uses the shared KernelSU-compatible
  fallback and is untested. Never describe simulated checks as hardware
  validation.

## Repository layout

- `lib/srom_lib.sh` — shared runtime library.
- `modules/all-in-one-v300/` — active module (scripts, assets, media).
- `modules/smoothrom240-*` — legacy v2.4-v2.9 module trees (not built).
- `tools/` — deterministic ZIP builder, asset generators, and device helpers
  (`tools/check_smoothrom.sh`, `tools/test_after_reboot.sh`).
- `tests/` — static, simulation, lifecycle, and adapter suites.
- `docs/` — active guides, release notes, and historical reports:
  `docs/BOOTLOOP_RECOVERY.md`, `docs/release-notes/`, `docs/reports/`.
- `archive/` — superseded legacy trees and development evidence (never built).
- `recovery-patches/` — recovery/decryption helper patches.
- `Makefile`, `VERSION`, `EXPECTED_SHA256`, `SHA256SUMS.txt`, and the built
  ZIP/sidecar.

## Verify the artifact and docs commands

Run from the repository root:

```sh
sha256sum LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip
sha256sum -c LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip.sha256
sha256sum -c SHA256SUMS.txt
```

The SHA-256 must be
`efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612` and the
ZIP size must be `2,046,822` bytes.

Keep these user commands and paths identical across [README.md](README.md),
this file, and [docs/BOOTLOOP_RECOVERY.md](docs/BOOTLOOP_RECOVERY.md):

- On-device check (phone, Termux): `sh tools/check_smoothrom.sh`
- Reboot comparison check (computer with `adb`): `sh tools/test_after_reboot.sh`
  — this script runs `adb reboot` itself.
- Module disable marker:
  `/data/adb/modules/smoothrom300-allinone/disable`
- Crash-guard state file: `/data/adb/smoothrom/sysui-restarts`
- Crash-guard overrides: `SROM_SYSUI_MAX_RESTARTS` (default `3`),
  `SROM_SYSUI_RESTART_WINDOW` (default `600`), `SROM_SYSUI_GUARD_FILE`
  (default `/data/adb/smoothrom/sysui-restarts`); older `SROM_SYSIUI_*` names
  remain accepted as fallbacks.
- State/config directory: `/data/adb/smoothrom/` (`style.conf`,
  `disabled.conf`, `gestures.conf`, `backup/`)
- Log file: `/cache/smoothrom_v300_allinone.log`

## Build and verification

Run from the repository root (Linux, Termux, or Git Bash/WSL):

```sh
make lint                   # shellcheck (if installed) + Python build-script compile
make build                  # deterministic ALL-IN-ONE ZIP + sidecar
make reproducibility-check  # two clean builds must share one SHA-256
make test                   # static, palette, overlay, simulation, lifecycle
make test-adapters          # Linux: KernelSU + Magisk + cross-manager suites
make sums                   # write SHA256SUMS.txt
make check                  # ZIP layout, metadata, permissions, assets, secrets
make verify-release         # ZIP must match EXPECTED_SHA256 and sidecars
```

`make test-adapters` runs `tests/ksu_adapter.sh`, `tests/magisk_adapter.sh`,
and `tests/cross_manager.sh`. It is Linux-only in practice: on Windows
Git Bash/MSYS, `[ -x ]` does not reliably report `chmod +x` fixture files.
Use `make test` locally on Windows and let Linux CI or a Linux/Termux host run
`make test-adapters`. Both CI workflows (`.github/workflows/lint.yml` and
`.github/workflows/build.yml`) run it on `ubuntu-latest`.

Before committing documentation or code changes, run `make check`,
`make verify-release`, and `git diff --check`. Keep `make test` and,
on Linux/Termux, `make test-adapters` green. `make release` chains the
reproducible build, tests, sums, checks, and hash gate.

Do not change `EXPECTED_SHA256` unless the artifact change is intentional.
When it is, rebuild reproducibly and update the artifact sidecar,
`SHA256SUMS.txt`, `docs/release-notes/release_notes_v<version>.md`,
`CHANGELOG.md`, and every SHA-256 reference in [README.md](README.md),
this file, and [docs/BOOTLOOP_RECOVERY.md](docs/BOOTLOOP_RECOVERY.md)
together.

## Change scope

- `modules/all-in-one-v300/module.prop` version must match `VERSION`; the
  build injects `version`, `versionCode`, support URL, and release URL.
- New overlay resources must use the `srom300_` prefix and colour literals or
  `$SROM_*` palette references only (`cmd overlay fabricate` rejects
  `TYPE_DIMENSION` on this firmware).
- Legacy module IDs (`smoothrom240-*` through `smoothrom290-*`) stay in the
  installer's removal/upgrade list; do not repurpose them.
- Keep the SystemUI crash guard behavior and `SROM_SYSUI_*` names (with
  `SROM_SYSIUI_*` fallback) aligned with the docs and tests.
- Update `tests/run.sh` and relevant tests when changing scripts, overlays,
  partitions, or root-manager handling. Keep all checks green.
- Active instructions belong in `README.md`, `CONTRIBUTING.md`, or `docs/`
  (recovery in `docs/BOOTLOOP_RECOVERY.md`). Historical material belongs in
  `docs/reports/` or `archive/`.

## Submitting a change

1. Describe the user-visible effect and the device/firmware/root-manager
   assumption.
2. Include the verification commands you ran and their results
   (`make check`, `make verify-release`, tests, `git diff --check`).
3. State anything not device-verified explicitly; simulated checks are not
   hardware validation.
4. For a release version bump, update `VERSION`, `module.prop`,
   `docs/release-notes/release_notes_v<version>.md`, `CHANGELOG.md`,
   `EXPECTED_SHA256`, the sidecar/sums, and all docs hash references together.
