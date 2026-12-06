#!/usr/bin/env python3
"""Render SmoothROM palette comparison and simulated UI previews.

These images are generated from the overlay colour definitions only. They are
NOT device screenshots and do not claim to reproduce Android's real rendering.
They are intended for review of palette consistency and alpha hierarchy.

Output: docs/v2.4.1/*.png
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "v2.4.1")
os.makedirs(OUT, exist_ok=True)

FONT = "/usr/share/fonts/noto/NotoSans-Regular.ttf"
if not os.path.exists(FONT):
    FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

# v2.4.0 palette (commit c0e21d6), kept for an honest before/after.
BEFORE = {
    "sysui_clock": "FFE8F4FF",
    "sysui_shade": "EB1A2433",
    "sysui_surface": "F52A3B52",
    "sysui_navbar": "FFEAF6FF",
    "sysui_notif": "F51A2433",
    "sb_bg": "E61A2433",
    "cc_tile": "E0A6D5FF",
    "cc_tileon": "E60A84FF",
    "cc_qsbtn": "E60A84FF",
    "cc_shade": "EB1A2433",
    "cc_header": "FFE8F4FF",
    "bat_charge": "FF34C759",
}

# v2.4.1 refined palette.
AFTER = {
    "sysui_clock": "FFF2F7FF",
    "sysui_shade": "E61A2433",
    "sysui_surface": "F02A3B52",
    "sysui_navbar": "FFF2F7FF",
    "sysui_notif": "F01A2433",
    "sb_bg": "E01A2433",
    "cc_tile": "DCA6D5FF",
    "cc_tileon": "FF0A84FF",
    "cc_qsbtn": "FF0A84FF",
    "cc_shade": "E61A2433",
    "cc_header": "FFF2F7FF",
    "bat_charge": "FF30D158",
}

LABELS = {
    "sysui_clock": "Status bar clock",
    "sysui_shade": "Shade scrim",
    "sysui_surface": "Surface container",
    "sysui_navbar": "Nav handle",
    "sysui_notif": "Notification background",
    "sb_bg": "Status bar background",
    "cc_tile": "QS tile off",
    "cc_tileon": "QS tile on (icon)",
    "cc_qsbtn": "QS dialog button",
    "cc_shade": "QS shade",
    "cc_header": "QS header clock",
    "bat_charge": "Charging accent",
}


def rgba(hex8):
    a = int(hex8[0:2], 16)
    r = int(hex8[2:4], 16)
    g = int(hex8[4:6], 16)
    b = int(hex8[6:8], 16)
    return (r, g, b, a)


def flat(hex8, bg=(14, 21, 32)):
    r, g, b, a = rgba(hex8)
    return tuple(round(c * a / 255 + d * (1 - a / 255)) for c, d in zip((r, g, b), bg))


def font(size, bold=False):
    try:
        return ImageFont.truetype(FONT, size)
    except OSError:
        return ImageFont.load_default()


def palette_sheet():
    W, H = 1280, 760
    img = Image.new("RGB", (W, H), (12, 18, 28))
    d = ImageDraw.Draw(img)
    d.text((40, 30), "SmoothROM v2.4.1 — palette refinement", font=font(30), fill=(242, 247, 255))
    d.text((40, 72), "Generated from overlay colour values — not a device screenshot",
           font=font(16), fill=(150, 170, 195))
    d.text((40, 108), "v2.4.0 (before)", font=font(20), fill=(166, 213, 255))
    d.text((680, 108), "v2.4.1 (after)", font=font(20), fill=(166, 213, 255))

    y = 150
    keys = list(BEFORE)
    for k in keys:
        if y > H - 40:
            break
        d.text((40, y + 4), LABELS[k], font=font(15), fill=(210, 226, 242))
        # before
        d.rounded_rectangle((330, y, 630, y + 34), radius=8, fill=flat(BEFORE[k]))
        d.text((338, y + 8), "#" + BEFORE[k], font=font(13), fill=(10, 16, 24))
        # after
        d.rounded_rectangle((680, y, 980, y + 34), radius=8, fill=flat(AFTER[k]))
        d.text((688, y + 8), "#" + AFTER[k], font=font(13), fill=(10, 16, 24))
        y += 48

    img.save(os.path.join(OUT, "palette_before_after.png"))
    return img


def phone_panel(which):
    """Draw a 720x1280 approximation of the SystemUI surfaces."""
    src = BEFORE if which == "before" else AFTER
    W, H = 720, 1280
    img = Image.new("RGB", (W, H), (14, 21, 32))
    d = ImageDraw.Draw(img)

    # Wallpaper-ish gradient backdrop
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=(int(10 + 24 * t), int(28 + 40 * t), int(48 + 54 * t)))

    # Status bar
    d.rectangle((0, 0, W, 64), fill=flat(src["sb_bg"]))
    d.text((24, 20), "9:41", font=font(24, True), fill=flat(src["sysui_clock"]))
    d.text((W - 130, 20), "5G  82%", font=font(20), fill=flat(src["sysui_clock"]))

    # Lock clock
    d.text((48, 150), "9:41", font=font(96, True), fill=flat(src["sysui_clock"]))
    d.text((54, 262), "Sunday, December 6", font=font(24), fill=flat(src["sysui_clock"]))
    d.text((54, 300), "12 notifications", font=font(18), fill=(210, 226, 242))

    # Notification card
    d.rounded_rectangle((40, 380, W - 40, 500), radius=28, fill=flat(src["sysui_notif"]))
    d.text((72, 404), "Messages", font=font(20, True), fill=(242, 247, 255))
    d.text((72, 438), "iOS Experience Edition", font=font(18), fill=(210, 226, 242))

    # QS panel
    d.rounded_rectangle((30, 560, W - 30, 1080), radius=36, fill=flat(src["sysui_shade"]))
    d.text((62, 592), "Control Center", font=font(24, True), fill=flat(src["cc_header"]))
    tile_w, tile_h = 190, 130
    xs = [62, 62 + tile_w + 18, 62 + 2 * (tile_w + 18)]
    ys = [660, 660 + tile_h + 18]
    states = [True, False, False, True, False, True]
    idx = 0
    for yy in ys:
        for xx in xs:
            on = states[idx]
            idx += 1
            bg = flat(src["cc_tileon"]) if on else flat(src["cc_tile"])
            d.rounded_rectangle((xx, yy, xx + tile_w, yy + tile_h), radius=26, fill=bg)
            d.text((xx + 18, yy + 20), ("On" if on else "Tile"), font=font(20, True), fill=(242, 247, 255))

    # Battery / charging row
    d.rounded_rectangle((62, 1000, W - 62, 1110), radius=24, fill=flat(src["cc_shade"]))
    d.ellipse((84, 1022, 138, 1076), outline=flat(src["bat_charge"]), width=8)
    d.text((156, 1032), "Charging · 82%", font=font(24, True), fill=flat(src["bat_charge"]))

    # Nav handle
    d.rounded_rectangle((W // 2 - 70, H - 22, W // 2 + 70, H - 14), radius=4, fill=flat(src["sysui_navbar"]))

    # Watermark
    d.text((30, H - 52), f"Simulated layout · {'v2.4.0' if which == 'before' else 'v2.4.1'} · not a device screenshot",
           font=font(13), fill=(200, 214, 230))
    return img


def main():
    palette_sheet()
    before = phone_panel("before")
    after = phone_panel("after")
    before.save(os.path.join(OUT, "simulated_ui_before.png"))
    after.save(os.path.join(OUT, "simulated_ui_after.png"))

    # Side-by-side comparison
    gap = 24
    combo = Image.new("RGB", (before.width * 2 + gap, before.height), (12, 18, 28))
    combo.paste(before, (0, 0))
    combo.paste(after, (before.width + gap, 0))
    combo.save(os.path.join(OUT, "simulated_ui_side_by_side.png"))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
