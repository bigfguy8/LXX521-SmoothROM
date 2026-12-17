# Contributing to SmoothROM LXX521

Thanks for helping improve SmoothROM for the Lava LXX521 (MT6878, Android 15
SDK 35). This is a systemless KernelSU module: runtime RRO overlays only, no
firmware writes, no partition remounts, and no secrets in the tree.

## Ground rules

- Target device only: LAVA LXX521 on stock SW_V13, Android 15 (SDK 35).
- Do not add `/system`, `/vendor`, or `/product` writes, `mount -o remount`,
  `setenforce`, `resetprop`, `dd`, or firmware flashing steps.
- Do not commit APK signing keys, keystores, credentials, or personal device
  fingerprints/evidence. Historical device evidence stays out of release
  sources.
- Keep the single ZIP release model intact: `modules/all-in-one-v300/` plus
  `lib/srom_lib.sh`, built through `Makefile` and `tools/build_zip.py`.

## Repository layout

- `lib/srom_lib.sh` — shared runtime library.
- `modules/all-in-one-v300/` — active KernelSU module.
- `tools/` — deterministic ZIP builder, asset generators, helper scripts.
- `tests/` — static, simulation, lifecycle, and adapter tests.
- `docs/` — recovery, validation, and analysis docs.
- `docs/reports/` — historical audit and device-validation reports.
- `docs/release-notes/` — per-version release notes (`release_notes_v*.md`).
- `archive/` — superseded legacy trees and development evidence (never built).

## Development and verification

Run from the repository root (Git Bash, WSL, Linux, or Termux):

```sh
make lint                   # shellcheck + syntax + Python build-script compile
make build                  # deterministic ALL-IN-ONE ZIP + sidecar
make reproducibility-check  # two clean builds must share one SHA-256
make test                   # static, simulation, lifecycle
make test-adapters          # Linux: KernelSU + Magisk + cross-manager suites
make sums                   # SHA256SUMS.txt
make check                  # ZIP layout, metadata, permissions, assets, secrets
make verify-release         # artifact must match EXPECTED_SHA256
```

`make test` must pass locally; before a release tag, Linux CI must pass all
of the above, including `make test-adapters`. `make release` runs the build,
test, sums, check, and hash gate.

`make test-adapters` runs `tests/ksu_adapter.sh`, `tests/magisk_adapter.sh`,
and `tests/cross_manager.sh`. It is Linux-only in practice: on Windows Git
Bash/MSYS, `[ -x ]` does not reliably report `chmod +x` fixture files.
Both `.github/workflows/lint.yml` and `.github/workflows/build.yml` run it
on `ubuntu-latest`. Local Windows/MSYS contributors should use `make test`
and leave adapter execution to Linux CI or a Linux/Termux host. Do not update
`EXPECTED_SHA256` unless the artifact change is the point of the release;
update `docs/release-notes/release_notes_v<version>.md` and `CHANGELOG.md`
with the artifact SHA-256 at the same time.

## Change scope

- `modules/all-in-one-v300/module.prop` version must match `VERSION`; the build
  injects `version`, `versionCode`, and support/release URLs.
- New overlay resources must use the `srom300_` prefix and colour literals or
  `$SROM_*` palette references only (`cmd overlay fabricate` rejects
  `TYPE_DIMENSION` on this firmware).
- Legacy module IDs (`smoothrom240-*` through `smoothrom290-*`) stay in the
  installer's removal/upgrade list; do not repurpose them.
- Update `tests/run.sh` and the relevant tests when changing scripts or
  overlay packs; adapter or root-detection changes must keep
  `make test-adapters` green in Linux CI. Keep every check green.
- Historical documentation belongs in `docs/reports/` or `archive/`; active
  instructions belong in `README.md`, `docs/`, or `docs/release-notes/`.

## Submitting a change

1. Describe the user-visible effect and the device/firmware assumption.
2. Include the verification commands you ran and their results.
3. Bump `VERSION`, `module.prop`, `docs/release-notes/`, and `CHANGELOG.md`
   together for a release.
4. Note anything not device-verified explicitly; simulated checks are not
   hardware validation.
