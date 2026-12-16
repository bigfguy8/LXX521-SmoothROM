# Phase 9 — Offline Cross-Root-Manager Compatibility

Scope: Standard KernelSU and Magisk compatibility, investigated and
tested **offline only** — repository inspection, static analysis,
mocks, fixtures, and local simulations. No phone was connected or
interacted with during this phase: no ADB, no root shell, no module
install/uninstall, no reboot, no flashing, no root-manager switching.

Classification legend used below: **source-inspection verified** /
**automated-test verified** / **simulated-lifecycle verified** /
**physical-device verified: NOT PERFORMED** (for both standard
KernelSU and Magisk, without exception).

## 1. Standard KernelSU findings (source inspection)

- Manager/daemon: standard KernelSU also runs a `ksud` daemon
  installed at `/data/adb/ksud`, with modules under
  `/data/adb/modules/<id>` and install staging under
  `/data/adb/modules_update/<id>` — the same layout Phase 8 confirmed
  for KernelSU Next on hardware. Service execution (`service.sh` at
  late-start), `MODPATH` during install, `ui_print`, and uninstall via
  a marked module directory follow the same conventions, so
  `service.sh`, `uninstall.sh`, and `srom_lib.sh` need no
  manager-specific branches.
- Previous detection probed `$MODPATH/../../ksu/ksu`, a file that does
  not exist in the observed `/data/adb/ksu/` layout (bin/cache/lib/log
  only). The reliable offline discriminator available is: **ksud
  present + `ksu/log/logcat.log` marker = KernelSU Next** (Phase 8,
  hardware-verified); **ksud present without that marker = standard
  KernelSU**. The legacy `ksu/ksu` probe is retained as an additional
  fallback signal.
- Uncertainty: if a given standard-KernelSU build also writes
  `ksu/log/logcat.log`, it will classify as `kernelsu_next`. The
  consequence is benign — the Next adapter only verifies the module
  interface and falls back gracefully — but the distinction is an
  inference from shared `ksud` layout, not a physical proof.

## 2. Magisk findings (source inspection)

- Detection: legacy markers `/magisk` (mount dir) and `/sbin/.magisk`
  are retained, plus two modern/installer signals: the manager binary
  at `<adb>/magisk/magisk` (layout evidenced in the Phase 8 record)
  and the installer-provided `$MAGISKTMP` environment variable.
- Paths: modern Magisk also uses `/data/adb/modules/<id>`, but its
  install-time `MODPATH` depth differs by version, so detection now
  probes an absolute adb directory (`${SROM_ADB_DIR:-/data/adb}`) in
  addition to `$MODPATH`-relative locations. The env override exists
  so offline tests can use fixtures instead of real system paths.
- Lifecycle compatibility (source inspection): Magisk provides
  `ui_print` to `customize.sh`, sets `MODPATH`, executes
  `service.sh` from the module directory at late-start, and runs
  `uninstall.sh` on removal — all conventions SmoothROM already
  follows. `service.sh`/`uninstall.sh` source
  `$MODDIR/system/bin/srom_lib.sh` by `$0`-relative path and use only
  manager-agnostic framework APIs (`cmd overlay`, `settings`), so no
  Magisk-specific service/uninstall branches are required.
- Cleanup: SmoothROM uninstall only disables its own `srom300_*`
  overlay prefixes and restores its own backed-up settings keys; it
  never enumerates or removes other modules. The Magisk adapter no
  longer creates `/magisk` (removed in Phase 8 fix, kept here).

## 3. Implementation changes

- `customize.sh` — `srom_detect_root_platform()` rewritten around an
  `adb_dir` probe set: KernelSU family via `ksud` → Next iff the
  `logcat.log` marker exists, else standard KernelSU → legacy
  `ksu/ksu` fallback → Magisk (`/magisk`, `/sbin/.magisk`, `$MAGISKTMP`,
  `<adb>/magisk/magisk`) → `none`. Priority Next > KernelSU > Magisk >
  none preserved; Phase 8 log strings unchanged.
- `ksu_adapter.sh` — ksud probe also accepts `${SROM_ADB_DIR:-/data/adb}/ksud`.
- `magisk_adapter.sh` — fallback condition extended with `$MAGISKTMP`
  and `<adb>/magisk/magisk` probes.
- `tests/ksu_adapter.sh` — detection mirror updated to the new logic;
  removed a pre-existing `rm -rf /magisk` cleanup line.
- `tests/cross_manager.sh` — **new** offline suite (below).
- `EXPECTED_SHA256` / `docs/release-notes/release_notes_v3.1.0.md` — updated for the
  rebuilt deterministic ZIP
  (`70d79998733b894b0cf399e250b94fc5eb9896f568a47f8a6ea596fa44431131`).

## 4. Automated test coverage (all offline, mktemp fixtures)

`tests/cross_manager.sh` extracts the **real** detection function
from `customize.sh` and runs it against fixture trees, then sources
both adapters and the shared upgrade logic in fixture environments:

- Detection matrix (9 cases): Next, Next+stale-Magisk (priority),
  standard via ksud, standard via ksud+stale-Magisk, standard via
  legacy `ksu/ksu`, Magisk via binary, Magisk via `$MAGISKTMP`,
  none, relative-path-only ksud.
- Adapters: present/missing executable handling (graceful exit 0),
  empty-`MODPATH` handling, sentinel-file isolation (nothing created
  outside fixture state dirs on fallback), static assertions that no
  script creates `/magisk` and adapters contain no `rm` commands.
- Shared upgrade logic: save/restore round-trip preserves
  `navigation_mode` and theme settings and palette count under all
  four platform labels; `srom_upgrade_platform_check` match/mismatch.
- Simulated lifecycle (existing suites, manager-agnostic framework
  mocks): install/upgrade/rollback/uninstall/reinstall, settings and
  overlay preservation, cleanup isolation.

Full regression (exit 0 throughout): `make lint`, `make build`,
`make sums`, `make check`, `make verify-release`, `tests/run.sh`
(328 ok), `tests/simulate.sh` (44 ok), `tests/lifecycle.sh` (passed),
`tests/check_zips.sh` (35 ok), `tests/ksu_adapter.sh` (19 ok),
`tests/magisk_adapter.sh` (6 ok), `tests/cross_manager.sh` (23 ok),
`git diff --check` (clean).

## 5. KernelSU Next regression status

No Phase 8 behaviour was changed: the `ksud` + `logcat.log` →
`kernelsu_next` rule, the Phase 8 log strings, the `../../` relative
probes, adapter interfaces, and graceful fallbacks are all intact
and covered by the detection matrix plus the full suite above.
Phase 8 physical evidence remains recorded in
`docs/PHASE8_DEVICE_VALIDATION.md` and is untouched by this phase.

## 6. Remaining uncertainties

- Standard-KernelSU vs Next discrimination relies on the
  `logcat.log` marker inference (see §1); some standard builds may
  classify as Next (benign, documented).
- Magisk install-time `MODPATH` depth and `$MAGISKTMP` naming vary
  across Magisk versions; detection covers several signals but no
  single one is proven against every Magisk release.
- Magisk `service.sh` execution context (interpreter/cwd) is assumed
  equivalent to KernelSU's by convention, not by observation in this
  phase.
- All of the above can only be settled in each manager's real
  installation environment.

## 7. Physical-device testing status

**NOT PERFORMED in Phase 9** — by design. Standard KernelSU and
Magisk compatibility is **source-inspection verified,
automated-test verified, and simulated-lifecycle verified only**.
It must not be described as real-world or device-verified
compatibility on the basis of these mocks. Phase 8's KernelSU Next
hardware evidence stands separately and was not extended here.
No v3.1.0 tag or release was created.
