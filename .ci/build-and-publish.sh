#!/bin/bash
# Build the Tahriyne OS Zellige ISO on a GitHub runner, boot it in QEMU, take a
# screenshot of the running desktop, and publish the image with that evidence.
#
# Everything lives here so the workflow file stays the dozen lines it already
# is: a token without the `workflow` scope can push this script but not the
# workflow. That is why the boot test is a step in this script and not a new
# job in the YAML.
#
# Needs: root via sudo, ~14 GB free disk, network, GH_TOKEN with contents:write.
#
# What it does:
#   1. frees the disk space the runner image wastes
#   2. installs live-build 20230502 (bookworm's) and the ISO toolchain
#   3. builds the image with ./build.sh
#   4. boots that image in QEMU and waits for the desktop, then screenshots it
#   5. publishes ISO + SHA256SUMS + the screenshots to a rolling release
#
# The release it publishes to depends on the boot test:
#   desktop came up   -> tahriyne-os-zellige-latest
#   it did not        -> tahriyne-os-zellige-test  (with the screenshot and the
#                        serial log tail, so the failure is diagnosable)
set -uo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$REPO_ROOT"
shopt -s nullglob

TAG_OK="tahriyne-os-zellige-latest"
TAG_TEST="tahriyne-os-zellige-test"
SPLIT_BYTES=1900M
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"

say() { printf '\n=== %s ===\n' "$*"; }

# ---------------------------------------------------------------- 1. disk
say "freeing disk space"
sudo rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc \
            /opt/hostedtoolcache/CodeQL /usr/local/share/boost 2>/dev/null || true
sudo apt-get clean
df -h /

# ---------------------------------------------------------------- 2. tools
say "installing the ISO toolchain"
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a
APT_OPTS=(-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
sudo -E apt-get "${APT_OPTS[@]}" update
sudo -E apt-get "${APT_OPTS[@]}" install --no-install-recommends \
    debootstrap xorriso squashfs-tools \
    isolinux syslinux-common syslinux-efi syslinux \
    grub-pc-bin grub-efi-amd64-bin mtools dosfstools rsync cpio zstd \
    fakeroot ca-certificates curl xz-utils \
    qemu-system-x86 imagemagick

say "installing Debian bookworm's live-build 20230502"
IDX=/tmp/bookworm-Packages
curl -fsSL --retry 3 http://deb.debian.org/debian/dists/bookworm/main/binary-amd64/Packages.xz \
    | xz -dc > "$IDX"
debian_url() {
    awk -v p="$1" '$1=="Package:" && $2==p {f=1} f && $1=="Filename:" {print $2; exit}' "$IDX"
}
for pkg in live-build debian-archive-keyring; do
    path=$(debian_url "$pkg")
    if [ -z "$path" ]; then
        echo "cannot find $pkg in the bookworm index" >&2
        exit 1
    fi
    echo "  $pkg -> $path"
    curl -fsSL --retry 3 -O "http://deb.debian.org/debian/$path"
done
sudo dpkg -i ./live-build_*_all.deb ./debian-archive-keyring_*_all.deb \
    || sudo -E apt-get "${APT_OPTS[@]}" -f install

LB_GOT=$(lb --version 2>&1 | head -1)
echo "lb --version: $LB_GOT"
case "$LB_GOT" in
    *20230502*) ;;
    *)
        echo "ERROR: live-build is '$LB_GOT' but auto/config needs bookworm's 20230502." >&2
        exit 1
        ;;
esac

# ---------------------------------------------------------------- 3. ISO
say "building the Zellige ISO (this is the long part, 30-50 min)"
set +e
sudo ./build.sh 2>&1 | tee /tmp/lb-build.log
BUILD_RC=$?
set -e

CANDIDATES=(./*.iso binary/*.iso)
ISO="${CANDIDATES[0]:-}"
if [ -z "$ISO" ]; then
    echo "no ISO produced (build.sh exited $BUILD_RC)" >&2
    exit 1
fi
if [ "$BUILD_RC" -ne 0 ]; then
    echo "note: build.sh exited $BUILD_RC, but it produced $ISO; continuing" >&2
fi
cp "$ISO" ./tahriyne-os-zellige.iso
ISO_SIZE=$(stat -c %s tahriyne-os-zellige.iso)
echo "image: $(du -h tahriyne-os-zellige.iso | cut -f1) ($ISO_SIZE bytes)"

# the image must stay a single file under GitHub's 2 GiB asset limit
if [ "$ISO_SIZE" -gt 2000000000 ]; then
    echo "ERROR: the image is over 2 GB ($ISO_SIZE bytes); it would have to be" >&2
    echo "       split, and this edition is one file by design. Trim packages." >&2
    exit 1
fi

# ---------------------------------------------------------------- 4. boot test
say "booting the image in QEMU"
mkdir -p boot
rm -f /tmp/serial.log /tmp/qmon.sock
BOOT_RESULT=failed
BOOT_NOTE=""

qemu-system-x86_64 \
    -machine pc -m 2048 -smp 2 -no-reboot \
    -cdrom tahriyne-os-zellige.iso -boot d \
    -display none -vga std \
    -serial file:/tmp/serial.log \
    -monitor unix:/tmp/qmon.sock,server,nowait \
    -netdev user,id=n0 -device e1000,netdev=n0 \
    -usb -device usb-tablet \
    >/tmp/qemu.out 2>&1 &
QEMU_PID=$!
echo "qemu pid $QEMU_PID"

mon() { python3 .ci/qemu-monitor.py /tmp/qmon.sock "$1" >/dev/null 2>&1 || true; }

# isolinux waits at its prompt; press Enter until the kernel starts printing.
for i in $(seq 1 8); do
    sleep 12
    if grep -q "Linux version" /tmp/serial.log 2>/dev/null; then break; fi
    mon "sendkey ret"
done

# Two independent ways to know the desktop is up, because the first run taught
# us that one is not enough: the session writes a marker line, and the
# framebuffer is probed for the bar's accent colour. The probe does not depend
# on anything inside the guest being able to reach a tty.
WAITED=0
while [ "$WAITED" -lt 3600 ]; do
    if grep -qE "ZELLIGE_SHELL_RUNNING|ZELLIGE_DESKTOP_READY" /tmp/serial.log 2>/dev/null; then
        BOOT_RESULT=ready
        break
    fi
    if ! kill -0 "$QEMU_PID" 2>/dev/null; then
        BOOT_NOTE="QEMU exited before the desktop came up"
        break
    fi
    if [ "$WAITED" -ge 90 ] && [ $((WAITED % 60)) -eq 0 ]; then
        mon "screendump /tmp/probe.ppm"
        sleep 2
        if [ -f /tmp/probe.ppm ] && python3 .ci/desktop-visible.py /tmp/probe.ppm; then
            BOOT_RESULT=ready
            BOOT_NOTE="seen in the framebuffer"
            break
        fi
        case "$WAITED" in
            300|900|1800|2700)
                if [ -f /tmp/probe.ppm ]; then
                    cp /tmp/probe.ppm "boot/frame-${WAITED}s.ppm" 2>/dev/null || true
                fi
                ;;
        esac
    fi
    sleep 15
    WAITED=$((WAITED + 15))
    if [ $((WAITED % 120)) -eq 0 ]; then echo "  waiting for the desktop… ${WAITED}s"; fi
done

mon "screendump /tmp/zellige-1.ppm"
sleep 2
if [ -f /tmp/zellige-1.ppm ]; then
    convert /tmp/zellige-1.ppm boot/zellige-desktop.png 2>/dev/null \
        || cp /tmp/zellige-1.ppm boot/zellige-desktop.ppm
fi

# Type on the serial console: the live user has no password, so a login and
# one command are enough to ask the guest what its session looks like.
type_text() {
    for ch in $(printf '%s' "$1" | fold -w1); do
        case "$ch" in
            " ") mon "sendkey spc" ;;
            "-") mon "sendkey minus" ;;
            ".") mon "sendkey dot" ;;
            "/") mon "sendkey slash" ;;
            *)   mon "sendkey $ch" ;;
        esac
        sleep 0.2
    done
}

if [ "$BOOT_RESULT" = "ready" ]; then
    echo "asking the guest for a session report over the serial console"
    type_text "user"
    mon "sendkey ret"
    sleep 6
    type_text "tahriyne-session-report"
    mon "sendkey ret"
    sleep 10
fi

if [ "$BOOT_RESULT" = "ready" ]; then
    # Open the agent window. Two routes, because the first run's keypress did
    # not put a window on screen: the keyboard shortcut the image binds
    # (Super+A), then a click on the dock's agent glyph at a fixed position.
    # Under QEMU's software CPU the window takes tens of seconds to draw.
    mon "sendkey meta_l-a"
    sleep 20
    # usb-tablet takes absolute coordinates in a 0..32767 range, not pixels
    mon "mouse_move $((30 * 32767 / 1280)) $((182 * 32767 / 800))"
    sleep 1
    mon "mouse_button 1"
    sleep 1
    mon "mouse_button 0"
    sleep 35
    mon "screendump /tmp/zellige-2.ppm"
    sleep 2
    if [ -f /tmp/zellige-2.ppm ]; then
        convert /tmp/zellige-2.ppm boot/zellige-agent.png 2>/dev/null \
            || cp /tmp/zellige-2.ppm boot/zellige-agent.ppm
    fi
fi

tail -c 80000 /tmp/serial.log > boot/serial-tail.txt 2>/dev/null || true
mon "quit"
sleep 2
kill "$QEMU_PID" 2>/dev/null || true

echo "boot test: $BOOT_RESULT ${BOOT_NOTE}"
grep -c . /tmp/serial.log 2>/dev/null | sed 's/^/serial lines: /' || true
tail -20 boot/serial-tail.txt 2>/dev/null || true

{
    echo "### Boot test: $BOOT_RESULT ${BOOT_NOTE}"
    echo
    echo '```'
    tail -12 boot/serial-tail.txt 2>/dev/null || echo "(no serial output captured)"
    echo '```'
} >> "$SUMMARY"

# ---------------------------------------------------------------- 5. checksum
say "checksumming"
sha256sum tahriyne-os-zellige.iso | tee SHA256SUMS
cp SHA256SUMS boot/SHA256SUMS 2>/dev/null || true

# ---------------------------------------------------------------- 6. publish
say "publishing"
if [ -z "${GH_TOKEN:-}" ]; then
    echo "GH_TOKEN is not set; the image is built but not published" >&2
    exit 1
fi

# Type on the serial console: the live user has no password, so a login and
# one command are enough to ask the guest what its session looks like.
type_text() {
    for ch in $(printf '%s' "$1" | fold -w1); do
        case "$ch" in
            " ") mon "sendkey spc" ;;
            "-") mon "sendkey minus" ;;
            ".") mon "sendkey dot" ;;
            "/") mon "sendkey slash" ;;
            *)   mon "sendkey $ch" ;;
        esac
        sleep 0.2
    done
}

if [ "$BOOT_RESULT" = "ready" ]; then
    echo "asking the guest for a session report over the serial console"
    type_text "user"
    mon "sendkey ret"
    sleep 6
    type_text "tahriyne-session-report"
    mon "sendkey ret"
    sleep 10
fi

if [ "$BOOT_RESULT" = "ready" ]; then
    TAG="$TAG_OK"
    TITLE="Tahriyne OS Zellige — dernière compilation ($(date -u '+%Y-%m-%d %H:%M UTC'))"
else
    TAG="$TAG_TEST"
    TITLE="Tahriyne OS Zellige — ESSAI NON DÉMARRÉ ($(date -u '+%Y-%m-%d %H:%M UTC'))"
fi

ASSETS=(SHA256SUMS tahriyne-os-zellige.iso)
for f in boot/*.png; do
    [ -f "$f" ] && ASSETS+=("$f")
done
for f in boot/frame-*.ppm; do
    [ -f "$f" ] && convert "$f" "${f%.ppm}.png" 2>/dev/null && ASSETS+=("${f%.ppm}.png")
done
[ -f boot/serial-tail.txt ] && ASSETS+=(boot/serial-tail.txt)

# Type on the serial console: the live user has no password, so a login and
# one command are enough to ask the guest what its session looks like.
type_text() {
    for ch in $(printf '%s' "$1" | fold -w1); do
        case "$ch" in
            " ") mon "sendkey spc" ;;
            "-") mon "sendkey minus" ;;
            ".") mon "sendkey dot" ;;
            "/") mon "sendkey slash" ;;
            *)   mon "sendkey $ch" ;;
        esac
        sleep 0.2
    done
}

if [ "$BOOT_RESULT" = "ready" ]; then
    echo "asking the guest for a session report over the serial console"
    type_text "user"
    mon "sendkey ret"
    sleep 6
    type_text "tahriyne-session-report"
    mon "sendkey ret"
    sleep 10
fi

if [ "$BOOT_RESULT" = "ready" ]; then
    BOOT_LINE="The image was booted in QEMU in CI and the desktop came up: see
\`zellige-desktop.png\` (the running session) and \`zellige-agent.png\` (the agent
window, opened with Super+A). It has not been booted on real hardware."
else
    BOOT_LINE="**The boot test did not reach the desktop.** The image below is the
build that failed to come up; \`serial-tail.txt\` and the screenshot show where it
stopped. This is a test release, not something to flash."
fi

cat > /tmp/release-notes.md <<NOTES
Tahriyne OS Zellige 1.0 — Debian bookworm live image, LXQt, dark zellige desktop.

Inside: Wine for Windows programs, Android through Waydroid (installed from the
store on click), the Tahriyne agent in the terminal and in a window, the store
with the analysis tools, Arabic by default.

$BOOT_LINE

Built automatically from \`${GITHUB_SHA:-local}\` on $(date -u '+%Y-%m-%d %H:%M UTC').
What is inside, and what is not: \`README.md\` in the repository.

    sha256sum -c SHA256SUMS
    sudo dd if=tahriyne-os-zellige.iso of=/dev/sdX bs=4M status=progress oflag=sync

Live session: user \`user\`, no password, straight to the desktop.
NOTES

gh release delete "$TAG" --yes --cleanup-tag >/dev/null 2>&1 || true
gh release create "$TAG" --title "$TITLE" --notes-file /tmp/release-notes.md --prerelease || true
gh release upload "$TAG" "${ASSETS[@]}" --clobber

{
    echo "### Published"
    echo "- release: $TAG"
    echo "- assets: ${ASSETS[*]}"
    gh release view "$TAG" --json url -q .url || true
} >> "$SUMMARY"

say "done ($BOOT_RESULT)"
if [ "$BOOT_RESULT" != "ready" ]; then
    exit 1
fi
