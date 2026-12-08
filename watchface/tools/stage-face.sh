#!/usr/bin/env bash
# Assembles the EasyFace project of the spike watchface into dist/watchface-spike/.
# Usage: watchface/tools/stage-face.sh [--face=spike|orbit|probe4|probe5] [--rpk-at=app|root|both] <path/to/release.rpk> [package] [versionName] [versionCode]
# --face=orbit stages the v1 face (dist/watchface-orbit/GlycoOrbit/); the rpk is then
#   optional (without it, no _rpk/ folder). Default is the spike face (rpk required).
# --rpk-at: where the _rpk/ folder goes in the project. The EasyFace layout is
#   undocumented (hypothesis): "app" = app/_rpk/ (default, judged most likely),
#   "root" = _rpk/ next to the .fprj, "both" = stage both to test each in turn.
# Without the optional arguments, package/versionName/versionCode are read from
# the manifest inside the rpk (the rpk is a zip with manifest.json).
# The rpk is copied into the staged folder only; it is never committed (dist/ is ignored).
set -euo pipefail
cd "$(dirname "$0")/../.."

RPK_AT="app"
FACE="spike"
ARGS=()
for a in "$@"; do
  case "$a" in
    --rpk-at=app|--rpk-at=root|--rpk-at=both) RPK_AT="${a#--rpk-at=}";;
    --face=spike|--face=orbit|--face=probe4|--face=probe5) FACE="${a#--face=}";;
    --face=*) echo "bad --face value (spike|orbit|probe4|probe5)" >&2; exit 1;;
    --rpk-at=*) echo "bad --rpk-at value (app|root|both)" >&2; exit 1;;
    *) ARGS+=("$a");;
  esac
done
set -- "${ARGS[@]}"

RPK="${1:-}"
if [ -z "$RPK" ] && [ "$FACE" = "spike" ]; then
  echo "usage: stage-face.sh [--face=spike|orbit] <rpk> [package] [versionName] [versionCode]" >&2; exit 1
fi
[ -z "$RPK" ] || [ -f "$RPK" ] || { echo "rpk not found: $RPK" >&2; exit 1; }

PKG="${2:-}"; VNAME="${3:-}"; VCODE="${4:-}"
if [ -n "$RPK" ] && { [ -z "$PKG" ] || [ -z "$VNAME" ] || [ -z "$VCODE" ]; }; then
  MANIFEST="$(unzip -p "$RPK" manifest.json 2>/dev/null || true)"
  [ -n "$MANIFEST" ] || { echo "no manifest.json in rpk: pass package, versionName, versionCode" >&2; exit 1; }
  PKG="${PKG:-$(jq -r .package <<<"$MANIFEST")}"
  VNAME="${VNAME:-$(jq -r .versionName <<<"$MANIFEST")}"
  VCODE="${VCODE:-$(jq -r .versionCode <<<"$MANIFEST")}"
fi
[ -z "$RPK" ] || case "$VCODE" in ''|*[!0-9]*) echo "versionCode must be numeric: $VCODE" >&2; exit 1;; esac

NAME="Glyco$(tr a-z A-Z <<<"${FACE:0:1}")${FACE:1}"
OUT="dist/watchface-$FACE/$NAME"
rm -rf "dist/watchface-$FACE"
mkdir -p "$OUT/app/lua" "$OUT/images" "$OUT/output" # the compiler writes <name>.info into output/

# Orbit only: native EasyFace tap zone over the sleep column, opening the band's sleep page
# (docs/research/watchface-tap-action.md). It must come after the Lua widget.
TAP_WIDGETS=""
if [ "$FACE" = "orbit" ]; then
  TAP_WIDGETS=$'\n        <Widget Shape="30" Name="btn_[sleep]_RGBA" X="120" Y="398" Width="96" Height="72" Alpha="255" Visible_Src="0" Bitmap="btn_sleep.png" />'
  cp watchface/tools/btn_sleep.png "$OUT/images/btn_sleep.png"
fi

# Project file: same structure as the MiBand9Pro samples (DeviceType 367, Lua widget Shape 34).
cat > "$OUT/$NAME.fprj" <<FPRJ
<?xml version="1.0" encoding="utf-16" ?>
<FaceProject DeviceType="367">
    <Screen Title="Glyco $FACE" Bitmap="preview.png">
        <Widget Shape="34" Name="app_lua%2Fmain.lua" X="0" Y="0" Width="336" Height="480" Alpha="0" Visible_Src="0" />${TAP_WIDGETS}
    </Screen>
</FaceProject>
FPRJ

if [ "$FACE" = "probe5" ]; then
  cp watchface/src/probe5.lua "$OUT/app/lua/main.lua"
  cp watchface/src/probe.lua "$OUT/app/lua/"
elif [ "$FACE" = "probe4" ]; then
  cp watchface/src/probe4.lua "$OUT/app/lua/main.lua"
  cp watchface/src/weather.lua "$OUT/app/lua/"
elif [ "$FACE" = "orbit" ]; then
  cp watchface/src/orbit.lua "$OUT/app/lua/main.lua"
  cp watchface/src/glyco.lua watchface/src/layout.lua watchface/src/weather.lua "$OUT/app/lua/"
  # Images are loaded as SCRIPT_PATH .. "<name>.png": same folder as main.lua.
  cp watchface/assets/*.png "$OUT/app/lua/"
else
  cp watchface/src/main.lua watchface/src/glyco.lua watchface/src/probe.lua "$OUT/app/lua/"
fi
cp watchface/tools/preview.png "$OUT/images/preview.png"

RPK_NAME="$(basename "${RPK:-none}")"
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
if [ -n "$RPK" ]; then
[ "$RPK_AT" = "app" ] || [ "$RPK_AT" = "both" ] && stage_rpk "$OUT/app/_rpk"
[ "$RPK_AT" = "root" ] || [ "$RPK_AT" = "both" ] && stage_rpk "$OUT/_rpk"
fi

echo "staged: $OUT"
echo "rpk-at: $RPK_AT"
echo "rpk: $RPK_NAME package=$PKG versionName=$VNAME versionCode=$VCODE"
echo
echo "Compile on Windows (EasyFace >= 4.50), paths to adapt (hypothesis, see docs/research/easyface-cli.md):"
echo '  Compiler.exe -b "<...>\\'"$NAME"'\\'"$NAME"'.fprj" output '"$NAME"'.face 123456789'
