#!/usr/bin/env bash
# Builds release artifacts locally into dist/ and writes SHA256SUMS.
# Usage: scripts/release-local.sh <version>     e.g. 0.1.0-alpha.1
# Signing material is consumed by gradle and aiot; this script never reads or prints it.
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:?usage: release-local.sh <version>}"
version="${version#v}"
if [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_SDK_ROOT:-}" ] && [ -d "$HOME/Android/Sdk" ]; then
  export ANDROID_HOME="$HOME/Android/Sdk"
fi
export PATH="$PATH:$HOME/.local/bin"

./scripts/verify.sh
rm -rf dist
mkdir -p dist

if [ -x android/gradlew ]; then
  ./android/scripts/fetch-xms-sdk.sh
  if [ -f android/keystore.properties ]; then
    (cd android && ./gradlew --no-daemon assembleRelease)
    apk="$(find android -path '*outputs/apk/release/*.apk' | head -n1)"
    cp "$apk" "dist/glyco-band-${version}.apk"
  else
    echo "skip apk: android/keystore.properties missing" >&2
  fi
fi

if [ -f band-app/package.json ]; then
  if [ -d band-app/sign/release ]; then
    (cd band-app && npm ci && aiot release)
    rpk="$(find band-app/dist -name '*.rpk' | head -n1)"
    cp "$rpk" "dist/glyco-band-${version}.rpk"
  else
    echo "skip rpk: band-app/sign/release missing" >&2
  fi
fi

if [ -f watchface/src/orbit.lua ]; then
  ./scripts/package-watchface.sh "$version" >/dev/null
fi

shopt -s nullglob
cd dist
files=(*)
[ ${#files[@]} -gt 0 ] || { echo "no artifacts built" >&2; exit 2; }
sha256sum "${files[@]}" > SHA256SUMS
cat SHA256SUMS
