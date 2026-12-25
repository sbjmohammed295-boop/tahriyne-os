#!/bin/bash
# Build one Tahriyne OS Lite ISO on a GitHub runner and publish it as a release.
#
#   LB_ARCH=amd64  (default)  for 2-8 GB machines
#   LB_ARCH=i386              for old 32-bit machines
#
# Derived from the full edition's script on purpose: the live-build pinning,
# the disk freeing and the publishing logic are the same code.
#
# Everything lives here so the workflow file itself stays a dozen lines: the
# workflow file has to be pasted by hand once (the token cannot push workflow
# files), a plain script can be pushed normally.
#
# Needs: root via sudo, ~12 GB free disk, network, and GH_TOKEN with
# contents:write (the workflow passes secrets.GITHUB_TOKEN).
#
# What it does:
#   1. frees the disk space the runner image wastes
#   2. installs live-build and the ISO toolchain
#   3. builds tahriyne-theme_1.0_all.deb from this tree
#   4. runs ./build.sh (live-build: bookworm chroot, squashfs, hybrid ISO)
#   5. checksums the image, splits it at 1900 MB for the 2 GiB asset limit
#   6. publishes image parts + SHA256SUMS + theme .deb to a GitHub release
#
# Release target: the rolling tag `tahriyne-os-latest`, replaced on every run.
# If it is ever run from a v* tag, it publishes to that tag instead.
set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$REPO_ROOT"
shopt -s nullglob

LB_ARCH="${LB_ARCH:-amd64}"
case "$LB_ARCH" in
    amd64|i386) ;;
    *) echo "LB_ARCH must be amd64 or i386" >&2; exit 1 ;;
esac
export LB_ARCH
TAG_DEFAULT="tahriyne-os-lite-${LB_ARCH}-latest"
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
# The runner is Ubuntu, and its own live-build is a different generation with
# different options: 3.0~a57 rejected --image-name and --updates on the first
# real run. auto/config is written against Debian bookworm's 20230502, so that
# package is installed from deb.debian.org and the version is asserted before
# anything is built.
say "installing the ISO toolchain"
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a
APT_OPTS=(-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
sudo -E apt-get "${APT_OPTS[@]}" update
sudo -E apt-get "${APT_OPTS[@]}" install --no-install-recommends \
    debootstrap xorriso squashfs-tools \
    isolinux syslinux-common syslinux-efi syslinux \
    grub-pc-bin grub-efi-amd64-bin mtools dosfstools rsync cpio zstd \
    fakeroot ca-certificates curl xz-utils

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
# debian-archive-keyring matters: debootstrap verifies the bookworm Release
# with it, and an Ubuntu runner does not ship it.
sudo dpkg -i ./live-build_*_all.deb ./debian-archive-keyring_*_all.deb \
    || sudo -E apt-get "${APT_OPTS[@]}" -f install

LB_GOT=$(lb --version 2>&1 | head -1)
echo "lb --version: $LB_GOT"
case "$LB_GOT" in
    *20230502*) ;;
    *)
        echo "ERROR: live-build is '$LB_GOT' but auto/config needs Debian bookworm's 20230502." >&2
        echo "       The runner's own live-build does not understand --image-name / --updates." >&2
        exit 1
        ;;
esac

# Lite ships no separate theme package: the theme is in the image.
THEME_DEB=""

# ---------------------------------------------------------------- 4. ISO
say "building the $LB_ARCH ISO (this is the long part, 30-50 min)"
sudo LB_ARCH="$LB_ARCH" ./build.sh 2>&1 | tee /tmp/lb-build.log

CANDIDATES=(./*.iso binary/*.iso)
ISO="${CANDIDATES[0]:-}"
if [ -z "$ISO" ]; then
    echo "no ISO produced" >&2
    exit 1
fi
cp "$ISO" ./tahriyne-os.iso

# ---------------------------------------------------------------- 5. checksum + split
say "checksumming and splitting"
SPLIT=0
if [ "$(stat -c %s tahriyne-os.iso)" -gt 2000000000 ]; then
    split -b "$SPLIT_BYTES" -d -a 1 tahriyne-os.iso tahriyne-os.iso.part
    SPLIT=1
fi
SUM_TARGETS=(tahriyne-os.iso tahriyne-os.iso.part*)
sha256sum "${SUM_TARGETS[@]}" | tee SHA256SUMS

PARTS=0
if [ "$SPLIT" = "1" ]; then
    PARTS=$(ls tahriyne-os.iso.part* | wc -l)
fi
{
    echo "### $LB_ARCH: $(du -h tahriyne-os.iso | cut -f1) ISO, ${PARTS} part(s)"
    echo '```'
    cat SHA256SUMS
    echo '```'
} >> "$SUMMARY"

# filesystem inspection, so the log shows the image is what we think it is
file tahriyne-os.iso || true
xorriso -indev tahriyne-os.iso -report_el_torito plain 2>&1 | head -20 || true
isoinfo -i tahriyne-os.iso -f 2>/dev/null | grep -E 'live/(vmlinuz|initrd)' || true

# ---------------------------------------------------------------- 6. publish
say "publishing"
if [ -z "${GH_TOKEN:-}" ]; then
    echo "GH_TOKEN is not set; the image is built but not published" >&2
    exit 1
fi
if [[ "${GITHUB_REF:-}" == refs/tags/v* ]]; then
    TAG="${GITHUB_REF_NAME}"
    TITLE="Tahriyne OS ${GITHUB_REF_NAME}"
    ROLLING=0
else
    TAG="$TAG_DEFAULT"
    TITLE="Tahriyne OS Lite ${LB_ARCH} — dernière compilation ($(date -u '+%Y-%m-%d %H:%M UTC'))"
    ROLLING=1
fi

ASSETS=(SHA256SUMS)
if [ -n "$THEME_DEB" ]; then
    ASSETS+=("$THEME_DEB")
fi
if [ "$SPLIT" = "1" ]; then
    ASSETS+=(tahriyne-os.iso.part*)
else
    ASSETS+=(tahriyne-os.iso)
fi

# A rolling release is replaced wholesale, so an older build with more parts
# cannot leave stale parts beside the new one.
if [ "$ROLLING" = "1" ]; then
    gh release delete "$TAG" --yes --cleanup-tag >/dev/null 2>&1 || true
fi

cat > /tmp/release-notes.md <<NOTES
Tahriyne OS Lite (${LB_ARCH}) — Debian bookworm live image, LXQt desktop,
for older machines. The full XFCE edition is a separate release.

Built automatically from \`${GITHUB_SHA:-local}\` on $(date -u '+%Y-%m-%d %H:%M UTC').
What is inside: \`README.md\` in the repository.

Verify, then flash to a USB stick (8 GB or more):

    sha256sum -c SHA256SUMS
    sudo dd if=tahriyne-os.iso of=/dev/sdX bs=4M status=progress oflag=sync

If the image was published in parts (\`tahriyne-os.iso.part0\`, \`.part1\`, …),
reassemble it first:

    cat tahriyne-os.iso.part* > tahriyne-os.iso
    sha256sum -c SHA256SUMS

Or open the ISO in balenaEtcher / Rufus (DD mode). Writing to a stick erases it.
NOTES

CREATE_ARGS=(--title "$TITLE" --notes-file /tmp/release-notes.md)
if [ "$ROLLING" = "1" ]; then
    CREATE_ARGS+=(--prerelease)
fi

gh release create "$TAG" "${CREATE_ARGS[@]}" || true
gh release upload "$TAG" "${ASSETS[@]}" --clobber

{
    echo "### Published"
    echo "- release: $TAG"
    echo "- assets: ${ASSETS[*]}"
    gh release view "$TAG" --json url -q .url || true
} >> "$SUMMARY"

say "done"
