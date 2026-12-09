# Termux development files

Termux-specific scripts, configuration, documentation and supporting files used
during SmoothROM development and on-device validation on the LAVA LXX521.

These were consolidated from the Termux home directory into this repository so
all SmoothROM project files live in one place.

## Files

- `.srom_device_inspect.sh` — Read-only on-device inspection for SmoothROM.
  Run as root from Termux. Collects identity, modules, KernelSU tooling,
  smoothrom state, display, settings, overlay state and logs without modifying
  the device.
- `.srom_device_inspect2.sh` — Second read-only on-device inspection variant.
- `.srom_v300_evidence.txt` — Captured v3.0.0 device evidence (device identity,
  display, installed module, overlays, settings) from a physical LXX521.
- `.srom_v300_resources.txt` — Captured framework / SystemUI resource references
  used during v3.0.0 overlay targeting.

## Notes

- These files are **read-only inspection / evidence artifacts**. They do not
  modify the device and contain no SmoothROM build or release logic.
- Several files contain device-specific information (fingerprint, paths under
  `/data/adb`, `/cache`). Review before publishing the repository publicly.
- The release build (`make build`) and test suite (`tests/run.sh`) do not
  reference anything under `termux/`.
