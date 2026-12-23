#!/bin/bash
set -eu
R=/workspace/tahriyne-os
cd "$R"
mkdir -p config/includes.chroot/usr/share/backgrounds/tahriyne

echo "== rendering wallpaper =="
google-chrome --headless=new --no-sandbox --disable-gpu --hide-scrollbars \
  --window-size=2560,1440 --force-device-scale-factor=1 \
  --virtual-time-budget=4000 \
  --screenshot=/tmp/wall-2560.png \
  "file://$R/theme-src/wallpaper.html" 2>/dev/null
python3 - <<'PY'
from PIL import Image
im = Image.open("/tmp/wall-2560.png").convert("RGB")
print("wallpaper raw", im.size)
im.save("/workspace/tahriyne-os/config/includes.chroot/usr/share/backgrounds/tahriyne/wallpaper.png", optimize=True)
im.resize((1280, 720), Image.LANCZOS).save("/downloads/wall-preview.png")
PY

echo "== composing a fake window frame =="
python3 theme-src/preview-frame.py /downloads/frame-preview.png

echo "== sizes =="
du -sh config/includes.chroot/usr/share/backgrounds/tahriyne
ls -la config/includes.chroot/usr/share/backgrounds/tahriyne
