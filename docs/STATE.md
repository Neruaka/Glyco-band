# Project state

_Last update: 2026-12-06 13:54 UTC_

## Current milestone

`feat/phase-4-spike` — bootstrap merged into `main` (PR #1). Spike artifacts are built; waiting for the owner to install them.

## Gates

| Gate | Question | Status |
| --- | --- | --- |
| 1 | Does the Band 9 Pro accept a third-party app? | pending — catalogue apps run; global firmware may lack the third-party app service; two install routes to test (ADR-06) |
| 2 | Does the XMS SDK reach the band app on the 9 Pro? | not tested |
| 3 | Can the watchface read what the band app writes? | not tested |

## Session plan (2026-12-06)

1. Bootstrap milestone, in parallel:
   - research: Lua watchface API on the 9 Pro, EasyFace CLI compiler, aiot-toolkit CLI for 336×480, `@system.interconnect` / `@system.file`, sleep data source, ways to install a custom `.rpk` on the 9 Pro, XMS SDK source and license.
   - ops: Android SDK, aiot-toolkit and Lua tooling in WSL; complete `scripts/verify.sh`; GitHub Actions CI; release skeleton.
   - design: watchface assets (arrows, icons, static ring layers) and per-state control renders.
   - face: pure Lua logic (JSON parsing, age, states, ring mapping, formatting) with unit tests — independent of the gates.
   - docs: README (medical warning, mockup, work-in-progress status).
2. CP-01 opened for Frederick: adb permission, EasyFace sample on the band, how to sideload an `.rpk`.
3. Next milestone `feat/phase-4-spike`: fake reading from the app → band app → file → watchface; pre-release `v0.1.0-alpha.1`.

## Done

- Phase 0: owner inputs complete.
- Bootstrap merged (PR #1, reviewed, two blocking safety issues fixed: truncated JSON and future timestamps).
- Spike: Android app (XMS SDK, fake reading every 30 s, 6 unit tests), band app (validated receive, atomic write, marker files, 10 tests, signed with the owner keys), probe watchface (10 candidate paths + bounded discovery listing) staged with the band app embedded.
- Wireless adb works and is authorised.

## In progress

- face: Orbit v1 LVGL layer (`watchface/src/orbit.lua`).
- research: recipe for the hidden Mi Fitness install page (needs owner permission, CP-02).

## Blocked

- CP-01 (EasyFace sample on the band, output folder), CP-02 (Debug menu, app order, permission for the hidden install page), CP-03 (Android signing password, tap Start in the app).

## Next

- CP-04: install the probe watchface (band app embedded) and report gates 1 and 3; then the owner-signed APK for gate 2.
- Pre-release `v0.1.0-alpha.1`.
