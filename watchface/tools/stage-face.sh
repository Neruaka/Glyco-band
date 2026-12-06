#!/usr/bin/env bash
# Assembles the EasyFace project of the spike watchface into dist/watchface-spike/.
# Usage: watchface/tools/stage-face.sh [--rpk-at=app|root|both] <path/to/release.rpk> [package] [versionName] [versionCode]
# --rpk-at: where the _rpk/ folder goes in the project. The EasyFace layout is
#   undocumented (hypothesis): "app" = app/_rpk/ (default, judged most likely),
#   "root" = _rpk/ next to the .fprj, "both" = stage both to test each in turn.
# Without the optional arguments, package/versionName/versionCode are read from
# the manifest inside the rpk (the rpk is a zip with manifest.json).
# The rpk is copied into the staged folder only; it is never committed (dist/ is ignored).
set -euo pipefail
cd "$(dirname "$0")/../.."

RPK_AT="app"
ARGS=()
for a in "$@"; do
  case "$a" in
    --rpk-at=app|--rpk-at=root|--rpk-at=both) RPK_AT="${a#--rpk-at=}";;
    --rpk-at=*) echo "bad --rpk-at value (app|root|both)" >&2; exit 1;;
    *) ARGS+=("$a");;
  esac
done
set -- "${ARGS[@]}"

RPK="${1:?usage: stage-face.sh <rpk> [package] [versionName] [versionCode]}"
[ -f "$RPK" ] || { echo "rpk not found: $RPK" >&2; exit 1; }

PKG="${2:-}"; VNAME="${3:-}"; VCODE="${4:-}"
if [ -z "$PKG" ] || [ -z "$VNAME" ] || [ -z "$VCODE" ]; then
  MANIFEST="$(unzip -p "$RPK" manifest.json 2>/dev/null || true)"
  [ -n "$MANIFEST" ] || { echo "no manifest.json in rpk: pass package, versionName, versionCode" >&2; exit 1; }
  PKG="${PKG:-$(jq -r .package <<<"$MANIFEST")}"
  VNAME="${VNAME:-$(jq -r .versionName <<<"$MANIFEST")}"
  VCODE="${VCODE:-$(jq -r .versionCode <<<"$MANIFEST")}"
fi
case "$VCODE" in ''|*[!0-9]*) echo "versionCode must be numeric: $VCODE" >&2; exit 1;; esac

NAME="GlycoSpike"
OUT="dist/watchface-spike/$NAME"
rm -rf "dist/watchface-spike"
mkdir -p "$OUT/app/lua" "$OUT/images"

# Project file: same structure as the MiBand9Pro samples (DeviceType 367, Lua widget Shape 34).
cat > "$OUT/$NAME.fprj" <<FPRJ
<?xml version="1.0" encoding="utf-16" ?>
<FaceProject DeviceType="367">
    <Screen Title="Glyco Spike" Bitmap="preview.png">
        <Widget Shape="34" Name="app_lua%2Fmain.lua" X="0" Y="0" Width="336" Height="480" Alpha="0" Visible_Src="0" />
    </Screen>
</FaceProject>
FPRJ

cp watchface/src/main.lua watchface/src/glyco.lua watchface/src/probe.lua "$OUT/app/lua/"
cp watchface/tools/preview.png "$OUT/images/preview.png"

RPK_NAME="$(basename "$RPK")"
stage_rpk() { # $1 = target folder
  mkdir -p "$1"
  cp "$RPK" "$1/$RPK_NAME"
  cat > "$1/rpk_info.json" <<JSON
{
  "fileName": "$RPK_NAME",
  "package": "$PKG",
  "versionName": "$VNAME",
  "versionCode": $VCODE
}
JSON
}
[ "$RPK_AT" = "app" ] || [ "$RPK_AT" = "both" ] && stage_rpk "$OUT/app/_rpk"
[ "$RPK_AT" = "root" ] || [ "$RPK_AT" = "both" ] && stage_rpk "$OUT/_rpk"

echo "staged: $OUT"
echo "rpk-at: $RPK_AT"
echo "rpk: $RPK_NAME package=$PKG versionName=$VNAME versionCode=$VCODE"
echo
echo "Compile on Windows (EasyFace >= 4.50), paths to adapt (hypothesis, see docs/research/easyface-cli.md):"
echo '  Compiler.exe -b "<...>\\'"$NAME"'\\'"$NAME"'.fprj" output '"$NAME"'.face 123456789'
