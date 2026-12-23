#!/usr/bin/env python3
"""A/B test: does GTK3 actually resolve the Adwaita resource that our theme
imports? Loads a deliberately broken resource path and the real one, and
compares what the parser reports."""
import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk


def probe(css):
    errs = []
    p = Gtk.CssProvider()
    p.connect("parsing-error", lambda prov, section, err: errs.append(err.message))
    p.load_from_data(css.encode("utf-8"))
    return errs


bogus = probe('@import url("resource:///org/gtk/libgtk/theme/NoSuchTheme/x.css");')
real = probe('@import url("resource:///org/gtk/libgtk/theme/Adwaita/gtk-contained-dark.css");')
plain = probe("window { background-color: #161220; }")

print(f"bogus import errors : {len(bogus)}  {bogus[:1]}")
print(f"adwaita import errors: {len(real)}  {real[:1]}")
print(f"plain css errors     : {len(plain)}")
print()
if len(bogus) > 0 and len(real) == 0:
    print("RESULT: the parser flags a missing resource but accepts Adwaita —")
    print("        the @import in gtk.css resolves on this GTK.")
elif len(bogus) == 0 and len(real) == 0:
    print("RESULT: this GTK never reports import failures; the A/B test proves nothing.")
else:
    print("RESULT: Adwaita import reported an error — do not rely on it.")
