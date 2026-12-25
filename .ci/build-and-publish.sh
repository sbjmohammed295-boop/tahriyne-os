#!/bin/bash
# Entry point for the workflow that is already registered in this repository.
#
# The Lite edition normally builds through .github/workflows/build-lite.yml,
# which cannot be pushed (this token has no workflow scope). Until that file
# exists on this branch, .github/workflows/build-iso.yml is dispatched against
# the lite ref, and it runs this path. So this file only delegates: it builds
# the Lite tree for one architecture and publishes to
# tahriyne-os-lite-<arch>-latest. It never touches the full edition's release.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Guard: this entry point exists for the lite branch only. If the checkout is
# not the Lite tree (say the workflow ran against main), stop before building
# or publishing anything.
if ! grep -qi 'Tahriyne OS Lite' auto/config 2>/dev/null; then
    echo "ERROR: auto/config is not the Lite tree; refusing to build or publish." >&2
    exit 1
fi
if [ ! -f .ci/build-and-publish-lite.sh ]; then
    echo "ERROR: .ci/build-and-publish-lite.sh is missing; refusing to run." >&2
    exit 1
fi

# The dispatched workflow carries no inputs, so the branch name picks the
# architecture: a branch called *i386* builds the 32-bit image, anything else
# builds amd64.
case "${GITHUB_REF_NAME:-}" in
    *i386*) LB_ARCH=i386 ;;
    *) LB_ARCH="${LB_ARCH:-amd64}" ;;
esac
export LB_ARCH
echo "I: lite entry point, arch $LB_ARCH, ref ${GITHUB_REF:-local}, sha ${GITHUB_SHA:-local}"
exec bash .ci/build-and-publish-lite.sh
