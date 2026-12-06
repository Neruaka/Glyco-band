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
python3 -I - "$out" <<'PY'
import os, sys, zipfile
out = sys.argv[1]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for root, dirs, files in os.walk("watchface"):
        dirs[:] = sorted(d for d in dirs if d != "tests")
        for f in sorted(files):
            if f != ".DS_Store":
                z.write(os.path.join(root, f))
PY
echo "$out"
