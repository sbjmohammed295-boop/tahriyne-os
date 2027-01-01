#!/usr/bin/env python3
"""Zellige wallpaper: a 60-degree triangular zellige field on near-black,
one purple glow low-left, a faint ZELLIGE wordmark. No photographic content."""
import math, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

W, H = int(sys.argv[1]), int(sys.argv[2])
OUT = sys.argv[3]
BG = (6, 6, 8)
PURPLE = (168, 85, 247)

img = Image.new("RGB", (W, H), BG)

# ---------------- glow: additive purple, low left, plus a smaller top-right wash
def glow_layer(cx, cy, rx, ry, strength):
    """Radial gradient built small and upscaled, so there is no banding."""
    lw, lh = 240, 135
    g = Image.new("RGB", (lw, lh), (0, 0, 0))
    px = g.load()
    for j in range(lh):
        for i in range(lw):
            gx = (i / (lw - 1)) * W
            gy = (j / (lh - 1)) * H
            dist = math.hypot((gx - cx) / rx, (gy - cy) / ry)
            a = max(0.0, 1.0 - dist) ** 2.2 * strength
            px[i, j] = (int(PURPLE[0] * a), int(PURPLE[1] * a), int(PURPLE[2] * a))
    return g.resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(W // 60))

g1 = glow_layer(W * 0.22, H * 1.02, W * 0.60, H * 0.66, 1.0)
g2 = glow_layer(W * 0.88, H * -0.08, W * 0.38, H * 0.40, 0.30)
img = ImageChops.add(ImageChops.add(img, g1), g2)

# ---------------- zellige mesh: 60-degree triangle lattice
S = max(44, W // 26)                      # triangle edge
h = S * math.sqrt(3) / 2
layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(layer)
cxg, cyg = W * 0.22, H * 1.06

row = 0
y = -h
while y < H + h:
    x0 = -S if row % 2 == 0 else -S + S / 2
    x = x0
    while x < W + S:
        dist = math.hypot((x - cxg), (y - cyg) * 0.85) / (W * 0.92)
        a = max(0.0, min(1.0, 1.0 - dist)) ** 1.7
        line = (176, 132, 255, int(5 + 40 * a))
        d.line([(x, y), (x + S, y)], fill=line, width=1)
        d.line([(x, y), (x + S / 2, y + h)], fill=line, width=1)
        d.line([(x + S, y), (x + S / 2, y + h)], fill=line, width=1)
        # a faint filled diamond in every third cell, so it reads as zellige and not graph paper
        if (row + int(x / S)) % 3 == 0:
            d.polygon([(x + S / 2, y + h * 0.18), (x + S * 0.78, y + h * 0.62),
                       (x + S / 2, y + h * 1.06), (x + S * 0.22, y + h * 0.62)],
                      fill=(150, 105, 235, int(4 + 20 * a)))
        x += S
    y += h
    row += 1

img = Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")

# ---------------- wordmark
wm = Image.new("RGBA", (W, H), (0, 0, 0, 0))
wd = ImageDraw.Draw(wm)
size = int(H * 0.115)
font = None
for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
             "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"):
    try:
        font = ImageFont.truetype(path, size); break
    except Exception:
        continue
text = "Z E L L I G E"
if font:
    bb = wd.textbbox((0, 0), text, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    wd.text(((W - tw) / 2, (H - th) / 2 - th * 0.15), text, font=font,
            fill=(196, 172, 246, 26))
    img = Image.alpha_composite(img.convert("RGBA"), wm).convert("RGB")

# ---------------- vignette: edges to black, top strip darker for the bar
vig = Image.new("L", (W, H), 0)
vd = ImageDraw.Draw(vig)
vd.ellipse([-W * 0.18, -H * 0.30, W * 1.18, H * 1.22], fill=255)
vig = vig.filter(ImageFilter.GaussianBlur(W // 20))
img = Image.composite(img, Image.new("RGB", (W, H), (3, 3, 5)), vig)
img.save(OUT, optimize=True)
print(OUT, img.size)
