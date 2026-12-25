#!/bin/bash
# Build one Tahriyne OS Lite image.
#   sudo LB_ARCH=amd64 ./build.sh
#   sudo LB_ARCH=i386  ./build.sh
set -euo pipefail
cd "$(dirname "$0")"
export LB_ARCH="${LB_ARCH:-amd64}"

if [ "$(id -u)" -ne 0 ]; then
    echo "run as root: sudo LB_ARCH=$LB_ARCH ./build.sh" >&2
    exit 1
fi

echo "building Tahriyne OS Lite for $LB_ARCH"
lb clean --purge || true
lb build

ls -lh ./*.iso 2>/dev/null || true
sha256sum ./*.iso 2>/dev/null || true
