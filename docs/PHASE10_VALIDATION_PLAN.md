# Phase 10 — Physical-Device Validation Readiness Plan

Status: readiness plan only. No physical-device operations are performed
in this phase. Execution is strictly limited to repository inspection and
unprivileged tests against isolated `mktemp` fixtures.

Prepared: Wed Dec 09 2026 · Repository: LXX521-SmoothROM · Branch: main ·
HEAD: `9ca9cdc` (synced with origin/main)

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
| Branch | `main` (clean, up-to-date with origin/main) |
| HEAD | `9ca9cdc629352d9ad04e189d3512bce10d58fb7a` |
| Remote HEAD | `9ca9cdc629352d9ad04e189d3512bce10d58fb7a` (identical) |
| Working tree | Clean |
| Tags | `l3.0.1`, `v3.0.0`, `v3.0.1` — untouched |
| v3.1.0 release tag | None — deliberately absent |
| ZIP SHA-256 | `70d79998733b894b0cf399e250b94fc5eb9896f568a47f8a6ea596fa44431131` (matches `EXPECTED_SHA256`) |
| v3.0.1 ZIP SHA-256 | `ff265d7d5745d51318c292b47259c9b3e9a308729e8ca84d5f47946bb17927d6` (unchanged) |
| VERSION | `3.1.0` (development artifact, no stable release) |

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
- Markers: `/magisk` directory or `/sbin/.magisk` path (directory or legacy file)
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
