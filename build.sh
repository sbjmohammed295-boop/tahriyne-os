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
