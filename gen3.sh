#!/bin/bash
set -eu
cd /workspace/tahriyne-os
mkdir -p theme-src/fonts
cp /workspace/mockups/webfonts/Inter-Regular.ttf theme-src/fonts/
cp /workspace/mockups/webfonts/Inter-Medium.ttf theme-src/fonts/
cp /workspace/mockups/webfonts/Inter-SemiBold.ttf theme-src/fonts/
cp "/workspace/mockups/webfonts/DancingScript[wght].ttf" theme-src/fonts/DancingScript.ttf
python3 theme-src/mkassets.py
echo "--- xfwm4 sample ---"
ls config/includes.chroot/usr/share/themes/Tahriyne-Dark/xfwm4 | head -10
echo "--- size ---"
du -sh config/includes.chroot
