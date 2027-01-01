#!/bin/bash
# Build the Tahriyne OS Zellige image.
#   sudo ./build.sh
set -euo pipefail
cd "$(dirname "$0")"

if [ "$(id -u)" -ne 0 ]; then
    echo "run as root: sudo ./build.sh" >&2
    exit 1
fi

echo "building Tahriyne OS Zellige (amd64)"
lb clean --purge || true
lb build

ls -lh ./*.iso 2>/dev/null || true
sha256sum ./*.iso 2>/dev/null || true
