# Archived legacy SmoothROM components

This directory holds superseded module trees and build scripts kept only for
historical reference. They are **not** built, packaged, linted, or installed by
the active build.

The canonical module is:

- `modules/all-in-one-v300/` — `id=smoothrom300-allinone` (current release)
- `lib/srom_lib.sh` — shared runtime library
- `Makefile` — the only supported build entry point

## Contents

| Archived path | Last version / note | Superseded by |
|---|---|---|
| `archive/glass-bundle/` | v2.2.3 glass bundle tree | `modules/all-in-one-v300` (colour packs) |
| `archive/ios-glass-overlay/` | v2.2.3 iOS-glass tree | `modules/all-in-one-v300` (colour packs) |
| `archive/systemui-liquid-glass/` | v2.2.3 Liquid Glass tree | `modules/all-in-one-v300` (colour packs) |
| `archive/modules/liquid-glass/` | v2.2.4 Liquid Glass tree | `modules/all-in-one-v300` (colour packs) |
| `archive/modules/all-in-one/` | v2.2.4 merged tree, `id=smoothrom-lxx521` | `modules/all-in-one-v300` |
| `archive/modules/all-in-one-v240/` | v2.7.0 tree, `id=smoothrom250-allinone` | `modules/all-in-one-v300` |
| `archive/modules/ios-glass/` | v2.2.4 iOS-glass tree | `modules/all-in-one-v300` (colour packs) |
| `archive/modules/smoothrom/` | v2.2.4 tuning/debloat tree | `modules/all-in-one-v300` (colour-only scope) |
| `archive/modules/recovery-patches/` | duplicate of `recovery-patches/` | `recovery-patches/` |
| `archive/scripts/` | v2.2.3 full-tuning module tree plus `sync_about.sh` / `verify_on_device.sh` | `modules/all-in-one-v300` |
| `archive/build_glass_bundle.sh` | built `archive/glass-bundle/` | `make build` |
| `archive/build_liquid_glass.sh` | built `archive/systemui-liquid-glass/` | `make build` |
| `archive/modules/glass-bundle-v224/` | v2.2.4 glass bundle tree (`archive/glass-bundle/` is v2.2.3) | `modules/all-in-one-v300` (colour packs) |
| `archive/phase2/` | Phase 2 RRO build/signing tree (`phase2_module/`, `phase2_rro/`, `sign_phase2_rro.sh`) | `modules/all-in-one-v300` (runtime fabricate overlays) |
| `archive/termux/termux/` | Termux read-only inspection scripts and v3.0.0 device evidence | `tools/check_smoothrom.sh` |

## Rules

- Do **not** source, copy, or package files from this directory in the active
  module.
- Do **not** add a build target that reads from `archive/`.
- If an old path is still referenced by a historical report, treat the report
  as archival documentation rather than an active build instruction.
- The canonical recovery patches live in `recovery-patches/`. The duplicate
  tree under `archive/modules/recovery-patches/` is historical only.
