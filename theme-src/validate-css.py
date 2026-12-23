#!/usr/bin/env python3
"""Validate the Tahriyne GTK stylesheets with GTK's own CSS parser.

GTK's parser is the only thing that decides whether a stylesheet is valid, so
this loads each file through Gtk.CssProvider and reports every parsing error
it emits. No display is needed: CssProvider parses standalone.
"""
import sys
import gi

def check(gtk_version, path):
    try:
        gi.require_version("Gtk", gtk_version)
        from gi.repository import Gtk
    except Exception as exc:                                    # noqa: BLE001
        print(f"GTK {gtk_version}: not available here ({exc})")
        return None
    errors = []
    provider = Gtk.CssProvider()
    provider.connect("parsing-error", lambda p, section, error: errors.append(
        (section.to_string() if section else "?", error.message)))
    try:
        provider.load_from_path(path)
    except Exception as exc:                                    # noqa: BLE001
        print(f"{path}: load failed: {exc}")
        return False
    real = [e for e in errors if "Failed to import" not in e[1]]
    imports = [e for e in errors if "Failed to import" in e[1]]
    print(f"GTK {gtk_version}: {path}")
    print(f"  parse errors: {len(real)}")
    for where, msg in real[:20]:
        print(f"    {where}: {msg}")
    for where, msg in imports[:3]:
        print(f"  import note: {msg}")
    return not real

if __name__ == "__main__":
    ok = True
    for path in sys.argv[1:]:
        if path.endswith("gtk-3.0/gtk.css") or "gtk-3.0" in path:
            res = check("3.0", path)
        else:
            res = check("4.0", path)
        if res is False:
            ok = False
    sys.exit(0 if ok else 1)
