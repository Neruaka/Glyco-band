#!/usr/bin/env bash
# Downloads the official XMS wearable SDK AAR from Xiaomi's interconnect demo
# package and places it in app/libs/. The AAR has no redistribution license,
# so it is never committed (see android/.gitignore).
set -euo pipefail

URL="https://cdn.cnbj3-fusion.fds.api.mi-img.com/quickapp-vela/interconnect_dev_test_demo.zip"
ZIP_SHA256="8e3d74eebda558e2bef45e32f0965c5b77ef939a06cdc55136929f9427a95ca7"
AAR_NAME="xms-wearable-lib_1.4_release.aar"
AAR_SHA256="9c40fd1c5409bb948523d503af71e2978ae522c35636afe7d64f474c0f6bc195"

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="$here/app/libs"
mkdir -p "$dest"

if [ -f "$dest/$AAR_NAME" ] && echo "$AAR_SHA256  $dest/$AAR_NAME" | sha256sum -c --status -; then
  echo "SDK already present and verified: $dest/$AAR_NAME"
  exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "Downloading $URL"
curl -fsSL -o "$tmp/demo.zip" "$URL"
echo "$ZIP_SHA256  $tmp/demo.zip" | sha256sum -c --status - \
  || { echo "error: demo zip checksum mismatch" >&2; exit 1; }

unzip -q -j "$tmp/demo.zip" "interconnect_dev_test_demo/libs/$AAR_NAME" -d "$tmp"
echo "$AAR_SHA256  $tmp/$AAR_NAME" | sha256sum -c --status - \
  || { echo "error: AAR checksum mismatch" >&2; exit 1; }

mv "$tmp/$AAR_NAME" "$dest/$AAR_NAME"
echo "Installed $dest/$AAR_NAME"
