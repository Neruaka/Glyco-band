#!/usr/bin/env bash
# Builds the release artifacts locally into dist/release/ and writes the complete SHA256SUMS.
# Usage: scripts/release-local.sh <version> [--face <compiled Orbit .face>]
#   e.g. scripts/release-local.sh 1.0.0 --face /path/to/GlycoOrbit.face
#
# Artifacts (the band app is not part of releases):
#   glyco-bridge-<v>.apk            signed companion app (needs android/keystore.properties)
#   glyco-band-watchface-<v>.zip    Orbit face sources (scripts/package-watchface.sh)
#   glyco-band-orbit-<v>.face       compiled face, only with --face (EasyFace runs on the
#                                   owner's Windows machine, never on CI)
#   SHA256SUMS                      checksums of all of the above
#
# Signing material is consumed by gradle; this script never reads or prints it.
# The script does not tag and does not publish: it prints the upload command at the end.
set -euo pipefail
cd "$(dirname "$0")/.."

version=""; face=""
while [ $# -gt 0 ]; do
  case "$1" in
    --face) face="${2:?--face needs a path}"; shift 2;;
    -*) echo "unknown option: $1" >&2; exit 2;;
    *) version="${1#v}"; shift;;
  esac
done
[ -n "$version" ] || { echo "usage: release-local.sh <version> [--face <file.face>]" >&2; exit 2; }
if [ -n "$face" ]; then
  [ -s "$face" ] || { echo "face file missing or empty: $face" >&2; exit 2; }
  case "$face" in *.face) ;; *) echo "expected a .face file: $face" >&2; exit 2;; esac
fi

if [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_SDK_ROOT:-}" ] && [ -d "$HOME/Android/Sdk" ]; then
  export ANDROID_HOME="$HOME/Android/Sdk"
fi

./scripts/verify.sh
# Only dist/release is owned by this script; other dist/ subfolders (e.g. dist/faces) are never touched.
rel=dist/release
rm -rf "$rel"
mkdir -p "$rel"

if [ -x android/gradlew ]; then
  ./android/scripts/fetch-xms-sdk.sh
  if [ -f android/keystore.properties ]; then
    (cd android && ./gradlew --no-daemon assembleRelease)
    apk="$(find android -path '*outputs/apk/release/*.apk' | head -n1)"
    [ -n "$apk" ] || { echo "release apk not found" >&2; exit 2; }
    cp "$apk" "$rel/glyco-bridge-${version}.apk"
  else
    echo "skip apk: android/keystore.properties missing" >&2
  fi
fi

if [ -f watchface/src/orbit.lua ]; then
  OUT_DIR="$rel" ./scripts/package-watchface.sh "$version" >/dev/null
fi

[ -z "$face" ] || cp "$face" "$rel/glyco-band-orbit-${version}.face"

shopt -s nullglob
cd "$rel"
files=(*)
[ ${#files[@]} -gt 0 ] || { echo "no artifacts built" >&2; exit 2; }
sha256sum "${files[@]}" > SHA256SUMS
cat SHA256SUMS
cd - >/dev/null

[ -f "$rel/glyco-bridge-${version}.apk" ] || echo "WARNING: no apk in dist/release/" >&2
[ -n "$face" ] || echo "WARNING: no .face in dist/release/ (pass --face)" >&2

cat <<MSG

Next, once the tag v${version} exists and the release was created by the Release workflow
(draft) or by hand, attach everything from this machine; --clobber replaces the
workflow's partial SHA256SUMS with the complete one:

  gh release upload v${version} dist/release/* --clobber
MSG
