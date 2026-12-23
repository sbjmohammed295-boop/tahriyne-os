#!/bin/bash
# Build tahriyne-theme_<version>_all.deb from the tree the ISO also uses.
# No root needed: dpkg-deb -b --root-owner-group.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
VER=$(sed -n 's/^VERSION="\([^"]*\).*/\1/p' "$ROOT/auto/config" 2>/dev/null | head -1)
VER=${VER:-1.0}
NAME="tahriyne-theme_${VER}_all"
STAGE="$ROOT/packaging/stage/$NAME"
INC="$ROOT/config/includes.chroot"

rm -rf "$ROOT/packaging/stage"
mkdir -p "$STAGE/DEBIAN"

# --- payload: exactly the visual assets the image ships
for d in usr/share/themes usr/share/plank usr/share/icons/Tahriyne \
         usr/share/backgrounds usr/share/tahriyne; do
    if [ -d "$INC/$d" ]; then
        mkdir -p "$STAGE/$(dirname "$d")"
        cp -a "$INC/$d" "$STAGE/$d"
    fi
done

SIZE=$(du -sk --exclude=DEBIAN "$STAGE" | awk '{print $1}')

cat > "$STAGE/DEBIAN/control" <<EOF
Package: tahriyne-theme
Version: ${VER}
Architecture: all
Maintainer: Tahriyne OS <noreply@localhost>
Installed-Size: ${SIZE}
Depends: gtk-update-icon-cache, hicolor-icon-theme
Recommends: xfwm4, plank, xfce4-panel, fonts-inter, adwaita-icon-theme
Section: x11
Priority: optional
Description: Tahriyne OS desktop theme
 GTK3 and GTK4 stylesheets, the xfwm4 window decoration with round
 traffic-light buttons, the Plank dock theme, the wallpaper, the logo
 and the signature. Built for XFCE on Debian, usable on any GTK3 desktop.
EOF

cat > "$STAGE/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ -d /usr/share/icons/Tahriyne ]; then
    gtk-update-icon-cache -f -t /usr/share/icons/Tahriyne >/dev/null 2>&1 || true
fi
exit 0
EOF
chmod 0755 "$STAGE/DEBIAN/postinst"

cat > "$STAGE/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if [ -d /usr/share/icons/Tahriyne ]; then
    gtk-update-icon-cache -f -t /usr/share/icons/Tahriyne >/dev/null 2>&1 || true
fi
exit 0
EOF
chmod 0755 "$STAGE/DEBIAN/postrm"

mkdir -p "$ROOT/dist"
dpkg-deb --root-owner-group -Zxz -b "$STAGE" "$ROOT/dist/${NAME}.deb" >/dev/null
echo "built $ROOT/dist/${NAME}.deb"
ls -l "$ROOT/dist/${NAME}.deb"
