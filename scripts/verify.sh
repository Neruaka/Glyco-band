#!/usr/bin/env bash
# Runs the checks of every module that exists. Exit 0 = all green, exit 2 = failure.
set -uo pipefail
cd "$(dirname "$0")/.."
if [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_SDK_ROOT:-}" ] && [ -d "$HOME/Android/Sdk" ]; then
  export ANDROID_HOME="$HOME/Android/Sdk"
fi
fail=0
say() { printf '\n== %s ==\n' "$1"; }

say "secrets tracked by git"
if git ls-files | grep -Ei '\.(jks|p12|pfx|p8|pem|keystore)$|(^|/)keystore\.properties$'; then
  echo "FAIL: a secret is tracked by git (see above)." >&2; fail=1
else echo "ok"; fi

say "tracked files: no attribution or tool mentions"
# patterns are assembled from fragments so that this file does not match itself
sep='[[:space:]_-]*'
pat="co${sep}auth""ored${sep}by|generated[[:space:]_-]+w""ith|clau""de|anthr""opic|$(printf '\xf0\x9f\xa4\x96')"
hits=$(git ls-files -z | xargs -0 -r grep -IlEi -- "$pat" 2>/dev/null || true)
if [ -n "$hits" ]; then
  echo "$hits" >&2; echo "FAIL: forbidden attribution text in the files above." >&2; fail=1
else echo "ok"; fi

say "local-only files must not be tracked"
local_pat='^(CLAU''DE\.md|\.clau''de/|\.agents/|third_party/|human/inputs/)'
if git ls-files | grep -E "$local_pat" | grep -v '^human/inputs/\.gitkeep$'; then
  echo "FAIL: local-only files are tracked (see above)." >&2; fail=1
else echo "ok"; fi

say "docs/status.json structure"
if [ -f docs/status.json ]; then
  if ! command -v jq >/dev/null; then echo "FAIL: jq not found" >&2; fail=1
  elif jq -e '
      (.updated | type == "string" and test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:.]+Z$"))
      and (.milestone | type == "string" and length > 0)
      and (.summary | type == "string" and length > 0)
      and (.phases | type == "array" and length > 0 and all(.[]; .status | IN("done","active","todo")))
      and (.gates | type == "object" and all(.[]; IN("go","no-go","pending","untested")))
      and (.workstreams | type == "array" and all(.[]; (.progress | type == "number" and . >= 0 and . <= 100) and (.state | IN("todo","in progress","blocked","done"))))
    ' docs/status.json >/dev/null; then echo "ok"
  else echo "FAIL: docs/status.json does not match the expected structure" >&2; fail=1; fi
else echo "skipped (absent)"; fi

if [ -x android/gradlew ]; then
  say "android: unit tests"
  [ -x android/scripts/fetch-xms-sdk.sh ] && { ./android/scripts/fetch-xms-sdk.sh || { echo "FAIL: XMS SDK fetch" >&2; fail=1; }; }
  (cd android && ./gradlew --quiet testDebugUnitTest) || { echo "FAIL: android" >&2; fail=1; }
fi

if [ -f band-app/package.json ]; then
  say "band-app: tests and build"
  (cd band-app && npm test --if-present --silent && npm run build --if-present --silent) || { echo "FAIL: band-app" >&2; fail=1; }
fi

if ls watchface/tests/*.lua >/dev/null 2>&1; then
  say "watchface: lua tests"
  if command -v lua5.4 >/dev/null; then
    for t in watchface/tests/*.lua; do
      (cd watchface && lua5.4 "tests/$(basename "$t")") || { echo "FAIL: $t" >&2; fail=1; }
    done
  else
    echo "FAIL: lua5.4 not found" >&2; fail=1
  fi
fi

if ls watchface/src/*.lua >/dev/null 2>&1; then
  say "watchface: lua syntax"
  for f in watchface/src/*.lua; do
    luac5.4 -p "$f" || { echo "FAIL: syntax $f" >&2; fail=1; }
  done
fi

[ "$fail" -eq 0 ] && { say "all green"; exit 0; }
exit 2
