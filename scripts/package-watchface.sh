#!/usr/bin/env bash
# Zips watchface/ into dist/glyco-band-watchface-<version>.zip.
# Usage: scripts/package-watchface.sh [version]   (default: latest tag or "dev")
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:-$(git describe --tags --abbrev=0 2>/dev/null || echo dev)}"
version="${version#v}"
[ -d watchface ] || { echo "watchface/ not found" >&2; exit 2; }
command -v python3 >/dev/null || { echo "python3 not found" >&2; exit 2; }
mkdir -p dist
out="dist/glyco-band-watchface-${version}.zip"
rm -f "$out"
git ls-files -z watchface | grep -zv '^watchface/tests/' | python3 -I -c '
import sys, zipfile
out = sys.argv[1]
names = [n for n in sys.stdin.buffer.read().decode().split("\0") if n]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for n in sorted(names):
        z.write(n)
' "$out"
echo "$out"
