# SmoothROM v3.1.1 — LAVA LXX521

Systemless colour-tint customization for the **LAVA LXX521 on stock `SW_V13`**
(Android 15 / SDK 35). No firmware partition writes or remounts.

## Highlights

- **Systemless colour-tint overlays (`srom300_*`):** 103 runtime overlay
  definitions recolour existing framework and SystemUI elements; 96 resolve
  on LXX521 `SW_V13`. Includes eight selectable styles and opt-in gestures.
- **Wallpapers, tones, and boot animation:** 6 wallpapers (1080×2400),
  5 tones (Ogg Vorbis), and a 3-second boot animation (720×1600, 36 frames,
  12 fps).
- **Magisk / KernelSU / APatch compatibility fixes:** improved root-manager
  detection (including `/sbin/.magisk` as a directory or legacy file),
  adapters no longer report verification complete when falling back, and
  APatch uses the shared KernelSU-compatible systemless fallback.
- **Repaired `srom_upgrade.sh` persistence:** preserves `=` in theme values,
  falls back to Android `settings`, snapshots/restores overlays, settings,
  backups and wallpapers, verifies upgrades, and preserves new media
  additively on every boot.
- **`SROM_SYSUI_*` crash-loop protection:** SystemUI restarts are tracked in
  `/data/adb/smoothrom/sysui-restarts`; after **3 restarts within 10 minutes**
  the module is automatically disabled via
  `/data/adb/modules/smoothrom300-allinone/disable` to stop the loop. The
  older `SROM_SYSIUI_*` names remain accepted.

## Release Assets & Checksum

| File | Description |
|---|---|
| `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip` | Flashable module ZIP — **2,046,822 bytes** |
| `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip.sha256` | SHA-256 sidecar |
| `SHA256SUMS.txt` | Release checksums |

**SHA-256:**
`efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612`

Verify from the folder containing the downloaded files:

```sh
sha256sum -c LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip.sha256
sha256sum -c SHA256SUMS.txt
```

Or compare directly:

```sh
sha256sum LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip
```

The output must be:

```text
efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612  LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip
```

Do not install if the checksum does not match.

## Quick Install

Requires a **LAVA LXX521 on stock `SW_V13`**, Android 15 (SDK 35), and
KernelSU Next, KernelSU, APatch, or Magisk already installed. KernelSU Next,
KernelSU, and Magisk handling is code-verified/simulated only; APatch uses
the shared fallback and is untested on hardware.

1. Verify the ZIP with the checksum command above, then open your root manager
   and install `LXX521_SmoothROM_v3.1.1_ALL_IN_ONE_KSU.zip`:
   - **KernelSU / KernelSU Next / APatch:** Modules → Install (or Install from
     storage).
   - **Magisk:** Modules → Install from storage.
2. Confirm the install and **reboot once**.
3. Verify active `srom300_*` overlays from a repository checkout:
   - On the phone (Termux): `sh tools/check_smoothrom.sh`
   - From a computer with `adb`: `sh tools/test_after_reboot.sh` (this script
     runs `adb reboot` itself and then compares before/after state).

## Safe Rollback

- **Disable quickly (keeps files):** disable SmoothROM in your root manager,
  or create the marker, then reboot:

  ```sh
  adb shell su -c "touch /data/adb/modules/smoothrom300-allinone/disable"
  ```

- **Clean uninstall / rollback:** root manager → Modules → SmoothROM v3.1.1 →
  Uninstall, then reboot. Saved settings are restored, `srom300_*` overlays
  are disabled, and shared-storage wallpapers/tones are kept.
- **Full recovery guide:** see
  [docs/BOOTLOOP_RECOVERY.md](https://github.com/bigfguy8/LXX521-SmoothROM/blob/main/docs/BOOTLOOP_RECOVERY.md).
