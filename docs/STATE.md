# Project state

_Last update: 2026-12-06 14:40 UTC_

## Current milestone

`feat/bootstrap` — tooling, research, design assets, README, CI.

## Gates

| Gate | Question | Status |
| --- | --- | --- |
| 1 | Does the Band 9 Pro accept a third-party app? | pending — catalogue apps (Wallet, Calculator) run; sideloading our own `.rpk` is still unknown |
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

## In progress

- Bootstrap milestone (see plan).

## Blocked

- adb use on the phone: waiting for owner permission (CP-01).

## Next

- Phase 4 spike once tooling and research are in.
