# Phase 10 — Test Matrix

Classification per row: Source-inspection / Automated-test / Simulated-lifecycle /
Physically verified / Not yet verified.

## A. Detection (run against isolated mktemp fixtures only)

| # | Test | Expected result | Standard KSU | KernelSU Next | Magisk | Classification |
|---|---|---|---|---|---|---|
| A1 | `ksud` absent, no markers → `none` | `SROM_ROOT_PLATFORM=none` | ✓ sim | ✓ sim | ✓ sim | Simulated-lifecycle verified |
| A2 | `ksud` + `ksu/log/logcat.log` → Next | `kernelsu_next` | ✗ N/A | ✓ device | ✗ N/A | Physically verified (Phase 8) |
| A3 | `ksud` without logcat.log → standard KSU | `kernelsu` | ✓ sim | ✓ sim | ✗ N/A | Simulated-lifecycle verified |
| A4 | `ksud` + stale Magisk binary → Next | `kernelsu_next` (Next priority) | ✓ sim | ✓ sim | ✓ sim | Automated-test verified |
| A5 | `ksu/ksu` legacy executable → standard KSU | `kernelsu` | ✓ sim | ✓ sim | ✗ N/A | Simulated-lifecycle verified |
| A6 | `/magisk` or `/sbin/.magisk` only → Magisk | `magisk` | ✗ N/A | ✗ N/A | ✓ sim | Simulated-lifecycle verified |
| A7 | `<adb>/magisk/magisk` binary → Magisk | `magisk` | ✗ N/A | ✗ N/A | ✓ sim | Simulated-lifecycle verified |
| A8 | `$MAGISKTMP` set → Magisk | `magisk` | ✗ N/A | ✗ N/A | ✓ sim | Automated-test verified |
| A9 | Stale Magisk files on KernelSU device → not misclassified | `kernelsu`/`kernelsu_next` | ✓ sim | ✓ device | ✓ sim | Automated-test verified |

## B. Adapter sourcing & fallback (fixture environments)

| # | Test | Expected result | Std KSU | KSNext | Magisk | Classification |
|---|---|---|---|---|---|---|
| B1 | Adapter sourced, platform markers present | exit 0, verification lines printed | ✓ sim | ✓ device | ✓ sim | Simulated-lifecycle verified |
| B2 | Adapter sourced, executable missing | exit 0, warning printed, install continues | ✓ sim | ✓ device | ✓ sim | Simulated-lifecycle verified |
| B3 | Empty `MODPATH` | exit 0, module-prop-missing warning | ✓ sim | ✓ sim | ✓ sim | Automated-test verified |
| B4 | No `mkdir /magisk` in any script | static assertion passes | ✓ sim | ✓ sim | ✓ sim | Automated-test verified |
| B5 | Adapters contain no `rm` commands | static assertion passes | ✓ sim | ✓ sim | ✓ sim | Automated-test verified |
| B6 | No filesystem side effects outside fixture state dirs | snapshot equality before/after | ✓ sim | ✓ sim | ✓ sim | Automated-test verified |

## C. Shared upgrade/persistence logic (`srom_upgrade.sh`)

| # | Test | Expected result | Classification |
|---|---|---|---|
| C1 | `srom_upgrade_save_state` → navigation/theme/palette files | files written with `NAV_BEFORE=2` etc. | Simulated-lifecycle verified |
| C2 | `srom_upgrade_restore_state` → settings restored | `setting navigation_mode=2` call logged | Simulated-lifecycle verified |
| C3 | Round-trip under each platform label | pass for kernelsu_next/kernelsu/magisk/none | Automated-test verified |
| C4 | `srom_upgrade_platform_check` match | returns 0 | Automated-test verified |
| C5 | `srom_upgrade_platform_check` mismatch | returns non-zero | Automated-test verified |
| C6 | Atomic snapshot creation | snapshot dir contains overlays + settings | Automated-test verified |
| C7 | Recovery from snapshot | restores overlays/settings, removes snapshot | Automated-test verified |

## D. Device lifecycle (fixture-level; existing suites)

| # | Test | Expected result | Classification |
|---|---|---|---|
| D1 | Install (fresh) | module dir created, overlays 96 | Simulated-lifecycle verified |
| D2 | Upgrade v3.0.0 → v3.1.0 | settings preserved (`navigation_mode=2`) | Physically verified (KSNext only) |
| D3 | Rollback v3.1.0 → v3.0.1 | v3.0.1 active, settings preserved | Physically verified (KSNext only) |
| D4 | Uninstall | module dir removed, 0 srom300 overlays | Physically verified (KSNext only) |
| D5 | Reinstall after uninstall | fresh v3.1.0 active, 96 overlays | Physically verified (KSNext only) |
| D6 | Reboot | service.sh execs, overlays persist | Physically verified (KSNext only) |
| D7 | Unrelated modules untouched | ReZygisk/TrickyStore/LSPosed intact | Physically verified (KSNext only) |

## E. Regression gate (run on every change)

| Suite | Expectation | Status |
|---|---|---|
| `make lint` | shellcheck passes | Passed |
| `make build` | deterministic 35-entry ZIP | Passed |
| `make sums` | SHA256SUMS.txt written | Passed |
| `make check` | 35 ok / 0 fail | Passed |
| `make verify-release` | ZIP matches EXPECTED_SHA256 | Passed |
| `tests/run.sh` | "All checks passed" | Passed (328 ok) |
| `tests/simulate.sh` | 44 ok / 0 fail | Passed |
| `tests/lifecycle.sh` | passed | Passed |
| `tests/check_zips.sh` | 35 ok / 0 fail | Passed |
| `tests/ksu_adapter.sh` | 19 ok / 0 fail | Passed |
| `tests/magisk_adapter.sh` | 6 ok / 0 fail | Passed |
| `tests/cross_manager.sh` | 23 ok / 0 fail | Passed |
| `git diff --check` | clean | Passed |

**Legend:** ✓ sim = exercised in fixture simulation; ✓ device = physically verified on LXX521 (KernelSU Next, Phase 8); ✗ N/A = not applicable to that platform.

## F. Gating for stable release

SmoothROM v3.1.0 may only be recommended for stable release when:
1. Standard KernelSU row B1–B6 + D1–D7 physically verified on LXX521 SW_V13 SDK 35
2. Magisk row B1–B6 + D1–D7 physically verified on LXX521 SW_V13 SDK 35
3. KernelSU Next regression remains physically verified (Phase 8 evidence retained)
4. Full regression suite (Section E) passes with exit 0
5. No v3.1.0 tag or GitHub release created until all above complete
