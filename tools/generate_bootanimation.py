#!/usr/bin/env python3
"""Generate an original SmoothROM v2.4.0 bootanimation.zip (720x1600, 12 fps)."""
import math
import os
import shutil
import subprocess

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 720, 1600
FRAMES = 36
FPS = 12
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = os.path.join(ROOT, ".cache/bootanim")
PART = os.path.join(BASE, "part0")
OUT = os.path.join(ROOT, "modules/smoothrom240-soundanim/system/media/bootanimation.zip")
FONT = "/usr/share/fonts/noto/NotoSans-Regular.ttf"
FONT_BOLD = "/usr/share/fonts/noto/NotoSans-Bold.ttf"

shutil.rmtree(BASE, ignore_errors=True)
os.makedirs(PART, exist_ok=True)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def background():
    img = Image.new("RGB", (W, H))
    px = img.load()
    for y in range(H):
        c = lerp((4, 6, 12), (14, 21, 32), y / (H - 1))
        for x in range(W):
            px[x, y] = c
    return img


BASE_IMG = background()


def radial_glow(size, color, alpha):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = W // 2, H // 2 - 60
    d.ellipse([cx - size, cy - size, cx + size, cy + size],
              fill=color + (alpha,))
    return layer.filter(ImageFilter.GaussianBlur(size * 0.5))


GLOW = radial_glow(360, (10, 132, 255), 120)
GLOW_SOFT = radial_glow(480, (74, 163, 255), 50)

font_logo = ImageFont.truetype(FONT_BOLD, 74)
font_sub = ImageFont.truetype(FONT, 26)

for f in range(FRAMES):
    phase = f / FRAMES
    # ease in for the first third, gentle breathing afterwards
    if f < 12:
        p = f / 11.0
        alpha = int(255 * (p * p * (3 - 2 * p)))
        scale = 0.86 + 0.14 * p
    else:
        q = (f - 12) / (FRAMES - 12)
        alpha = 255
        scale = 1.0 + 0.012 * math.sin(q * 2 * math.pi)
    frame = BASE_IMG.copy().convert("RGBA")
    frame = Image.alpha_composite(frame, GLOW_SOFT)
    frame = Image.alpha_composite(frame, GLOW)

    # Smooth ring mark: two open arcs, drawn on an upscaled layer.
    S = 4
    mark = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(mark)
    cx, cy = W * S // 2, (H // 2 - 150) * S
    r = int(112 * S * scale)
    d.arc([cx - r, cy - r, cx + r, cy + r], start=200, end=470,
          fill=(255, 255, 255, alpha), width=int(9 * S))
    r2 = int(78 * S * scale)
    d.arc([cx - r2, cy - r2, cx + r2, cy + r2], start=20, end=290,
          fill=(10, 132, 255, alpha), width=int(9 * S))
    mark = mark.resize((W, H), Image.LANCZOS)
    frame = Image.alpha_composite(frame, mark)

    draw = ImageDraw.Draw(frame)
    # wordmark
    text = "SmoothROM"
    tw = draw.textlength(text, font=font_logo)
    draw.text(((W - tw) / 2, H // 2 + 80), text,
              font=font_logo, fill=(242, 247, 255, alpha))
    sub = "iOS EXPERIENCE EDITION"
    sw = draw.textlength(sub, font=font_sub)
    # letter space manually
    x = (W - sw - 14 * (len(sub) - 1)) / 2
    for ch in sub:
        draw.text((x, H // 2 + 176), ch, font=font_sub,
                  fill=(166, 213, 255, int(alpha * 0.8)))
        x += draw.textlength(ch, font=font_sub) + 14

    # progress dots
    for i in range(3):
        lit = (f // 4) % 3 == i
        color = (10, 132, 255, alpha) if lit else (60, 74, 96, int(alpha * 0.7))
        dx = W // 2 - 26 + i * 26
        draw.ellipse([dx, H // 2 + 250, dx + 8, H // 2 + 258], fill=color)

    frame.convert("RGB").save(os.path.join(PART, "%05d.jpg" % f),
                              "JPEG", quality=88, optimize=True)

with open(os.path.join(BASE, "desc.txt"), "w") as fh:
    fh.write("%d %d %d\n" % (W, H, FPS))
    fh.write("p 0 0 part0\n")

if os.path.exists(OUT):
    os.remove(OUT)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
subprocess.run(["zip", "-q", "-0", "-r", OUT, "desc.txt", "part0"], cwd=BASE,
               check=True)
print("wrote", OUT, os.path.getsize(OUT) // 1024, "KiB")
