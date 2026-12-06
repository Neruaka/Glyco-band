#!/usr/bin/env bash
# Idempotent developer tooling setup (no sudo): Android command-line SDK and aiot-toolkit.
set -euo pipefail

ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
CMDLINE_REV="${CMDLINE_REV:-11076708}"
PLATFORM="${ANDROID_PLATFORM:-android-35}"
BUILD_TOOLS="${ANDROID_BUILD_TOOLS:-35.0.0}"
NPM_PREFIX="${NPM_PREFIX:-$HOME/.local}"

log() { printf '[setup] %s\n' "$*"; }
need() { command -v "$1" >/dev/null || { echo "missing required tool: $1" >&2; exit 2; }; }

for t in java curl unzip node npm lua5.4; do need "$t"; done

SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
if [ ! -x "$SDKM" ]; then
  log "installing Android cmdline-tools ($CMDLINE_REV)"
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  curl -fsSL -o "$tmp/cmdline.zip" "https://dl.google.com/android/repository/commandlinetools-linux-${CMDLINE_REV}_latest.zip"
  unzip -q "$tmp/cmdline.zip" -d "$tmp"
  mkdir -p "$ANDROID_HOME/cmdline-tools"
  rm -rf "$ANDROID_HOME/cmdline-tools/latest"
  mv "$tmp/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"
fi

export ANDROID_HOME ANDROID_SDK_ROOT="$ANDROID_HOME"
log "accepting licenses"
yes | "$SDKM" --licenses >/dev/null 2>&1 || true
log "installing platform-tools, $PLATFORM, build-tools $BUILD_TOOLS"
"$SDKM" --install "platform-tools" "platforms;$PLATFORM" "build-tools;$BUILD_TOOLS" >/dev/null

if ! command -v aiot >/dev/null; then
  log "installing aiot-toolkit into $NPM_PREFIX"
  npm install -g --prefix "$NPM_PREFIX" aiot-toolkit@2.0.5
fi

log "versions"
java -version 2>&1 | head -1
lua5.4 -v
node -v
"$SDKM" --version | sed 's/^/sdkmanager /'
ls "$ANDROID_HOME/platforms" "$ANDROID_HOME/build-tools"
if command -v aiot >/dev/null || [ -x "$NPM_PREFIX/bin/aiot" ]; then
  log "aiot: $(command -v aiot || echo "$NPM_PREFIX/bin/aiot")"
else
  echo "aiot not found after install" >&2; exit 2
fi
log "add to your shell profile: export ANDROID_HOME=$ANDROID_HOME; export PATH=\$PATH:$NPM_PREFIX/bin"
