# Phase 10 — Safety Checklist (Readiness Audit)

Complete before any physical-device validation is authorized. Items are
blockers if unchecked.

## A. Prohibited operations — confirm NOT performed/attempted

| # | Prohibited operation | Status |
|---|---|---|
| A1 | ADB connections | ✓ Not performed in this phase |
| A2 | Root-shell access | ✓ Not performed in this phase |
| A3 | Module installation/upgrade/removal on device | ✓ Not performed in this phase |
| A4 | Device reboot | ✓ Not performed in this phase |
| A5 | Firmware/partition flashing | ✓ Not performed in this phase |
| A6 | Root-manager switching | ✓ Not performed in this phase |
| A7 | Physical-device validation | ✓ Not performed in this phase |
| A8 | Modification of real `/data/adb` or `/magisk` paths | ✓ Not performed in this phase |

## B. Repository state

| # | Check | Status |
|---|---|---|
| B1 | Working tree clean | ✓ Clean |
| B2 | HEAD synced with origin/main | ✓ `9ca9cdc` == `9ca9cdc` — audit-time baseline (historical); current `main` is `c5c6a4d` at `VERSION=3.1.1` |
| B3 | No force-push / no history rewrite | ✓ Not performed |
| B4 | No v3.1.0 release tag created | ✓ Absent |
| B5 | Existing tags untouched | ✓ `v3.0.1`, `v3.0.0`, `v3.1.0` |
| B6 | v3.0.1 artifacts preserved | ✓ Tag `v3.0.1` rebuild hash `931636171ed15c8353fba169cce413daf394b57223191fb8099ac263c718a6b6` (`2020927` bytes) matches tag `EXPECTED_SHA256` and tag release notes |
| B7 | `git diff --check` clean | ✓ Clean |
| B8 | Phase 8 evidence retained | ✓ `docs/PHASE8_DEVICE_VALIDATION.md` intact |

Section B records the audit-time repository baseline. The `9ca9cdc` HEAD and
`VERSION=3.1.0` values are historical; current `main` is `c5c6a4d` at
`VERSION=3.1.1`.

Correction note (documentation-only): B6 previously listed a stale
`ff265d7d…` hash. That value was introduced in commit `98cafd4`, had no build
provenance, and appeared only in the two Phase 10 docs. The tag `v3.0.1`
rebuild produces `931636171ed15c8353fba169cce413daf394b57223191fb8099ac263c718a6b6`
(`2020927` bytes, `32` entries), matching tag `EXPECTED_SHA256` and both tag
release-note copies. No GitHub release object or asset exists for `v3.0.1`;
tag CI run `47991049097` built reproducibly, then failed `make test` on two
checks (stale module name `SmoothROM v3.0.0 ALL-IN-ONE (Liquid Glass Pro)` and
Android 16 release-note qualification) before upload/publish steps.

## C. Test automation (run, no modifications to assertions)

| # | Suite | Result |
|---|---|---|
| C1 | `make lint` | ✓ Passed |
| C2 | `make build` | ✓ Passed (35-entry deterministic ZIP) |
| C3 | `make sums` | ✓ Passed |
| C4 | `make check` | ✓ 35 ok / 0 fail |
| C5 | `make verify-release` | ✓ ZIP matches EXPECTED_SHA256 |
| C6 | `tests/run.sh` | ✓ 328 ok / 0 fail ("All checks passed") |
| C7 | `tests/simulate.sh` | ✓ 44 ok / 0 fail |
| C8 | `tests/lifecycle.sh` | ✓ Passed |
| C9 | `tests/check_zips.sh` | ✓ 35 ok / 0 fail |
| C10 | `tests/ksu_adapter.sh` | ✓ 19 ok / 0 fail |
| C11 | `tests/magisk_adapter.sh` | ✓ 6 ok / 0 fail |
| C12 | `tests/cross_manager.sh` | ✓ 23 ok / 0 fail |

## D. Test-integrity assertions

| # | Assertion | Status |
|---|---|---|
| D1 | No test assertion weakened or removed | ✓ Confirmed |
| D2 | KernelSU Next detection remains correct | ✓ 19 ok |
| D3 | Standard KernelSU detection independent | ✓ 23 ok (cross_manager) |
| D4 | Magisk detection independent | ✓ 23 ok (cross_manager) |
| D5 | No adapter creates `/magisk` | ✓ Static assertion + automated test |
| D6 | No adapter removes unrelated modules | ✓ Adapters contain no `rm` |
| D7 | Cleanup operates only within module dir | ✓ uninstall.sh prefix-scoped |
| D8 | Existing configuration preserved | ✓ settings round-trip tested |

## E. Cross-platform coverage

| Platform | Detection | Install/upgrade/rollback/uninstall/reboot | Cleanup/isolation |
|---|---|---|---|
| KernelSU Next | ✓ Physically verified (Phase 8) | ✓ Physically verified | ✓ Physically verified |
| Standard KernelSU | ✓ Simulated/automated | ⬜ Not physically verified | ✓ Simulated |
| Magisk | ✓ Simulated/automated | ⬜ Not physically verified | ✓ Simulated |

## F. Authorization gate

Physical-device validation (completion of Phase 10 execution) is
authorized ONLY when:

- [ ] All rows in Section C pass (re-run immediately before device work)
- [ ] Explicit written authorization for each target platform:
  - Standard KernelSU: □ authorized / □ not authorized
  - KernelSU Next: □ authorized / □ not authorized
  - Magisk: □ authorized / □ not authorized
- [ ] Device identified: LAVA LXX521, SW_V13, Android SDK 35
- [ ] Pre-test device backup captured (module dir + `/data/adb/smoothrom`)
- [ ] Rollback plan documented (stable v3.0.1 ZIP retained on device)

## G. Emergency stop conditions

Stop testing immediately if any of the following occur:
- Unexpected boot failure or bootloop
- Partition or filesystem modification outside module dirs
- Root-manager instability or loss of root access
- Settings or overlays belonging to other modules altered
- Any automated assertion failure on device
