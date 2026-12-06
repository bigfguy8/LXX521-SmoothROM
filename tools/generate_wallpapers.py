#!/usr/bin/env python3
"""Generate original SmoothROM v2.4.0 wallpaper assets (1080x2400 JPEG)."""
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter

W, H = 1080, 2400
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "modules/smoothrom240-visual/system/media/wallpapers")
os.makedirs(OUT, exist_ok=True)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(top, bottom):
    img = Image.new("RGB", (W, H))
    px = img.load()
    for y in range(H):
        c = lerp(top, bottom, y / (H - 1))
        for x in range(W):
            px[x, y] = c
    return img


def glow(img, cx, cy, radius, color, strength=1.0):
    layer = Image.new("RGB", (W, H), (0, 0, 0))
    ImageDraw.Draw(layer).ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius], fill=color)
    layer = layer.filter(ImageFilter.GaussianBlur(radius * 0.55))
    if strength != 1.0:
        layer = layer.point(lambda v: int(v * strength))
    return ImageChops.add(img, layer)


def vignette(img, amount=0.35):
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).ellipse(
        [-W * 0.35, -H * 0.25, W * 1.35, H * 1.25], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(220))
    dark = Image.new("RGB", (W, H), (0, 0, 0))
    return Image.composite(img, Image.blend(img, dark, amount), mask)


def rings(img, cx, cy, n, base_r, color, alpha=40):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for i in range(n):
        r = base_r + i * 86
        d.ellipse([cx - r, cy - r, cx + r, cy + r],
                  outline=color + (alpha,), width=2)
    return Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")


def save(img, name):
    vignette(img).save(os.path.join(OUT, name), "JPEG", quality=90,
                       optimize=True, progressive=True)
    print("wrote", name, os.path.getsize(os.path.join(OUT, name)) // 1024, "KiB")


# 1. iOS Blue
img = gradient((8, 13, 26), (10, 40, 80))
img = glow(img, 540, 950, 520, (10, 132, 255), 0.9)
img = glow(img, 860, 1800, 420, (74, 163, 255), 0.45)
save(rings(img, 540, 1100, 7, 150, (166, 213, 255), 34), "smoothrom_ios_blue.jpg")

# 2. Midnight Glass
img = gradient((4, 6, 12), (16, 22, 38))
img = glow(img, 180, 320, 480, (109, 179, 242), 0.5)
img = glow(img, 980, 2150, 520, (10, 132, 255), 0.4)
save(rings(img, 900, 600, 6, 120, (166, 213, 255), 22), "smoothrom_midnight.jpg")

# 3. Aurora
img = gradient((6, 14, 28), (14, 34, 56))
img = glow(img, 250, 700, 560, (52, 199, 175), 0.55)
img = glow(img, 820, 1400, 620, (10, 132, 255), 0.6)
img = glow(img, 520, 2200, 520, (120, 90, 255), 0.45)
save(img, "smoothrom_aurora.jpg")

# 4. Sunset
img = gradient((32, 18, 38), (10, 20, 44))
img = glow(img, 540, 1750, 620, (255, 138, 92), 0.6)
img = glow(img, 540, 900, 460, (255, 92, 143), 0.35)
img = glow(img, 900, 400, 380, (120, 110, 255), 0.4)
save(img, "smoothrom_sunset.jpg")

# 5. Mint (light)
img = gradient((214, 240, 255), (126, 199, 255))
img = glow(img, 260, 700, 520, (255, 255, 255), 0.5)
img = glow(img, 800, 1700, 560, (52, 199, 89), 0.35)
save(rings(img, 760, 800, 8, 130, (255, 255, 255), 46), "smoothrom_mint.jpg")

# 6. Circuit
img = gradient((10, 12, 18), (20, 26, 38))
layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(layer)
for i in range(26):
    x = 40 + i * 42
    d.line([(x, 0), (x + 120, H)], fill=(42, 90, 160, 26), width=2)
for i in range(18):
    y = 120 + i * 130
    d.line([(0, y), (W, y - 90)], fill=(10, 132, 255, 22), width=2)
img = Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")
img = glow(img, 540, 1200, 620, (10, 132, 255), 0.3)
save(img, "smoothrom_circuit.jpg")
