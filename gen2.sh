#!/bin/bash
# Generates the Tahriyne OS config tree (part 2: live-build config, package
# lists, chroot hooks).
set -euo pipefail
R=/workspace/tahriyne-os
cd "$R"

mkdir -p config/package-lists config/hooks/live config/hooks/normal auto

# ---------------------------------------------------------------- package lists
cat > config/package-lists/tahriyne-desktop.list.chroot <<'EOF'
# Tahriyne OS — desktop
# XFCE 4.18 chosen for RAM: see README "Why XFCE".
xfce4
xfce4-terminal
xfce4-whiskermenu-plugin
xfce4-notifyd
xfce4-power-manager
xfce4-screenshooter
xfce4-taskmanager
thunar
thunar-archive-plugin
thunar-volman
mousepad
ristretto
parole
atril
file-roller
plank

# session, login, hardware
lightdm
lightdm-gtk-greeter
network-manager
network-manager-gnome
blueman
pulseaudio
pavucontrol
gnome-keyring

# system utilities
sudo
curl
git
htop
less
unzip
p7zip-full
gvfs
gvfs-backends
xdg-user-dirs
xdg-utils
EOF

cat > config/package-lists/tahriyne-fonts.list.chroot <<'EOF'
# Tahriyne OS — type
fonts-inter
fonts-jetbrains-mono
fonts-cantarell
fonts-noto-core
fonts-noto-extra
fonts-noto-color-emoji
fonts-liberation
EOF

cat > config/package-lists/tahriyne-kernel.list.chroot <<'EOF'
# Tahriyne OS — kernel and firmware
# binder_linux (Waydroid) is a module of this kernel; see README.
linux-image-amd64
firmware-iwlwifi
firmware-realtek
firmware-atheros
firmware-misc-nonfree
EOF

cat > config/package-lists/tahriyne-apps.list.chroot <<'EOF'
# Tahriyne OS — default apps
firefox-esr
EOF

cat > config/package-lists/tahriyne-security.list.chroot <<'EOF'
# Tahriyne OS — security defaults
ufw
unattended-upgrades
apt-listchanges
needrestart
EOF

cat > config/package-lists/tahriyne-base.list.chroot <<'EOF'
# Tahriyne OS — base
locales
console-setup
keyboard-configuration
tzdata
plymouth
plymouth-themes
EOF

# ---------------------------------------------------------------- auto/config
cat > auto/config <<'EOF'
#!/bin/sh
# Tahriyne OS — live-build configuration.
# Every option below was checked against live-build 20230502 (bookworm).
set -e

lb config noauto \
	--mode debian \
	--system live \
	--distribution bookworm \
	--architectures amd64 \
	--binary-images iso-hybrid \
	--archive-areas "main contrib non-free-firmware" \
	--debian-installer live \
	--debian-installer-gui true \
	--image-name "tahriyne-os-1.0-atlas-amd64" \
	--iso-application "Tahriyne OS 1.0 (Atlas)" \
	--iso-preparer "Tahriyne OS build" \
	--iso-publisher "Tahriyne OS" \
	--iso-volume "TAHRIYNE_OS" \
	--bootappend-live "boot=live components quiet splash hostname=tahriyne username=user locales=fr_FR.UTF-8 keyboard-layouts=fr timezone=Africa/Casablanca" \
	--linux-flavours amd64 \
	--linux-packages linux-image \
	--apt-indices false \
	--apt-recommends true \
	--firmware-chroot true \
	--firmware-binary false \
	--memtest none \
	--checksums sha256 \
	--zsync false \
	--updates true \
	--security true \
	"${@}"
EOF
chmod +x auto/config

# ---------------------------------------------------------------- branding hook
cat > config/hooks/live/0050-branding.chroot <<'EOF'
#!/bin/sh
# Tahriyne OS — identity files.
# ID stays "debian" on purpose: apt, security tooling and derivative checks
# look at it, and this image really is Debian bookworm underneath.
set -e

cat > /etc/os-release <<'OSR'
PRETTY_NAME="Tahriyne OS 1.0 (Atlas)"
NAME="Tahriyne OS"
VERSION_ID="1.0"
VERSION="1.0 (Atlas)"
VERSION_CODENAME=bookworm
ID=debian
ID_LIKE=debian
HOME_URL="https://github.com/"
SUPPORT_URL="https://github.com/"
BUG_REPORT_URL="https://github.com/"
DEBIAN_CODENAME=bookworm
OSR

cat > /etc/lsb-release <<'LSB'
DISTRIB_ID=Tahriyne
DISTRIB_RELEASE=1.0
DISTRIB_CODENAME=atlas
DISTRIB_DESCRIPTION="Tahriyne OS 1.0 (Atlas)"
LSB

cat > /etc/issue <<'ISSUE'

   Tahriyne OS 1.0 (Atlas)  ·  \n  \l

ISSUE

cp /etc/issue /etc/issue.net

cat > /etc/motd <<'MOTD'

  Tahriyne OS 1.0 « Atlas »
  Debian bookworm underneath. mises à jour de sécurité automatiques.
  Android : Waydroid (menu Applications, ou « tahriyne-waydroid-init »).

MOTD

echo tahriyne > /etc/hostname
if ! grep -q '^127\.0\.1\.1' /etc/hosts; then
    printf '127.0.1.1\ttahriyne\n' >> /etc/hosts
fi

# Terminal title + prompt colour so the shell matches the theme.
cat > /etc/profile.d/tahriyne-prompt.sh <<'PROMPT'
PS1='\[\e[38;5;141m\]\u@\h\[\e[0m\]:\[\e[38;5;111m\]\w\[\e[0m\]\$ '
PROMPT
chmod 0644 /etc/profile.d/tahriyne-prompt.sh

exit 0
EOF

# ---------------------------------------------------------------- theme hook
cat > config/hooks/live/0100-theme.chroot <<'EOF'
#!/bin/sh
# Tahriyne OS — finish the theme install.
set -e

if [ -d /usr/share/icons/Tahriyne ]; then
    gtk-update-icon-cache -f -t /usr/share/icons/Tahriyne 2>/dev/null || true
fi
fc-cache -f 2>/dev/null || true
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications 2>/dev/null || true
fi

# Plank needs its launchers to point at desktop files that exist.
for f in /etc/skel/.config/plank/dock1/launchers/*.dockitem; do
    [ -e "$f" ] || continue
    target=$(sed -n 's/^Launcher=file:\/\///p' "$f")
    if [ -n "$target" ] && [ ! -e "/$target" ]; then
        echo "warning: plank launcher $f points at missing /$target" >&2
    fi
done

# Session default: XFCE.
update-alternatives --set x-session-manager /usr/bin/xfce4-session >/dev/null 2>&1 || true

exit 0
EOF

# ---------------------------------------------------------------- waydroid hook
cat > config/hooks/live/0200-waydroid.chroot <<'EOF'
#!/bin/sh
# Tahriyne OS — Waydroid (Android apps).
#
# Source: https://repo.waydro.id/ , the archive the Waydroid project itself
# documents. It is NOT a Debian archive: it is a third-party repository run by
# the Waydroid maintainers, signed by a single key. The fingerprint is pinned
# here and the build stops if it does not match.
set -e

KEY_FPR="7CE0331F71E0A238BB1002D70E406D181DCEE19C"
KEYRING=/usr/share/keyrings/waydroid.gpg
SUITE=bookworm

apt-get install -y --no-install-recommends gnupg ca-certificates curl

echo "I: fetching Waydroid archive key"
curl -fsSL --retry 3 -o /tmp/waydroid.gpg https://repo.waydro.id/waydroid.gpg

fpr=$(gpg --show-keys --with-colons /tmp/waydroid.gpg 2>/dev/null | awk -F: '/^fpr:/ {print $10; exit}')
if [ "$fpr" != "$KEY_FPR" ]; then
    echo "E: Waydroid key fingerprint is '$fpr', expected '$KEY_FPR' — refusing to continue" >&2
    exit 1
fi

gpg --dearmor < /tmp/waydroid.gpg > "$KEYRING"
chmod 0644 "$KEYRING"
echo "deb [signed-by=$KEYRING] https://repo.waydro.id/ $SUITE main" \
    > /etc/apt/sources.list.d/waydroid.list

apt-get update
apt-get install -y --no-install-recommends waydroid waydroid-sensors

# binder_linux is a module of the Debian kernel (CONFIG_ANDROID_BINDER_IPC=m).
echo binder_linux > /etc/modules-load.d/waydroid.conf
systemctl enable waydroid-container.service >/dev/null 2>&1 || true

rm -f /tmp/waydroid.gpg
exit 0
EOF

# ---------------------------------------------------------------- security hook
cat > config/hooks/live/0300-security.chroot <<'EOF'
#!/bin/sh
# Tahriyne OS — security defaults.
set -e

# --- firewall: nothing inbound, everything outbound
ufw --force default deny incoming
ufw --force default allow outgoing
ufw --force enable

# --- unattended security upgrades only (not full upgrades)
cat > /etc/apt/apt.conf.d/51tahriyne-periodic <<'CONF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
CONF

cat > /etc/apt/apt.conf.d/52tahriyne-origins <<'CONF'
Unattended-Upgrade::Origins-Pattern {
        "origin=Debian,codename=${distro_codename},label=Debian-Security";
        "origin=Debian,codename=${distro_codename}-security,label=Debian-Security";
};
Unattended-Upgrade::Package-Blacklist {
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
CONF

systemctl enable unattended-upgrades.service >/dev/null 2>&1 || true
systemctl enable apt-daily.timer >/dev/null 2>&1 || true
systemctl enable apt-daily-upgrade.timer >/dev/null 2>&1 || true

# --- mandatory access control
if [ -d /etc/apparmor.d ]; then
    systemctl enable apparmor.service >/dev/null 2>&1 || true
fi

# --- no remote shell service is installed; make that explicit in the docs
#     (openssh-server is deliberately absent from the package lists)

exit 0
EOF

# ---------------------------------------------------------------- cleanup hook
cat > config/hooks/live/0400-cleanup.chroot <<'EOF'
#!/bin/sh
# Tahriyne OS — shrink and de-identify the image.
set -e

apt-get -y autoremove --purge >/dev/null 2>&1 || true
apt-get clean

rm -rf /var/lib/apt/lists/* \
       /var/cache/apt/archives/*.deb \
       /var/cache/apt/*.bin \
       /tmp/* /var/tmp/* 2>/dev/null || true

# fresh identity on every install
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id

find /var/log -type f -exec truncate -s 0 {} + 2>/dev/null || true

exit 0
EOF

chmod +x config/hooks/live/*.chroot

# ---------------------------------------------------------------- iso naming hook
cat > config/hooks/normal/9999-iso-name.binary <<'EOF'
#!/bin/sh
# Tahriyne OS — give the ISO its final name next to the build output.
set -e

cd binary

for f in *.hybrid.iso *.iso; do
    [ -e "$f" ] || continue
    case "$f" in
        tahriyne-os-*) continue ;;
    esac
    mv "$f" "tahriyne-os-1.0-atlas-amd64.iso"
    break
done

exit 0
EOF
chmod +x config/hooks/normal/9999-iso-name.binary

# ---------------------------------------------------------------- local build helper
cat > build.sh <<'EOF'
#!/bin/bash
# Build the Tahriyne OS ISO locally.
# Needs root (live-build chroots), ~12 GB free disk and a working network.
set -euo pipefail
cd "$(dirname "$0")"

if [ "$(id -u)" -ne 0 ]; then
    echo "run as root: sudo ./build.sh" >&2
    exit 1
fi

lb clean --purge || true
lb config
lb build

ls -lh binary/*.iso 2>/dev/null || ls -lh *.iso
sha256sum ./*.iso binary/*.iso 2>/dev/null | sort -u
EOF
chmod +x build.sh

echo "part 2 written"
find config -type f | sort
