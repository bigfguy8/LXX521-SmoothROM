# v2.4.1 Visual Previews

These PNGs are **generated from the overlay colour definitions** in
`lib/srom_lib.sh`. They are not screenshots and were not captured on a device.
Android's real rendering also depends on wallpaper, blur, elevation, theme
derivation and firmware-specific resources.

| File | Purpose |
|---|---|
| `palette_before_after.png` | Side-by-side swatches for the values changed between v2.4.0 and v2.4.1 |
| `simulated_ui_before.png` | Approximate layout using the v2.4.0 values |
| `simulated_ui_after.png` | Approximate layout using the v2.4.1 values |
| `simulated_ui_side_by_side.png` | Before/after comparison |

Regenerate:

```sh
python3 tools/generate_previews.py
```

The “before” values are the v2.4.0 definitions at commit `c0e21d6`. The “after”
values are read from the current library by the generator (hard-coded in the
generator for reproducibility, matching `lib/srom_lib.sh`).

For real before/after screenshots, follow
`../reports/DEVICE_VALIDATION_CHECKLIST_v2.4.1.md` §10 and attach your captures.
