# SmoothROM v3.0.0 — Lava Play Ultra 5G (LXX521)

Premium iOS-inspired Liquid Glass customization for MT6878 / Dimensity 7300.

## What's New in v3.0.0

- **8 palette styles**: ios, crystal, frosted, neon, aqua, minimal, aurora, sunrise
- **108 runtime resource overlays** — colors only, no smali, no APK edits
- **Systemless**: KernelSU module, EROFS safe, survives OTAs
- **Full reversibility**: Uninstall restores all original settings
- **Dynamic palette neutralization**: Wallpaper-derived colours won't override our palette

## What's Included

| Component | What It Does |
|-----------|--------------|
| Framework palette | 50 Material 3 colour resources (light + dark) |
| SystemUI surfaces | Shade scrim, glass surfaces, island background |
| Notifications | Ripple, focus, backgrounds, accents |
| Lock screen | Shadow, user switcher, bouncer, avatar, clock, date, media |
| Status bar | Network speed, glass surfaces, clock |
| Control Center | Ripple, backgrounds, buttons, header, footer |
| Battery | Saver, charging, critical indicators |
| Volume panel | Background, blur, slider |
| Power menu | Grid, lite, text, item |
| Brightness | Slider overlay, track |
| Navigation bar | Handles, background, gestures |
| System dialogs | Accents, backgrounds, windows (light + dark) |
| Dimensions | Corner radius overrides (5 dimensions) |
| Assets | 6 wallpapers, 5 tones, boot animation |

## Installation

1. Install **KernelSU Next** from https://github.com/kernel-su/ksu-next
2. Open KernelSU Manager → **Modules**
3. Tap **Install from storage** → select `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip`
4. **Reboot**

## Palette Selection

Edit `/data/adb/smoothrom/style.conf`:

```
STYLE=ios
```

Available: `ios`, `crystal`, `frosted`, `neon`, `aqua`, `minimal`, `aurora`, `sunrise`

## Safety

- **No /system, /vendor, or /product writes** — EROFS safe
- **No APK modifications** — runtime overlays only
- **Fully reversible** — uninstall restores everything
- **No bootloop risk** — idempotent service, legacy overlay cleanup

## Uninstall

KernelSU Manager → Modules → SmoothROM → Uninstall

Or via ADB:
```bash
adb shell su -c "sh /data/adb/modules/smoothrom250-allinone/uninstall.sh recover"
adb reboot
```

## Device Compatibility

- **Lava Play Ultra 5G (LXX521)** — MT6878, Android 15
- **Other MT6878 devices** — likely compatible, untested

## Repository Structure

```
modules/all-in-one-v300/    # v3.0.0 ALL-IN-ONE KernelSU module
lib/srom_lib.sh             # Shared runtime library (60+ functions)
tests/                    # Static validation, simulation, lifecycle tests
Makefile                  # Build system
```

## License

Unofficial. Use at your own risk. Not affiliated with Lava or MediaTek.
