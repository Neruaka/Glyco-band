# Project state

_Last update: 2026-12-06 13:50 UTC_

## Current milestone

`feat/phase-4-spike` — fake reading from the phone to the band app and the watchface. Bootstrap is in review (PR #1).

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

- Phase 0: owner inputs complete (devices, versions, signing, thresholds).
- Bootstrap (PR #1, in review): toolchain (Android SDK, aiot-toolkit 2.0.5, Lua 5.4), `verify.sh`, CI and release workflows, README, watchface logic (185 assertions), design assets and 15 state renders, five research notes.
- Wireless adb to the phone works and is authorised (CP-01).

## In progress

- android: spike companion app (official XMS AAR fetched at build time, fake reading every 30 s), install and logcat on the phone.
- vela: spike band app (receive, validate, atomic write, marker file, status page).
- face: spike probe watchface (reads candidate paths) with the band app embedded (`_rpk/`).
- research: candidate file paths, `rpk_info.json` format, minimal `.fprj`.
- review: PR #1.

## Blocked

- CP-01 items 2-3 (EasyFace sample on the band, `.face` output folder): owner in progress.

## Next

- CP-02: owner installs the spike face (and the plain `.rpk` if the Debug menu exists), reports gates 1-3.
- Pre-release `v0.1.0-alpha.1`.
