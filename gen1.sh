#!/bin/bash
# Generates the Tahriyne OS config tree (part 1: desktop config, skel, scripts).
set -euo pipefail
R=/workspace/tahriyne-os
C=$R/config/includes.chroot

X=$C/etc/xdg/xfce4/xfconf/xfce-perchannel-xml
mkdir -p "$X"

# ---------------------------------------------------------------- panel
cat > "$X/xfce4-panel.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>

<channel name="xfce4-panel" version="1.0">
  <property name="configver" type="int" value="2"/>
  <property name="panels" type="array">
    <value type="int" value="1"/>
    <property name="panel-1" type="empty">
      <property name="position" type="string" value="p=6;x=0;y=0"/>
      <property name="length" type="uint" value="100"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="size" type="uint" value="34"/>
      <property name="icon-size" type="uint" value="18"/>
      <property name="background-style" type="uint" value="1"/>
      <property name="background-rgba" type="array">
        <value type="double" value="0.043137"/>
        <value type="double" value="0.031373"/>
        <value type="double" value="0.062745"/>
        <value type="double" value="1.000000"/>
      </property>
      <property name="background-alpha" type="uint" value="88"/>
      <property name="enter-opacity" type="uint" value="100"/>
      <property name="leave-opacity" type="uint" value="100"/>
      <property name="plugin-ids" type="array">
        <value type="int" value="1"/>
        <value type="int" value="2"/>
        <value type="int" value="3"/>
        <value type="int" value="4"/>
        <value type="int" value="5"/>
        <value type="int" value="6"/>
        <value type="int" value="7"/>
        <value type="int" value="8"/>
        <value type="int" value="9"/>
        <value type="int" value="10"/>
      </property>
    </property>
  </property>
  <property name="plugins" type="empty">
    <property name="plugin-1" type="string" value="whiskermenu">
      <property name="button-icon" type="string" value="/usr/share/tahriyne/logo-32.png"/>
      <property name="button-title" type="string" value="Tahriyne"/>
      <property name="show-button-title" type="bool" value="false"/>
      <property name="show-menu-icons" type="bool" value="true"/>
      <property name="menu-width" type="uint" value="420"/>
      <property name="menu-height" type="uint" value="560"/>
    </property>
    <property name="plugin-2" type="string" value="separator">
      <property name="expand" type="bool" value="true"/>
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-3" type="string" value="clock">
      <property name="mode" type="uint" value="2"/>
      <property name="digital-format" type="string" value="%a %d %b  ·  %H:%M"/>
      <property name="digital-time-format" type="bool" value="false"/>
      <property name="show-seconds" type="bool" value="false"/>
      <property name="tooltip-format" type="string" value="%A %d %B %Y"/>
    </property>
    <property name="plugin-4" type="string" value="separator">
      <property name="expand" type="bool" value="true"/>
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-5" type="string" value="systray">
      <property name="square-icons" type="bool" value="true"/>
      <property name="known-items" type="array">
        <value type="string" value="Nm-applet"/>
        <value type="string" value="blueman"/>
      </property>
    </property>
    <property name="plugin-6" type="string" value="pulseaudio">
      <property name="enable-keyboard-shortcuts" type="bool" value="true"/>
      <property name="show-notifications" type="bool" value="true"/>
    </property>
    <property name="plugin-7" type="string" value="power-manager-plugin"/>
    <property name="plugin-8" type="string" value="notification-plugin"/>
    <property name="plugin-9" type="string" value="separator">
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-10" type="string" value="actions">
      <property name="items" type="array">
        <value type="string" value="lock-screen"/>
        <value type="string" value="logout"/>
        <value type="string" value="suspend"/>
        <value type="string" value="restart"/>
        <value type="string" value="shutdown"/>
      </property>
    </property>
  </property>
</channel>
XML

# ---------------------------------------------------------------- xsettings
cat > "$X/xsettings.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>

<channel name="xsettings" version="1.0">
  <property name="Net" type="empty">
    <property name="ThemeName" type="string" value="Tahriyne-Dark"/>
    <property name="IconThemeName" type="string" value="Tahriyne"/>
    <property name="DoubleClickTime" type="int" value="400"/>
    <property name="DoubleClickDistance" type="int" value="5"/>
    <property name="DndDragThreshold" type="int" value="8"/>
    <property name="CursorBlink" type="bool" value="true"/>
    <property name="CursorBlinkTime" type="int" value="1200"/>
    <property name="SoundThemeName" type="string" value="freedesktop"/>
    <property name="EnableEventSounds" type="bool" value="true"/>
    <property name="EnableInputFeedbackSounds" type="bool" value="false"/>
  </property>
  <property name="Xft" type="empty">
    <property name="DPI" type="int" value="96"/>
    <property name="Antialias" type="int" value="1"/>
    <property name="Hinting" type="int" value="1"/>
    <property name="HintStyle" type="string" value="hintslight"/>
    <property name="RGBA" type="string" value="rgb"/>
  </property>
  <property name="Gtk" type="empty">
    <property name="CanChangeAccels" type="bool" value="false"/>
    <property name="ColorPalette" type="string" value="black:white:gray50:red:purple:blue:light blue:green:yellow:orange:lavender:brown:goldenrod4:dodger blue:pink:light green:gray10:gray30:gray75:gray90"/>
    <property name="FontName" type="string" value="Inter 10"/>
    <property name="MonospaceFontName" type="string" value="JetBrains Mono 10"/>
    <property name="IconSizes" type="string" value=""/>
    <property name="KeyThemeName" type="string" value=""/>
    <property name="ToolbarStyle" type="string" value="icons"/>
    <property name="ToolbarIconSize" type="int" value="3"/>
    <property name="MenuImages" type="bool" value="true"/>
    <property name="ButtonImages" type="bool" value="true"/>
    <property name="MenuBarAccel" type="string" value="F10"/>
    <property name="CursorThemeName" type="string" value="Adwaita"/>
    <property name="CursorThemeSize" type="int" value="24"/>
    <property name="DecorationLayout" type="string" value="close,minimize,maximize:"/>
    <property name="DialogsUseHeader" type="bool" value="false"/>
    <property name="TitlebarMiddleClick" type="string" value="lower"/>
  </property>
  <property name="Gdk" type="empty">
    <property name="WindowScalingFactor" type="int" value="1"/>
  </property>
</channel>
XML

# ---------------------------------------------------------------- xfwm4
cat > "$X/xfwm4.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>

<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="theme" type="string" value="Tahriyne-Dark"/>
    <property name="button_layout" type="string" value="CHM|"/>
    <property name="title_font" type="string" value="Inter SemiBold 10"/>
    <property name="title_alignment" type="string" value="center"/>
    <property name="title_shadow_active" type="string" value="false"/>
    <property name="title_shadow_inactive" type="string" value="false"/>
    <property name="double_click_action" type="string" value="maximize"/>
    <property name="workspace_count" type="int" value="2"/>
    <property name="snap_to_window" type="bool" value="true"/>
    <property name="tile_on_move" type="bool" value="true"/>
    <property name="wrap_windows" type="bool" value="true"/>
    <property name="wrap_workspaces" type="bool" value="false"/>
    <property name="use_compositing" type="bool" value="true"/>
    <property name="show_frame_shadow" type="bool" value="true"/>
    <property name="show_popup_shadow" type="bool" value="true"/>
    <property name="box_move" type="bool" value="false"/>
    <property name="box_resize" type="bool" value="false"/>
    <property name="raise_on_focus" type="bool" value="false"/>
    <property name="click_to_focus" type="bool" value="true"/>
    <property name="scroll_workspaces" type="bool" value="false"/>
  </property>
</channel>
XML

# ---------------------------------------------------------------- desktop / wallpaper
cat > "$X/xfce4-desktop.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>

<channel name="xfce4-desktop" version="1.0">
  <property name="backdrop" type="empty">
    <property name="screen0" type="empty">
      <property name="monitor0" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0"/>
          <property name="image-style" type="int" value="5"/>
          <property name="last-image" type="string" value="/usr/share/backgrounds/tahriyne/wallpaper.png"/>
        </property>
      </property>
      <property name="monitorLVDS-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0"/>
          <property name="image-style" type="int" value="5"/>
          <property name="last-image" type="string" value="/usr/share/backgrounds/tahriyne/wallpaper.png"/>
        </property>
      </property>
      <property name="monitorHDMI-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="color-style" type="int" value="0"/>
          <property name="image-style" type="int" value="5"/>
          <property name="last-image" type="string" value="/usr/share/backgrounds/tahriyne/wallpaper.png"/>
        </property>
      </property>
    </property>
  </property>
  <property name="desktop-icons" type="empty">
    <property name="icon-size" type="uint" value="48"/>
    <property name="file-icons" type="empty">
      <property name="show-filesystem" type="bool" value="true"/>
      <property name="show-home" type="bool" value="false"/>
      <property name="show-trash" type="bool" value="true"/>
      <property name="show-removable" type="bool" value="true"/>
    </property>
    <property name="tooltip-size" type="double" value="64.000000"/>
  </property>
</channel>
XML

# ---------------------------------------------------------------- plank (skel)
P=$C/etc/skel/.config/plank/dock1
mkdir -p "$P/launchers"
cat > "$P/settings" <<'CONF'
[PlankDockPreferences]
Theme=Tahriyne
IconSize=48
Position=3
HideMode=0
LockItems=true
ZoomEnabled=true
ZoomPercent=125
CurrentWorkspaceOnly=false
CONF

mklauncher () {
  printf '[PlankDockItemPreferences]\nLauncher=file:///usr/share/applications/%s\n' "$2" > "$P/launchers/$1.dockitem"
}
mklauncher 01-fichiers    thunar.desktop
mklauncher 02-terminal    xfce4-terminal.desktop
mklauncher 03-editeur     mousepad.desktop
mklauncher 04-navigateur  firefox-esr.desktop
mklauncher 05-waydroid    tahriyne-waydroid.desktop
mklauncher 06-photos      ristretto.desktop
mklauncher 07-musique     parole.desktop
mklauncher 08-reglages    xfce4-settings-manager.desktop

# ---------------------------------------------------------------- lightdm greeter
mkdir -p "$C/etc/lightdm"
cat > "$C/etc/lightdm/lightdm-gtk-greeter.conf" <<'CONF'
[greeter]
background=/usr/share/backgrounds/tahriyne/wallpaper.png
theme-name=Tahriyne-Dark
icon-theme-name=Tahriyne
font-name=Inter 10
xft-antialias=true
xft-dpi=96
xft-hintstyle=hintslight
xft-rgba=rgb
indicators=~host;~spacer;~clock;~spacer;~session;~power
clock-format=%a %d %b  %H:%M
user-background=false
hide-user-image=false
CONF

# ---------------------------------------------------------------- autostart: plank + first login
mkdir -p "$C/etc/xdg/autostart"
cat > "$C/etc/xdg/autostart/plank.desktop" <<'CONF'
[Desktop Entry]
Type=Application
Name=Plank
Comment=Tahriyne dock
Exec=plank
OnlyShowIn=XFCE;
NoDisplay=true
X-GNOME-Autostart-enabled=true
X-GNOME-Autostart-Delay=2
CONF

cat > "$C/etc/xdg/autostart/tahriyne-first-login.desktop" <<'CONF'
[Desktop Entry]
Type=Application
Name=Tahriyne first login
Comment=Applies the wallpaper to real monitors and finishes setup
Exec=/usr/local/bin/tahriyne-first-login
OnlyShowIn=XFCE;
NoDisplay=true
X-GNOME-Autostart-enabled=true
X-GNOME-Autostart-Delay=1
CONF

# ---------------------------------------------------------------- scripts
mkdir -p "$C/usr/local/bin"

cat > "$C/usr/local/bin/tahriyne-first-login" <<'SH'
#!/bin/bash
# Tahriyne OS — first login, per user, runs once.
# The shipped xfce4-desktop.xml can only guess monitor names, so the
# wallpaper is re-applied here to whatever the machine actually reports.
set -u

MARK="${XDG_CONFIG_HOME:-$HOME/.config}/tahriyne/.first-login-done"
WALL=/usr/share/backgrounds/tahriyne/wallpaper.png

if [ -e "$MARK" ]; then
    exit 0
fi

mkdir -p "$(dirname "$MARK")"

if command -v xfconf-query >/dev/null 2>&1 && [ -e "$WALL" ]; then
    # every backdrop property that points at an image, on every monitor
    xfconf-query -c xfce4-desktop -l 2>/dev/null | grep -E 'last-image$' | while read -r prop; do
        xfconf-query -c xfce4-desktop -p "$prop" -s "$WALL" 2>/dev/null || true
    done
    xfconf-query -c xfce4-desktop -l 2>/dev/null | grep -E 'image-style$' | while read -r prop; do
        xfconf-query -c xfce4-desktop -p "$prop" -s 5 2>/dev/null || true
    done
fi

# make sure the dock is up even if the autostart entry was skipped
if command -v plank >/dev/null 2>&1 && ! pgrep -x plank >/dev/null 2>&1; then
    ( plank >/dev/null 2>&1 & )
fi

touch "$MARK"
exit 0
SH

cat > "$C/usr/local/bin/tahriyne-waydroid-init" <<'SH'
#!/bin/bash
# Tahriyne OS — initialise Waydroid (one time).
# Downloads the Android system image (~1 GB). Needs internet.
set -u

if [ "$(id -u)" -ne 0 ]; then
    if command -v pkexec >/dev/null 2>&1; then
        exec pkexec /usr/local/bin/tahriyne-waydroid-init "$@"
    fi
    echo "Run this as root: sudo tahriyne-waydroid-init"
    exit 1
fi

echo "== Waydroid on Tahriyne OS =="
if ! lsmod 2>/dev/null | grep -q '^binder_linux'; then
    modprobe binder_linux 2>/dev/null || echo "note: binder_linux module not loaded yet (reboot may be needed)"
fi

if [ -f /var/lib/waydroid/images/system.img ]; then
    echo "Android image already present, nothing to download."
else
    echo "Downloading the Android image. This is about 1 GB and can take a while."
    if ! waydroid init -s GAPPS; then
        echo
        echo "Waydroid init failed. Usual causes: no network, or a mirror hiccup."
        echo "Re-run this command to try again."
        exit 1
    fi
fi

systemctl enable --now waydroid-container 2>/dev/null || true
echo
echo "Done. Start Waydroid from the dock, or run: waydroid session start"
SH

chmod 0755 "$C/usr/local/bin/tahriyne-first-login" "$C/usr/local/bin/tahriyne-waydroid-init"

# ---------------------------------------------------------------- desktop entries
mkdir -p "$C/usr/share/applications"
cat > "$C/usr/share/applications/tahriyne-waydroid.desktop" <<'CONF'
[Desktop Entry]
Type=Application
Name=Waydroid
Name[fr]=Waydroid (Android)
Comment=Android apps on Tahriyne OS
Comment[fr]=Applications Android sur Tahriyne OS
Exec=tahriyne-waydroid-run
Icon=/usr/share/tahriyne/logo-48.png
Terminal=false
Categories=System;Emulator;
Keywords=android;waydroid;apps;
CONF

cat > "$C/usr/share/applications/tahriyne-waydroid-setup.desktop" <<'CONF'
[Desktop Entry]
Type=Application
Name=Waydroid — initialisation
Comment=Download the Android image the first time (about 1 GB)
Exec=xfce4-terminal --title="Waydroid" --command="sudo tahriyne-waydroid-init"
Icon=/usr/share/tahriyne/logo-48.png
Terminal=false
Categories=System;
CONF

cat > "$C/usr/local/bin/tahriyne-waydroid-run" <<'SH'
#!/bin/bash
# Start the Waydroid session and open the full Android UI.
set -u
if [ ! -f /var/lib/waydroid/images/system.img ]; then
    xfce4-terminal --title="Waydroid" --command="sudo tahriyne-waydroid-init" \
        --hold 2>/dev/null || sudo tahriyne-waydroid-init
    exit 0
fi
if ! pgrep -f 'waydroid session' >/dev/null 2>&1; then
    nohup waydroid session start >/dev/null 2>&1 &
    sleep 3
fi
waydroid show-full-ui >/dev/null 2>&1 &
exit 0
SH
chmod 0755 "$C/usr/local/bin/tahriyne-waydroid-run"

echo "part 1 written"
find "$R/config" -type f | wc -l
