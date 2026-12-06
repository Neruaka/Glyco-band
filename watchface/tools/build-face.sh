#!/usr/bin/env bash
# Compiles an EasyFace project into a .face with the Windows command-line compiler, from WSL.
# Usage: build-face.sh <project dir> <out.face> [face id (9 digits)]
# Compiler: $EASYFACE_COMPILER, default /mnt/c/Users/nerua/Documents/Projets-Dev/Easyface/Compiler.exe
# Full compiler output goes to <out.face>.log. Nothing else on the Windows side is touched.
# Compiler command (docs/research/easyface-cli.md): Compiler.exe -b <fprj> <output dir> <name.face> <id>
set -euo pipefail

PROJ="${1:-}"; OUTFACE="${2:-}"; FID="${3:-167210065}"
if [ -z "$PROJ" ] || [ -z "$OUTFACE" ]; then
  echo "usage: build-face.sh <project dir> <out.face> [face id]" >&2; exit 1
fi
COMPILER="${EASYFACE_COMPILER:-/mnt/c/Users/nerua/Documents/Projets-Dev/Easyface/Compiler.exe}"
[ -x "$COMPILER" ] || { echo "error: compiler not found or not executable: $COMPILER" >&2; exit 1; }
FPRJ="$(ls "$PROJ"/*.fprj 2>/dev/null | head -1 || true)"
[ -n "$FPRJ" ] || { echo "error: no .fprj in $PROJ" >&2; exit 1; }
case "$FID" in [0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]) ;; *) echo "error: face id must be 9 digits" >&2; exit 1;; esac

PROJ_ABS="$(cd "$PROJ" && pwd)"
OUT_ABS="$(cd "$(dirname "$OUTFACE")" 2>/dev/null && pwd || { mkdir -p "$(dirname "$OUTFACE")"; cd "$(dirname "$OUTFACE")" && pwd; })"
NAME="$(basename "$OUTFACE")"
LOG="$OUT_ABS/$NAME.log"
FPRJ_WIN="$(wslpath -w "$PROJ_ABS/$(basename "$FPRJ")")"
OUT_WIN="$(wslpath -w "$OUT_ABS")"

echo "compiler: $COMPILER"
echo "project:  $FPRJ_WIN"
echo "output:   $OUT_WIN\\$NAME"
set +e
"$COMPILER" -b "$FPRJ_WIN" "$OUT_WIN" "$NAME" "$FID" >"$LOG" 2>&1
RC=$?
set -e
echo "exit code: $RC (log: $LOG)"
grep -a -E "App found|Rpk packing|No Errors|Errors:|error|Error|warn" "$LOG" | head -20 || true
if [ -f "$OUT_ABS/$NAME" ]; then
  echo "built: $OUT_ABS/$NAME ($(stat -c %s "$OUT_ABS/$NAME") bytes)"
else
  echo "no .face produced (look at the log; the compiler may have written to <project>\\output\\)" >&2
  find "$PROJ_ABS" -name '*.face' 2>/dev/null | head
  exit 2
fi
