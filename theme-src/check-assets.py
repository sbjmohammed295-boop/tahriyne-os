#!/usr/bin/env python3
from PIL import Image
import os
base = "/workspace/tahriyne-os/config/includes.chroot/usr/share/themes/Tahriyne-Dark/xfwm4"
for name in ("close-active.png", "close-prelight.png", "top-left-active.png",
             "top-right-active.png", "title-1-active.png", "bottom-left-active.png",
             "hide-inactive.png"):
    im = Image.open(os.path.join(base, name))
    print(f"{name:24s} {str(im.size):10s} {im.mode:5s} corner={im.getpixel((0,0))} mid={im.getpixel((im.size[0]//2, im.size[1]//2))}")
