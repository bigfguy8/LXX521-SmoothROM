# Phase 10 — Physical-Device Validation Readiness Plan

Status: readiness plan only. No physical-device operations are performed
in this phase. Execution is strictly limited to repository inspection and
unprivileged tests against isolated `mktemp` fixtures.

Prepared: Wed Dec 09 2026 · Repository: LXX521-SmoothROM · Branch: main ·
HEAD: `9ca9cdc` (synced with origin/main at audit time). Historical baseline:
current `main` is `c5c6a4d` at `VERSION=3.1.1`.

## 0. Ground rules (safety rules are requirements, not guidelines)

- DO NOT connect ADB.
- DO NOT obtain or use root-shell access.
- DO NOT install, uninstall, or upgrade any module on a device.
- DO NOT reboot any device.
- DO NOT flash or modify boot images or partitions.
- DO NOT switch root managers.
- DO NOT perform physical-device validation of any kind.
- DO NOT modify real "/data/adb" or "/magisk" paths.
- Only repository inspection and unprivileged tests using isolated
  `mktemp` fixtures are permitted.

## 1. Repository baseline (audited, verified)

| Item | Value |
|---|---|
| Branch | `main` (clean, up-to-date with origin/main at audit time) |
| HEAD (audit-time) | `9ca9cdc629352d9ad04e189d3512bce10d58fb7a` — historical |
| Remote HEAD (audit-time) | `9ca9cdc629352d9ad04e189d3512bce10d58fb7a` (identical) — historical |
| HEAD (current) | `c5c6a4d3cfa2b16b181ed7a4c902484bf43210bc` |
| Working tree | Clean |
| Tags | `v3.0.0`, `v3.0.1`, `v3.1.0` — untouched |
| v3.1.1 release tag | None — deliberately absent |
| ZIP SHA-256 (`v3.1.0` artifact) | `70d79998733b894b0cf399e250b94fc5eb9896f568a47f8a6ea596fa44431131` (matches published `v3.1.0` pre-release asset) |
| v3.0.1 ZIP SHA-256 | `931636171ed15c8353fba169cce413daf394b57223191fb8099ac263c718a6b6` (rebuilt from tag `v3.0.1`; see Section 5) |
| VERSION (audit-time) | `3.1.0` (development artifact at audit time) — historical |
| VERSION (current) | `3.1.1` |

Test results at baseline:
- `make lint`: pass · `make build`: pass · `make sums`: pass
- `make check`: 35 ok / 0 fail · `make verify-release`: pass
- `tests/run.sh`: 328 ok / 0 fail
- `tests/simulate.sh`: 44 ok · `tests/lifecycle.sh`: 38 ok
- `tests/check_zips.sh`: 35 ok · `tests/ksu_adapter.sh`: 19 ok
- `tests/magisk_adapter.sh`: 6 ok · `tests/cross_manager.sh`: 23 ok
- `git diff --check`: clean

## 2. Validation plans by platform

### 2.1 Standard KernelSU

**Detection expectations**
- `ksud` present at `/data/adb/ksud` → platform candidate
- No `ksu/log/logcat.log` KernelSU-Next marker → classify as `kernelsu`
- Legacy fallback: `/data/adb/ksu/ksu` executable
- `SROM_ROOT_PLATFORM` = `kernelsu`; standard `srom_lib.sh` path applies

**Installation behavior**
- KernelSU execs `customize.sh` as module installer with `MODPATH` set
  to `modules/<id>` or `modules_update/<id>` (Phase 8 confirmed both
  layouts are one directory below `/data/adb`, so `$MODPATH/../../`
  resolves to `/data/adb`)
- All four adapters are optional: `kernelsu` uses `srom_lib.sh`
  systemless initialization, no dedicated adapter script required

**Module directory and update staging**
- Staging: `/data/adb/modules_update/<id>` → activation at module
  install/enable; upgrades reinstall over existing `<id>` directory

**service.sh execution expectations**
- Sourced from `$MODDIR/system/bin/srom_lib.sh`; waits for boot
  completion (`srom_wait_boot`) and overlays service gate before
  `srom_init`; logs to `$SROM_LOG_FILE`

**uninstall.sh behavior**
- Disables `srom300_*` overlay prefixes only; restores backed-up
  settings keys; never touches other modules' files or settings

**Settings preservation**
- `/data/adb/smoothrom/settings` backed up before change, restored on
  upgrade/uninstall; dynamic-palette marker files preserved during
  install, cleaned only by uninstall restore path

**Upgrade/downgrade considerations**
- Upgrade to/from KernelSU Next or Magisk is unsupported without
  removing the SmoothROM module first (root-manager-specific state
  not shared); downgrade to earlier v3.x reinstalls and then requires
  uninstall→reinstall cycle

**Failure scenarios / recovery precautions**
- `ksud` absent → `kernelsu_next`/`kernelsu` detection returns `none`,
  systemless install proceeds; no crash
- Missing `srom_lib.sh` → service.sh exits 0 gracefully
- Rollback snapshot (`srom_upgrade_atomic`) created before upgrade;
  recovery restores overlays + settings from snapshot

**Evidence required to declare compatibility**
- Physical install log showing `[srom] detected KernelSU platform`
- Post-install `cmd overlay list` showing ≥1 `srom300_` overlay
- Post-reboot `service.sh` exec entry in KernelSU logcat
- Uninstall removal leaving 0 srom300 overlays, settings intact
- Classification: **NOT YET VERIFIED — physical device required**

### 2.2 KernelSU Next

**Detection expectations**
- `/data/adb/ksud` executable + `/data/adb/ksu/log/logcat.log` marker
  → `SROM_ROOT_PLATFORM` = `kernelsu_next` → `ksu_adapter.sh`
  delegation (Phase 8 DEVICE-VERIFIED on physical LXX521 SW_V13)

**Installation behavior**
- Installs to `/data/adb/modules_update/smoothrom300-allinone`, then
  promotes to `/data/adb/modules/smoothrom300-allinone` (Phase 8)
- `ksu_adapter.sh` verifies module.prop/service.sh/uninstall.sh
  presence, creates lock + resource-cache dirs only within fixture
  state (defaults mirror srom_lib.sh)

**Module directory and update staging**
- Same staging layout as standard KernelSU; `ksud module install`
  triggers installer hooks with `MODPATH`

**service.sh execution expectations**
- KernelSU Next execs `service.sh` after boot; boot-time race
  mitigation (overlay-service retry gate) preserved from v3.0.1

**uninstall.sh behavior**
- Same srom300 prefix cleanup + settings restore; unrelated modules
  (ReZygisk, TrickyStore, LSPosed) untouched — verified on hardware
  in Phase 8

**Settings preservation**
- `srom_upgrade_save_state`/`restore_state` verified on Phase 8
  hardware (navigation_mode=2 survived upgrade/reboot)

**Upgrade/downgrade considerations**
- Upgrade verified on hardware (v3.0.0 → v3.1.0); downgrade verified
  (v3.1.0 → stable v3.0.1). Cross-manager upgrades remain unsupported.

**Failure scenarios / recovery precautions**
- `ksud` missing → adapter prints warning, exits 0, install continues
- Interrupted upgrade → atomic snapshot + `srom_upgrade_recover`
  restores previous overlay/settings state

**Evidence required to declare compatibility**
- Phase 8 hardware evidence already recorded (install log,
  post-reboot service.sh exec, overlay count, settings preserved)
- No additional action required unless retesting after code changes

### 2.3 Magisk

**Detection expectations**
- Markers: `/magisk` directory or `/sbin/.magisk` file (legacy)
- Modern: `/data/adb/magisk/magisk` binary, installer `$MAGISKTMP`
  env variable
- Magisk probes run *after* KernelSU family checks so stale Magisk
  artifacts from a previous install cannot misclassify a KernelSU device

**Installation behavior**
- Magisk provides `ui_print` to customize.sh; `MODPATH` set to the
  module directory (install-time depth varies by Magisk version —
  hence the absolute adb-dir probe)
- Adapter `magisk_adapter.sh` verifies module.prop/service.sh/uninstall.sh
  and never creates `/magisk`; exits 0 with warning when absent

**Module directory and update staging**
- Assumed `/data/adb/modules/<id>` layout shared with KernelSU family;
  unproven in this repository for Magisk-specific staging depth

**service.sh execution expectations**
- Magisk executes `service.sh` from the module directory at
  late-start/post-fs stage; conventions assumed equivalent to
  KernelSU family by interface contract, not by observation here

**uninstall.sh behavior**
- Same prefix cleanup + settings restore path; module-agnostic
  settings keys (`navigation_mode`, `theme_customization_overlay_packages`)

**Settings preservation**
- Shared `srom_upgrade.sh` save/restore + `srom_lib.sh` setting
  helpers are manager-agnostic; fallback behavior when Magisk absent

**Upgrade/downgrade considerations**
- Magisk module upgrades reinstall over the same `<id>` directory;
  cross-manager changes require module removal first

**Failure scenarios / recovery precautions**
- `/magisk` missing → adapter falls back (exit 0 warning), systemless
  install proceeds via `srom_lib.sh`
- `MAGISKTMP` unset in non-installer contexts → handled as absence

**Evidence required to declare compatibility**
- Physical install log showing Magisk detection path selected
- `cmd overlay list` showing SmoothROM overlays enabled under Magisk
- Post-reboot service.sh execution under Magisk
- Uninstall leaving zero srom300 overlays, settings intact
- Classification: **NOT YET VERIFIED — physical device required**

## 3. Evidence classification

| Classification | Meaning |
|---|---|
| Source-inspection verified | Confirmed by reading repository code |
| Automated-test verified | Confirmed by test-suite exit codes |
| Simulated-lifecycle verified | Confirmed by fixture-based simulation |
| Physically verified | Confirmed on actual LXX521 hardware (Phase 8, KernelSU Next only) |
| Not yet verified | Requires physical device; explicitly not claimed |

## 4. Cross-references

- `docs/PHASE8_DEVICE_VALIDATION.md` — KernelSU Next physical evidence (retained)
- `docs/PHASE9_CROSS_MANAGER_VALIDATION.md` — Standard KernelSU/Magisk offline report
- `tests/cross_manager.sh` — fixture-based detection/adapter/upgrade tests (23 ok)

## 5. v3.0.1 hash evidence addendum (documentation-only)

The v3.0.1 ZIP hash in Section 1 was corrected from the stale
`ff265d7d5745d51318c292b47259c9b3e9a308729e8ca84d5f47946bb17927d6` to the
tag-rebuild hash below. The stale value was introduced in commit `98cafd4`
and existed only in `docs/PHASE10_SAFETY_CHECKLIST.md` and
`docs/PHASE10_VALIDATION_PLAN.md`; it has no build provenance.

Tag `v3.0.1` metadata:

- Annotated tag object:
  `9849e8fc7db0dd3d7f337272c08fdc6581997b8f`
- Tag target commit:
  `45f6403e15078b5ce08c3ae4f24681985218fa5e`
- `VERSION` at tag: `3.0.1`
- `EXPECTED_SHA256` at tag:
  `931636171ed15c8353fba169cce413daf394b57223191fb8099ac263c718a6b6`
- Both `release_notes_v3.0.1.md` and
  `docs/release-notes/release_notes_v3.0.1.md` record the same SHA-256 and
  `2020927` byte size.

Clean rebuild evidence (prior tag-rebuild run in WSL2 `srom-verify`; not a
fresh device check and not performed in this phase — the WSL2 environment is
separate from the read-only rules above):

- `make build VERSION=3.0.1` produced a `2020927`-byte ZIP with `32` entries.
- `make reproducibility-check VERSION=3.0.1` passed (two clean builds
  identical).
- `make verify-release VERSION=3.0.1` passed against the tag hash above.

This tag rebuild is authoritative for the `v3.0.1` rollback hash precisely
because no GitHub release object or asset exists for that tag. Do not
republish, retag, or reconstruct a release from it.

GitHub evidence:

- `gh release list` shows only `v3.1.0` (Pre-release) and `v3.0.0` (Latest).
- `gh release view v3.0.1` returns `release not found`; no `v3.0.1` release
  object or asset exists.
- Tag CI run `47991049097` built reproducibly, then failed `make test` with
  two checks: stale module name
  `'SmoothROM v3.0.0 ALL-IN-ONE (Liquid Glass Pro)'` and Android 16
  release-note qualification. Upload and publish steps were skipped, matching
  the absent release asset.

No device contact, install, reboot, flash, commit, push, tag, or publication
was performed for this addendum.
