#!/usr/bin/env python3
"""Prove that the Adwaita stylesheet GTK3 themes import really is inside
libgtk-3, by opening the library as a GResource directly (independent of
whatever the process-global registry happens to hold)."""
import glob
from gi.repository import Gio

paths = []
for pat in ("/usr/lib/x86_64-linux-gnu/libgtk-3.so*",
            "/usr/lib/libgtk-3.so*",
            "/usr/lib/aarch64-linux-gnu/libgtk-3.so*"):
    paths += [p for p in glob.glob(pat) if ".so." in p or p.endswith(".so")]

if not paths:
    print("libgtk-3 not found on this machine")
    raise SystemExit(2)

lib = sorted(paths)[0]
print("library:", lib)
res = Gio.Resource.load(lib)
print("resources registered:", res.get_registered())
kids = res.enumerate_children("/org/gtk/libgtk/theme")
print("themes:", kids)
for theme in ("Adwaita", "Adwaita-dark", "Default"):
    try:
        files = res.enumerate_children(f"/org/gtk/libgtk/theme/{theme}")
        print(f"  {theme}: {files}")
    except Exception as exc:                                    # noqa: BLE001
        print(f"  {theme}: {exc}")

for candidate in ("/org/gtk/libgtk/theme/Adwaita/gtk-contained-dark.css",
                  "/org/gtk/libgtk/theme/Adwaita/gtk-contained.css",
                  "/org/gtk/libgtk/theme/Default/Default-dark.css"):
    try:
        data = res.lookup_data(candidate, Gio.ResourceLookupFlags.NONE)
        print(f"OK  {candidate}  {data.get_size()} bytes")
    except Exception as exc:                                    # noqa: BLE001
        print(f"NO  {candidate}")
