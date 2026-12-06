# Resource Mapping Report — SmoothROM v2.5.0 "Liquid Glass"

**Generated:** 2026-12-06  **Branch:** `ios-ultimate-systemui-v250`  **Target:** LAVA LXX521 (MT6878), Android 15 / SDK 35, build `LAVA_LXX521_SW_V13_HW_V1.0_20260811`

---

## 1. Methodology

- All resources were enumerated from the **physical device** via:
  - `aapt2 dump resources /system_ext/priv-app/MtkSystemUI/MtkSystemUI.apk` → `resources_dump.txt` (129,775 lines)
  - `aapt2 dump resources /system/framework/framework-res.apk` → `fw_dump.txt` (187,256 lines)
- Parsed to `/tmp/srom-device/res_parsed.tsv`: 11,363 entries (444 colours, 1,510 dimens, 106 integers, 107 bools, 2,643 drawables).
- **Every resource name below was verified on-device** with `cmd overlay lookup` before being included. No invented names.

---

## 2. Framework palette (android) — 44 resources (light + dark pairs)

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_fw_primary_l | color/system_primary_light | colour | iOS blue / style primary |
| srom250_fw_on_primary_l | color/system_on_primary_light | colour | Fixed 0xFFFFFFFF |
| srom250_fw_pcont_l | color/system_primary_container_light | colour | Light container tint |
| srom250_fw_on_pcont_l | color/system_on_primary_container_light | colour | On-container text |
| srom250_fw_secondary_l | color/system_secondary_light | colour | Style secondary |
| srom250_fw_scont_l | color/system_secondary_container_light | colour | Secondary container |
| srom250_fw_on_scont_l | color/system_on_secondary_container_light | colour | On-secondary text |
| srom250_fw_tertiary_l | color/system_tertiary_light | colour | Style tertiary |
| srom250_fw_tcont_l | color/system_tertiary_container_light | colour | Tertiary container |
| srom250_fw_on_tcont_l | color/system_on_tertiary_container_light | colour | On-tertiary text |
| srom250_fw_bg_l | color/system_background_light | colour | Window background |
| srom250_fw_surface_l | color/system_surface_light | colour | Card / sheet surface |
| srom250_fw_sbright_l | color/system_surface_bright_light | colour | Fixed white |
| srom250_fw_sdim_l | color/system_surface_dim_light | colour | Dim scrim base |
| srom250_fw_sclowest_l | color/system_surface_container_lowest_light | colour | Fixed white |
| srom250_fw_sclow_l | color/system_surface_container_low_light | colour | Low container |
| srom250_fw_sc_l | color/system_surface_container_light | colour | QS tile / card base |
| srom250_fw_schigh_l | color/system_surface_container_high_light | colour | High container |
| srom250_fw_schighest_l | color/system_surface_container_highest_light | colour | Highest container |
| srom250_fw_svariant_l | color/system_surface_variant_light | colour | Variant surface |
| srom250_fw_on_surface_l | color/system_on_surface_light | colour | Primary text on surface |
| srom250_fw_on_bg_l | color/system_on_background_light | colour | Primary text on background |
| srom250_fw_on_svar_l | color/system_on_surface_variant_light | colour | Secondary text |
| srom250_fw_outline_l | color/system_outline_light | colour | Dividers / outlines |
| srom250_fw_outline_var_l | color/system_outline_variant_light | colour | Variant outline |
| srom250_fw_primary_d | color/system_primary_dark | colour | iOS light-blue / style primary |
| srom250_fw_on_primary_d | color/system_on_primary_dark | colour | On-primary (dark navy) |
| srom250_fw_pcont_d | color/system_primary_container_dark | colour | Dark container tint |
| srom250_fw_on_pcont_d | color/system_on_primary_container_dark | colour | On-container text (dark) |
| srom250_fw_secondary_d | color/system_secondary_dark | colour | Style secondary (dark) |
| srom250_fw_scont_d | color/system_secondary_container_dark | colour | Secondary container (dark) |
| srom250_fw_on_scont_d | color/system_on_secondary_container_dark | colour | On-secondary text (dark) |
| srom250_fw_tertiary_d | color/system_tertiary_dark | colour | Style tertiary (dark) |
| srom250_fw_tcont_d | color/system_tertiary_container_dark | colour | Tertiary container (dark) |
| srom250_fw_on_tcont_d | color/system_on_tertiary_container_dark | colour | On-tertiary text (dark) |
| srom250_fw_bg_d | color/system_background_dark | colour | Window background (dark) |
| srom250_fw_surface_d | color/system_surface_dark | colour | Card / sheet surface (dark) |
| srom250_fw_sbright_d | color/system_surface_bright_dark | colour | Bright surface (dark) |
| srom250_fw_sdim_d | color/system_surface_dim_dark | colour | Dim scrim base (dark) |
| srom250_fw_sclowest_d | color/system_surface_container_lowest_dark | colour | Lowest container (dark) |
| srom250_fw_sclow_d | color/system_surface_container_low_dark | colour | Low container (dark) |
| srom250_fw_sc_d | color/system_surface_container_dark | colour | QS tile / card base (dark) |
| srom250_fw_schigh_d | color/system_surface_container_high_dark | colour | High container (dark) |
| srom250_fw_schighest_d | color/system_surface_container_highest_dark | colour | Highest container (dark) |
| srom250_fw_svariant_d | color/system_surface_variant_dark | colour | Variant surface (dark) |
| srom250_fw_on_surface_d | color/system_on_surface_dark | colour | Primary text on surface (dark) |
| srom250_fw_on_bg_d | color/system_on_background_dark | colour | Primary text on background (dark) |
| srom250_fw_on_svar_d | color/system_on_surface_variant_dark | colour | Secondary text (dark) |
| srom250_fw_outline_d | color/system_outline_dark | colour | Dividers / outlines (dark) |
| srom250_fw_outline_var_d | color/system_outline_variant_dark | colour | Variant outline (dark) |

**Verification:** `cmd overlay lookup android android:color/system_surface_container_high_light` returns overridden value after install; Settings and SystemUI both consume these semantic colours.

---

## 3. SystemUI surfaces — 1 resource

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_sysui_shade | color/shade_scrim_background_dark | colour | Dark notification shade scrim |

---

## 4. Notifications — 2 resources

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_notif_ripple | color/notification_ripple_tinted_color | colour | Ripple on cards (alpha blue) |
| srom250_notif_focus | color/notification_focus_overlay_color | colour | Focus ring (alpha blue) |

**Not overlaid (absent or risky):**
- `notification_primary_text_color` — state-list (XML) with night variant; overriding it broke light-mode readability.
- `notification_state_color_dark/light` — XML state lists; not fabricate-able.

---

## 5. Control Center — 1 resource

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_cc_ripple | color/qs_tile_ripple_color | colour | Tile ripple (alpha blue) |

**Not overlaid:**
- `qs_tile_background` — **drawable**, not a colour (hardcoded white, tinted at runtime via `colorSurfaceContainer`).
- `qs_dialog_btn_filled_background/text` — XML state lists.
- `qs_header_clock_color` — **absent** on this firmware.

---

## 6. Status bar — 1 resource

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_sb_speed | color/status_bar_network_speed_color | colour | Network speed label |

**Not overlaid (critical):**
- `status_bar_clock_color` — **literal 0xFFFFFFFF**; the firmware's light-bar controller already adapts it. Forcing a colour breaks contrast.
- `status_bar_icon_color`, `qs_header_clock_color`, `connected_network_primary_color` — **absent**.
- `status_bar_background` — drawable.

---

## 7. Lock screen — 4 resources

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_lock_shadow | color/keyguard_shadow_color | colour | Clock shadow |
| srom250_lock_uswitch | color/keyguard_user_switcher_background_gradient_color | colour | User switcher glass |
| srom250_lock_bouncer | color/bouncer_password_focus_color | colour | PIN/password focus ring |
| srom250_lock_avatar | color/kg_user_switcher_avatar_icon_color | colour | Avatar icon |

**Not overlaid (absent):**
- `keyguard_clock_color`, `keyguard_clock_digital_color`, `keyguard_clock_analog_color` — **absent**; clock typography/layout cannot be themed via RRO.

---

## 8. Volume panel — 2 resources

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_vol_bg | color/volume_dialog_background_color | colour | Panel background (dark glass both modes) |
| srom250_vol_bgblur | color/volume_dialog_background_color_above_blur | colour | Panel background when blur would apply |

---

## 9. Power menu — 3 resources

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_pwr_grid | color/global_actions_grid_background | colour | Grid background |
| srom250_pwr_lite | color/global_actions_lite_background | colour | Lite/dialog background |
| srom250_pwr_text | color/global_actions_shutdown_ui_text | colour | Text colour (white) |

---

## 10. Battery — 1 resource

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_bat_saver | color/batterymeter_saver_color | colour | Battery saver tint (green) |

**Not overlaid:**
- `battery_icon_color`, `battery_text_color`, `battery_charging_color`, `charging_animation_color` — **absent**.
- MTK-specific `bv_battery_*` — colours verified but left stock to preserve adaptive icon.

---

## 11. Brightness — 1 resource

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_bri_overlay | color/brightness_slider_overlay_color | colour | Slider accent overlay |

---

## 12. Navigation bar — 2 resources (corrected from v2.4.1)

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_nav_handle_dark | color/navigation_bar_home_handle_dark_color | colour | Handle on light surfaces → **dark** (0x990E1520) |
| srom250_nav_handle_light | color/navigation_bar_home_handle_light_color | colour | Handle on dark surfaces → **light** (0xE6F2F7FF) |

**v2.4.1 bug fixed:** v2.4.1 set `_dark_color` to `#F2F7FF` (light) which made the handle vanish on light backgrounds. Names describe the **handle colour**, not the theme it appears in.

---

## 13. System dialogs / credential UI — 8 resources

| Overlay name | Resource | Type | Notes |
|---|---|---|---|
| srom250_dlg_accent_l | color/sud_color_accent_light | colour | Dialog accent (light) |
| srom250_dlg_accent_d | color/sud_color_accent_dark | colour | Dialog accent (dark) |
| srom250_dlg_bg_l | color/sud_glif_background_color_light | colour | Dialog background (light) |
| srom250_dlg_bg_d | color/sud_glif_background_color_dark | colour | Dialog background (dark) |
| srom250_dlg_v3bg_l | color/sud_glif_v3_dialog_background_color_light | colour | v3 dialog background (light) |
| srom250_dlg_v3bg_d | color/sud_glif_v3_dialog_background_color_dark | colour | v3 dialog background (dark) |
| srom250_dlg_win_l | color/sud_glif_window_bg_light_color | colour | Window background (light) |
| srom250_dlg_win_d | color/sud_glif_window_bg_dark_color | colour | Window background (dark) |

---

## 14. Resources explicitly **not** fabricated (verified absent or incompatible)

| Resource | Reason |
|---|---|
| status_bar_clock_color | Forced colour breaks firmware light-bar adaptivity |
| qs_tile_background | Drawable, not colour; tinted via framework `colorSurfaceContainer` |
| qs_header_clock_color | Absent |
| battery_icon_color | Absent |
| charging_animation_color | Absent |
| notification_primary_text_color | State-list XML; overriding breaks light mode |
| keyguard_clock_*_color | Absent (MTK uses different resources) |
| qs_corner_radius, qs_tile_background_shape | Dimensions/drawables — **cannot** be fabricated (types 16–31 only) |
| notification card radius, padding, margins | Dimensions — require real RRO APK + reboot |

---

## 15. Verification commands (run on device)

```sh
# Framework palette
cmd overlay lookup android android:color/system_primary_light
cmd overlay lookup android android:color/system_primary_dark
cmd overlay lookup android android:color/system_surface_container_high_light

# SystemUI
cmd overlay lookup com.android.systemui com.android.systemui:color/qs_tile_ripple_color
cmd overlay lookup com.android.systemui com.android.systemui:color/status_bar_network_speed_color
cmd overlay lookup com.android.systemui com.android.systemui:color/navigation_bar_home_handle_dark_color

# List all srom250 overlays
cmd overlay list | grep srom250
```

---

## 16. Summary

| Pack | Overlays | Verified on device |
|---|---|---|
| palette (framework) | 44 | ✅ |
| systemui | 1 | ✅ |
| notifications | 2 | ✅ |
| controlcenter | 1 | ✅ |
| statusbar | 1 | ✅ |
| lockscreen | 4 | ✅ |
| volume | 2 | ✅ |
| power | 3 | ✅ |
| battery | 1 | ✅ |
| brightness | 1 | ✅ |
| navbar | 2 | ✅ |
| dialogs | 8 | ✅ |
| **Total** | **76** | **76/76** |

All 76 overlays use **only resources confirmed present** on this firmware. Zero invented names.