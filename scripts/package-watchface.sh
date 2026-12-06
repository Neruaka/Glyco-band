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
# Only the Orbit face is packaged (orbit.lua becomes main.lua), from an explicit
# whitelist; the probe faces never ship. Without orbit.lua nothing is produced.
if ! git ls-files --error-unmatch watchface/src/orbit.lua >/dev/null 2>&1; then
  echo "no watchface ready (watchface/src/orbit.lua not tracked): nothing packaged" >&2
  exit 0
fi
outdir="${OUT_DIR:-dist}"
mkdir -p "$outdir"
out="$outdir/glyco-band-watchface-${version}.zip"
rm -f "$out"
python3 -I -c '
import re, subprocess, sys, zipfile
out = sys.argv[1]
tracked = set(t for t in subprocess.check_output(["git", "ls-files", "-z", "watchface"]).decode().split("\0") if t)
# Explicit whitelist: nothing else ever ships (no probe faces, tests or tools).
LUA = ["glyco", "layout", "weather"]      # modules shipped next to the entry point
BUILTIN = {"lvgl", "dataman"}             # provided by the band runtime
ASSET = re.compile(r"^watchface/assets/(arrow|icon|ring)_[a-z0-9_]+\.png$")
entry = "watchface/src/orbit.lua"
required = set(re.findall(r"require\(\s*[\"\x27]([\w.]+)[\"\x27]\s*\)", open(entry).read()))
unknown = required - BUILTIN - set(LUA)
if unknown:
    sys.exit("orbit.lua requires modules not in the whitelist: " + ", ".join(sorted(unknown)))
for m in LUA:
    if "watchface/src/%s.lua" % m not in tracked:
        sys.exit("whitelisted module is not tracked: %s.lua" % m)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    z.write(entry, "src/main.lua")
    for m in LUA:
        z.write("watchface/src/%s.lua" % m, "src/%s.lua" % m)
    for n in sorted(tracked):
        if ASSET.match(n):
            z.write(n, n[len("watchface/"):])
' "$out"
echo "$out"
