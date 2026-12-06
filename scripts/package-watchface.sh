#!/usr/bin/env bash
# Zips watchface/ into dist/glyco-band-watchface-<version>.zip.
# Output folder: $OUT_DIR (default dist).
# Usage: scripts/package-watchface.sh [version]   (default: latest tag or "dev")
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:-$(git describe --tags --abbrev=0 2>/dev/null || echo dev)}"
version="${version#v}"
[ -d watchface ] || { echo "watchface/ not found" >&2; exit 2; }
command -v python3 >/dev/null || { echo "python3 not found" >&2; exit 2; }
# Only the Orbit face is packaged (orbit.lua becomes main.lua). The probe face
# (main.lua, probe.lua) never ships. Without orbit.lua nothing is produced.
if ! git ls-files --error-unmatch watchface/src/orbit.lua >/dev/null 2>&1; then
  echo "no watchface ready (watchface/src/orbit.lua not tracked): nothing packaged" >&2
  exit 0
fi
outdir="${OUT_DIR:-dist}"
mkdir -p "$outdir"
out="$outdir/glyco-band-watchface-${version}.zip"
rm -f "$out"
python3 -I -c '
import subprocess, sys, zipfile
out = sys.argv[1]
tracked = subprocess.check_output(["git", "ls-files", "-z", "watchface"]).decode().split("\0")
skip_src = {"watchface/src/main.lua", "watchface/src/probe.lua"}
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for n in sorted(t for t in tracked if t):
        if n in skip_src or n == "watchface/src/orbit.lua":
            continue
        if n.startswith(("watchface/tests/", "watchface/tools/", "watchface/assets/src/")):
            continue
        if n.startswith("watchface/src/") and n.endswith(".lua"):
            z.write(n, "src/" + n[len("watchface/src/"):])
        elif n.startswith("watchface/assets/"):
            z.write(n, n[len("watchface/"):])
    z.write("watchface/src/orbit.lua", "src/main.lua")
' "$out"
echo "$out"
