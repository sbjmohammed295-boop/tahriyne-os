#!/bin/bash
set -u
R=/workspace/tahriyne-os
cd "$R" || exit 1
T=config/includes.chroot/usr/share/themes/Tahriyne-Dark

echo "===== GTK3 CSS ====="
python3 theme-src/validate-css.py "$T/gtk-3.0/gtk.css"
echo
echo "===== GTK4 CSS ====="
python3 theme-src/validate-css.py "$T/gtk-4.0/gtk.css"
echo
echo "===== is the Adwaita resource really there? ====="
python3 - <<'PY'
try:
    from gi.repository import Gio
    for p in ("/org/gtk/libgtk/theme/Adwaita/gtk-contained-dark.css",
              "/org/gtk/libgtk/theme/Adwaita/gtk-contained.css"):
        try:
            f = Gio.resources_lookup_data(p, Gio.ResourceLookupFlags.NONE)
            print(f"OK  {p}  ({f.get_size()} bytes)")
        except Exception as e:
            print(f"NO  {p}  ({e})")
except Exception as e:
    print("gio unavailable:", e)
PY
