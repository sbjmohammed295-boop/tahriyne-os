#!/usr/bin/env python3
"""Generate Tahriyne OS raster assets: xfwm4 decoration, logo icons, signature.

Everything here is drawn from the palette in theme.css / gtk.css so the
decoration and the icons cannot drift away from the theme.

  python3 theme-src/mkassets.py            # write into config/includes.chroot
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INC = os.path.join(ROOT, "config", "includes.chroot")
XFWM = os.path.join(INC, "usr/share/themes/Tahriyne-Dark/xfwm4")
ICONS = os.path.join(INC, "usr/share/icons/Tahriyne")
BRAND = os.path.join(INC, "usr/share/tahriyne")
BG = os.path.join(INC, "usr/share/backgrounds/tahriyne")

SS = 4  # supersample factor for antialiasing

# palette
BG_TOP = (30, 24, 41)
BG_BOT = (23, 18, 32)
BG_INACT_TOP = (23, 19, 32)
BG_INACT_BOT = (19, 16, 27)
EDGE_TOP = (255, 255, 255, 38)
EDGE_BOT = (13, 10, 18, 255)
BORDER = (255, 255, 255, 24)
CLOSE = (255, 95, 87)
MIN = (254, 188, 46)
MAX = (40, 200, 64)

TH = 38          # titlebar height
BTN_W = 21       # button image width
BTN_R = 6.5      # circle radius
CORNER = 14      # window corner radius


def new(w, h, color=(0, 0, 0, 0)):
    return Image.new("RGBA", (w * SS, h * SS), color)


def save(img, path, size):
    img.resize(size, Image.LANCZOS).save(path, "PNG", optimize=True)


def vgrad(w, h, top, bot):
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(h * SS):
        t = y / max(1, (h * SS - 1))
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(4))
        d.line([(0, y), (w * SS, y)], fill=c)
    return img


# ----------------------------------------------------------------- titlebar
def titlebar(active=True):
    """A 1xTH slice: gradient + top highlight line + bottom border."""
    top = BG_TOP if active else BG_INACT_TOP
    bot = BG_BOT if active else BG_INACT_BOT
    img = vgrad(8, TH, top + (255,), bot + (255,))
    d = ImageDraw.Draw(img)
    hi = tuple(int(top[i] + (255 - top[i]) * 0.13) for i in range(3)) + (255,)
    d.line([(0, 0), (8 * SS, 0)], fill=hi)                       # top hairline
    d.line([(0, (TH - 1) * SS), (8 * SS, (TH - 1) * SS)], fill=EDGE_BOT)
    return img


def corner(side, active=True, top=True):
    """Rounded corner tile CORNER wide, TH tall."""
    w = CORNER
    top_c = BG_TOP if active else BG_INACT_TOP
    img = new(w, TH)
    # paint the titlebar gradient, then punch the outside of the corner
    grad = vgrad(w, TH, top_c + (255,), (BG_BOT if active else BG_INACT_BOT) + (255,))
    mask = Image.new("L", (w * SS, TH * SS), 0)
    md = ImageDraw.Draw(mask)
    if top:
        if side == "left":
            md.rounded_rectangle([0, 0, (w + CORNER) * SS, (TH + CORNER) * SS],
                                 radius=CORNER * SS, fill=255)
        else:
            md.rounded_rectangle([-CORNER * SS, 0, w * SS, (TH + CORNER) * SS],
                                 radius=CORNER * SS, fill=255)
    else:
        if side == "left":
            md.rounded_rectangle([0, -CORNER * SS, (w + CORNER) * SS, TH * SS],
                                 radius=CORNER * SS, fill=255)
        else:
            md.rounded_rectangle([-CORNER * SS, -CORNER * SS, w * SS, TH * SS],
                                 radius=CORNER * SS, fill=255)
    img.paste(grad, (0, 0), mask)
    d = ImageDraw.Draw(img)
    # 1px edge following the rounded corner (opaque, so it survives downscaling)
    hi = tuple(int(top_c[i] + (255 - top_c[i]) * 0.13) for i in range(3)) + (255,)
    if side == "left":
        d.arc([0, 0, CORNER * SS, CORNER * SS], start=180, end=270, fill=hi, width=SS)
    else:
        d.arc([(w - CORNER) * SS, 0, w * SS, CORNER * SS], start=270, end=360, fill=hi, width=SS)
    return img


def side_bar(side, active=True):
    """5px wide vertical strip for left/right window edges."""
    top = BG_TOP if active else BG_INACT_TOP
    bot = BG_BOT if active else BG_INACT_BOT
    img = vgrad(5, 24, top + (255,), bot + (255,))
    return img


def bottom_bar(active=True):
    img = Image.new("RGBA", (24 * SS, 5 * SS), BG_BOT + (255,))
    d = ImageDraw.Draw(img)
    d.line([(0, 4 * SS), (24 * SS, 4 * SS)], fill=EDGE_BOT)
    return img


def bottom_corner(side, active=True):
    w = CORNER
    img = new(w, w)
    mask = Image.new("L", (w * SS, w * SS), 0)
    md = ImageDraw.Draw(mask)
    if side == "left":
        md.rounded_rectangle([0, -CORNER * SS, (w + CORNER) * SS, w * SS], radius=CORNER * SS, fill=255)
    else:
        md.rounded_rectangle([-CORNER * SS, -CORNER * SS, w * SS, w * SS], radius=CORNER * SS, fill=255)
    solid = Image.new("RGBA", (w * SS, w * SS), BG_BOT + (255,))
    img.paste(solid, (0, 0), mask)
    return img


def button(kind, state):
    """One traffic light: 21x38 tile, circle r=6.5 centred left-ish."""
    img = new(BTN_W, TH)
    d = ImageDraw.Draw(img)
    col = {"close": CLOSE, "hide": MIN, "maximize": MAX}[kind]
    if state in ("inactive",):
        fill = col + (110,)
    elif state == "prelight":
        fill = tuple(min(255, int(c * 1.12)) for c in col) + (255,)
    elif state == "pressed":
        fill = tuple(int(c * 0.78) for c in col) + (255,)
    else:
        fill = col + (255,)
    cx, cy = BTN_W / 2, TH / 2
    r = BTN_R if state != "pressed" else BTN_R - 0.5
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=fill)
    # macOS-style glyph appears on hover / press
    if state in ("prelight", "pressed"):
        g = (40, 20, 20, 200) if kind == "close" else (60, 40, 10, 200) if kind == "hide" else (10, 60, 20, 200)
        w = max(1, int(1.6 * SS))
        if kind == "close":
            d.line([(cx - 2.6) * SS, (cy - 2.6) * SS, (cx + 2.6) * SS, (cy + 2.6) * SS], fill=g, width=w)
            d.line([(cx - 2.6) * SS, (cy + 2.6) * SS, (cx + 2.6) * SS, (cy - 2.6) * SS], fill=g, width=w)
        elif kind == "hide":
            d.line([(cx - 2.8) * SS, cy * SS, (cx + 2.8) * SS, cy * SS], fill=g, width=w)
        else:
            d.line([(cx - 2.8) * SS, cy * SS, (cx + 2.8) * SS, cy * SS], fill=g, width=w)
            d.line([cx * SS, (cy - 2.8) * SS, cx * SS, (cy + 2.8) * SS], fill=g, width=w)
    return img


def build_xfwm():
    os.makedirs(XFWM, exist_ok=True)
    for active in (True, False):
        suf = "active" if active else "inactive"
        for i in range(1, 6):
            save(titlebar(active), os.path.join(XFWM, f"title-{i}-{suf}.png"), (8, TH))
        save(corner("left", active, True), os.path.join(XFWM, f"top-left-{suf}.png"), (CORNER, TH))
        save(corner("right", active, True), os.path.join(XFWM, f"top-right-{suf}.png"), (CORNER, TH))
        save(corner("left", active, False), os.path.join(XFWM, f"bottom-left-{suf}.png"), (CORNER, CORNER))
        save(corner("right", active, False), os.path.join(XFWM, f"bottom-right-{suf}.png"), (CORNER, CORNER))
        save(side_bar("left", active), os.path.join(XFWM, f"left-{suf}.png"), (5, 24))
        save(side_bar("right", active), os.path.join(XFWM, f"right-{suf}.png"), (5, 24))
        save(bottom_bar(active), os.path.join(XFWM, f"bottom-{suf}.png"), (24, 5))
        for kind in ("close", "hide", "maximize"):
            for state, name in (("active", f"{kind}-active"), ("inactive", f"{kind}-inactive"),
                                ("prelight", f"{kind}-prelight"), ("pressed", f"{kind}-pressed")):
                save(button(kind, state), os.path.join(XFWM, name + ".png"), (BTN_W, TH))
            # toggled variant (maximised window)
            for state, name in (("active", f"{kind}-toggled-active"), ("inactive", f"{kind}-toggled-inactive"),
                                ("prelight", f"{kind}-toggled-prelight"), ("pressed", f"{kind}-toggled-pressed")):
                save(button(kind, state), os.path.join(XFWM, name + ".png"), (BTN_W, TH))


# ----------------------------------------------------------------- logo
def logo(size):
    """Purple rounded tile with the white T, drawn at 4x then downsampled."""
    s = size * 4
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # vertical gradient inside the rounded square
    grad = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad)
    top = (188, 164, 255)
    bot = (91, 33, 182)
    for y in range(s):
        t = y / max(1, s - 1)
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,)
        gd.line([(0, y), (s, y)], fill=c)
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * 0.27), fill=255)
    img.paste(grad, (0, 0), mask)
    # top gloss
    gloss = Image.new("RGBA", (s, s), (255, 255, 255, 26))
    gm = Image.new("L", (s, s), 0)
    ImageDraw.Draw(gm).rounded_rectangle([0, 0, s - 1, int(s * 0.5)], radius=int(s * 0.27), fill=255)
    img.paste(gloss, (0, 0), Image.composite(gm, Image.new("L", (s, s), 0), mask))
    # the T
    d = ImageDraw.Draw(img)
    bar_w, bar_h = int(s * 0.531), int(s * 0.125)
    bar_x, bar_y = (s - bar_w) // 2, int(s * 0.266)
    d.rounded_rectangle([bar_x, bar_y, bar_x + bar_w, bar_y + bar_h],
                        radius=int(bar_h / 2), fill=(255, 255, 255, 255))
    stem_w, stem_h = int(s * 0.203), int(s * 0.406)
    stem_x = (s - stem_w) // 2
    d.rounded_rectangle([stem_x, bar_y + bar_h - int(s * 0.02), stem_x + stem_w, bar_y + bar_h + stem_h],
                        radius=int(stem_w / 2), fill=(255, 255, 255, 255))
    return img.resize((size, size), Image.LANCZOS)


def build_icons():
    for d in ("16x16", "24x24", "32x32", "48x48", "64x64", "128x128", "256x256", "512x512"):
        os.makedirs(os.path.join(ICONS, d, "apps"), exist_ok=True)
    for size in (16, 24, 32, 48, 64, 128, 256, 512):
        img = logo(size)
        for name in ("tahriyne-logo", "distributor-logo-tahriyne", "tahriyne-os"):
            img.save(os.path.join(ICONS, f"{size}x{size}/apps/{name}.png"), "PNG", optimize=True)
    os.makedirs(BRAND, exist_ok=True)
    for size in (32, 48, 128, 512):
        logo(size).save(os.path.join(BRAND, f"logo-{size}.png"), "PNG", optimize=True)
    # SVG for the docs and the web
    with open(os.path.join(BRAND, "logo.svg"), "w", encoding="utf-8") as fh:
        fh.write("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
  <defs>
    <linearGradient id="t" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#BCA4FF"/><stop offset="1" stop-color="#5B21B6"/>
    </linearGradient>
  </defs>
  <rect width="64" height="64" rx="17" fill="url(#t)"/>
  <rect width="64" height="32" rx="17" fill="#ffffff" opacity="0.10"/>
  <rect x="15" y="17" width="34" height="8" rx="4" fill="#ffffff"/>
  <rect x="26.5" y="24" width="11" height="26" rx="4" fill="#ffffff"/>
</svg>
""")
    # signature asset for the docs / greeter / store
    sig = Image.new("RGBA", (1400, 420), (0, 0, 0, 0))
    d = ImageDraw.Draw(sig)
    try:
        f = ImageFont.truetype(os.path.join(ROOT, "theme-src/fonts/DancingScript.ttf"), 150)
    except Exception:
        f = ImageFont.load_default()
    d.text((30, 90), "Mohammed Tahriyne", font=f, fill=(244, 240, 252, 220))
    d.line([(40, 290), (1330, 262)], fill=(167, 139, 250, 150), width=4)
    sig.save(os.path.join(BRAND, "signature.png"), "PNG", optimize=True)


if __name__ == "__main__":
    os.makedirs(BG, exist_ok=True)
    build_xfwm()
    build_icons()
    n = len([f for f in os.listdir(XFWM) if f.endswith(".png")])
    print(f"xfwm4: {n} images")
    print("icons + brand + signature written")
