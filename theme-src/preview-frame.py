#!/usr/bin/env python3
"""Compose a fake Tahriyne window frame out of the generated xfwm4 pieces, so
the decoration can be looked at without booting the ISO.

  python3 theme-src/preview-frame.py /tmp/frame.png
"""
import os
import sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
XF = os.path.join(ROOT, "config/includes.chroot/usr/share/themes/Tahriyne-Dark/xfwm4")
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/frame.png"

W, H = 980, 560
TH = 38
CORNER = 14
SIDE = 5
BOT = 5


def load(name):
    return Image.open(os.path.join(XF, name)).convert("RGBA")


def frame(active=True, buttons=("close", "hide", "maximize")):
    suf = "active" if active else "inactive"
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # body
    body = Image.new("RGBA", (W - 2 * SIDE, H - TH - BOT), (26, 21, 36, 255))
    canvas.paste(body, (SIDE, TH))
    # titlebar: tile the 8px slice across
    tl = load(f"title-1-{suf}.png")
    x = CORNER
    while x < W - CORNER:
        canvas.alpha_composite(tl, (x, 0))
        x += tl.width
    canvas.alpha_composite(load(f"top-left-{suf}.png"), (0, 0))
    canvas.alpha_composite(load(f"top-right-{suf}.png"), (W - CORNER, 0))
    # buttons at the left, macOS order
    bx = CORNER
    for b in buttons:
        canvas.alpha_composite(load(f"{b}-{suf}.png"), (bx, 0))
        bx += load(f"{b}-{suf}.png").width
    # sides + bottom
    left = load(f"left-{suf}.png")
    right = load(f"right-{suf}.png")
    y = TH
    while y < H - CORNER:
        canvas.alpha_composite(left, (0, y))
        canvas.alpha_composite(right, (W - SIDE, y))
        y += left.height
    bot = load(f"bottom-{suf}.png")
    x = CORNER
    while x < W - CORNER:
        canvas.alpha_composite(bot, (x, H - BOT))
        x += bot.width
    canvas.alpha_composite(load(f"bottom-left-{suf}.png"), (0, H - CORNER))
    canvas.alpha_composite(load(f"bottom-right-{suf}.png"), (W - CORNER, H - CORNER))
    return canvas


def main():
    a = frame(True)
    b = frame(False, buttons=("close", "hide", "maximize"))
    sheet = Image.new("RGBA", (W, H * 2 + 24), (8, 6, 12, 255))
    sheet.alpha_composite(a, (0, 0))
    sheet.alpha_composite(b, (0, H + 24))
    sheet.save(OUT)
    # zoom on the buttons so the circles can be judged
    zoom = a.crop((0, 0, 150, TH)).resize((600, TH * 4), Image.NEAREST)
    zoom.save(OUT.replace(".png", "-zoom.png"))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
