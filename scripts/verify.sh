#!/usr/bin/env bash
# Runs the checks of every module that exists. Exit 0 = all green, exit 2 = failure.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
say() { printf '\n== %s ==\n' "$1"; }

say "secrets tracked by git"
if git ls-files | grep -Ei '\.(jks|p12|keystore)$|private\.pem$|certificate\.pem$|keystore\.properties$'; then
  echo "FAIL: a secret is tracked by git (see above)." >&2; fail=1
else echo "ok"; fi

if [ -x android/gradlew ]; then
  say "android: unit tests"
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

[ "$fail" -eq 0 ] && { say "all green"; exit 0; }
exit 2
