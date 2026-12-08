#!/usr/bin/env bash
# Compiles an EasyFace project into a .face with the Windows command-line compiler, from WSL.
# Usage: build-face.sh <project dir> <out.face> [face id (9 digits)]
# Compiler: the environment variable EASYFACE_COMPILER is required: the WSL path of the
# EasyFace command-line compiler, e.g. /mnt/c/<...>/EasyFace/Compiler.exe
# Full compiler output goes to <out.face>.log. Nothing else on the Windows side is touched.
# The compiler uploads every build with adb (and can run "shell rm" and "reboot") when adb.exe
# sits next to it, so it runs from a temporary copy that has no adb. The install is not modified.
# Compiler command (docs/research/easyface-cli.md): Compiler.exe -b <fprj> <output dir> <name.face> <id>
set -euo pipefail

PROJ="${1:-}"; OUTFACE="${2:-}"; FID="${3:-167210065}"
if [ -z "$PROJ" ] || [ -z "$OUTFACE" ]; then
  echo "usage: build-face.sh <project dir> <out.face> [face id]" >&2; exit 1
fi
if [ -z "${EASYFACE_COMPILER:-}" ]; then
  echo "error: set EASYFACE_COMPILER to the WSL path of the EasyFace Compiler.exe, for example:" >&2
  echo "  export EASYFACE_COMPILER=/mnt/c/<folder>/EasyFace/Compiler.exe" >&2
  exit 1
fi
COMPILER="$EASYFACE_COMPILER"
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
SANDBOX="$(mktemp -d "$OUT_ABS/.compiler-XXXXXX")"
trap 'rm -rf "$SANDBOX"' EXIT
# Explicit list: nothing from adb is ever copied.
cp "$COMPILER" "$SANDBOX/Compiler.exe"
SRC_DIR="$(dirname "$COMPILER")"
for f in DeviceInfo.db setting.xml; do
  [ ! -f "$SRC_DIR/$f" ] || cp "$SRC_DIR/$f" "$SANDBOX/$f"
done
chmod +x "$SANDBOX/Compiler.exe"

# Remove any previous output so a stale file can never be taken for a fresh build.
rm -f "$OUT_ABS/$NAME"
set +e
"$SANDBOX/Compiler.exe" -b "$FPRJ_WIN" "$OUT_WIN" "$NAME" "$FID" >"$LOG" 2>&1
RC=$?
set -e
echo "exit code: $RC (log: $LOG)"
grep -a -E "adb|App found|Rpk packing|No Errors|Errors:|rror|warn" "$LOG" | head -20 || true
if [ "$RC" -ne 0 ]; then
  echo "error: the compiler failed (exit code $RC), see $LOG" >&2; exit 2
fi
if grep -a -q -E "Errors: *[1-9]|Unhandled Exception|Rpk packing failed" "$LOG"; then
  echo "error: the compiler reported errors, see $LOG" >&2; exit 2
fi
if grep -a -q "Upload is complete" "$LOG"; then
  echo "error: the compiler uploaded through adb (is adb on the Windows PATH?), see $LOG" >&2; exit 2
fi
if [ ! -f "$OUT_ABS/$NAME" ]; then
  echo "error: no .face produced at $OUT_ABS/$NAME (see $LOG)" >&2; exit 2
fi
echo "built: $OUT_ABS/$NAME ($(stat -c %s "$OUT_ABS/$NAME") bytes)"
