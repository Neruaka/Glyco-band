#!/usr/bin/env bash
# Builds the zip accepted by the Mi Fitness mod "Local watchface uploader" from a compiled .face.
# Usage: make-mwz.sh [--preview preview.png] <file.face> [out.zip]
# Default output: ~/glyco-band/dist/upload/<name>.zip
# Layout (docs/research/face-upload.md): preview/, resources/manifest.xml, uidmap.map, face.bin.
set -euo pipefail

PREVIEW=""
ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --preview) PREVIEW="${2:?--preview needs a file}"; shift 2;;
    -h|--help) sed -n 2,5p "$0"; exit 0;;
    *) ARGS+=("$1"); shift;;
  esac
done
set -- "${ARGS[@]+"${ARGS[@]}"}"

FACE="${1:-}"
if [ -z "$FACE" ]; then
  echo "usage: make-mwz.sh [--preview preview.png] <file.face> [out.zip]" >&2; exit 1
fi
[ -f "$FACE" ] || { echo "error: file not found: $FACE" >&2; exit 1; }
[ -z "$PREVIEW" ] || [ -f "$PREVIEW" ] || { echo "error: preview not found: $PREVIEW" >&2; exit 1; }
command -v python3 >/dev/null || { echo "error: python3 is required" >&2; exit 1; }

# A compiled face starts with the bytes 5A A5.
MAGIC="$(head -c 2 "$FACE" | od -An -tx1 | tr -d ' \n')"
if [ "$MAGIC" != "5aa5" ]; then
  echo "error: $FACE does not look like a compiled face (expected header 5A A5, got '$MAGIC')." >&2
  echo "Use the .face produced by EasyFace, not the .fprj or the .info file." >&2
  exit 1
fi

NAME="$(basename "$FACE")"; NAME="${NAME%.face}"
OUT="${2:-$HOME/glyco-band/dist/upload/$NAME.zip}"
mkdir -p "$(dirname "$OUT")"
rm -f "$OUT"

python3 -I - "$FACE" "$OUT" "$NAME" "$PREVIEW" <<'PY'
import sys, zipfile
face, out, name, preview = sys.argv[1:5]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("preview/", b"")
    if preview:
        z.write(preview, "preview/preview.png")
    z.writestr("resources/", b"")
    z.writestr("resources/manifest.xml", '<?xml version="1.0" encoding="utf-8"?>\n<watchface name="%s"/>\n' % name)
    z.writestr("uidmap.map", b"")
    z.write(face, "face.bin")
PY

echo "created: $OUT"
python3 -I "$(dirname "$0")/check-mwz.py" "$OUT"
