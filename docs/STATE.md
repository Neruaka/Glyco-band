# Project state

_Last update: 2026-12-06 15:33 UTC_

## Current milestone

**v1.0.0 released** (2026-12-06): https://github.com/Neruaka/glyco-band/releases/tag/v1.0.0. Next: the owner's field test.

## Gates

| Gate | Question | Status |
| --- | --- | --- |
| 1 | Does the Band 9 Pro accept a third-party app? | **no-go** — apps install, but every one (ours included) crashes and reboots the band on opening (CP-08) |
| 2 | Does the XMS SDK reach the band app on the 9 Pro? | **no-go** (moot) — the SDK sees the band, but there is no band app that can run |
| 3 | Can the watchface read the data? (now: weather fields pushed by Gadgetbridge) | **go** — live readings decoded on the band (CP-09) |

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

- Bootstrap (PR #1) and phase 4 spike (PR #2) merged; gate 1 no-go on the global Band 9 Pro.
- Proven on the band: custom Lua watchfaces install and run; `io.popen` and `os.time` (UTC) work; weather data sources are readable (raw value × 256).
- Fallback A software: phone app reads xDrip+ and publishes encoded weather to Gadgetbridge (UTC time, check value, ADR-13, ADR-15); watchface decoder with 23 shared test vectors (no divergence between Kotlin and Lua); Orbit face with the weather source, LOW/HIGH, on-band delta and fail-safe `---`; probe v4.

## In progress

- Field test by the owner (CP-09 item 6, `docs/testing/field-test.md`): Gadgetbridge over several days, sleep after a night, steps, heart rate, notifications, disconnections, band battery.

## Blocked

- Nothing. The team is stopped; the next work depends on the field test feedback.

## Next

- Field test findings → `fix/<topic>` branches and patch releases (v1.0.x).
- Open questions: sleep unit after scaling (needs a night of data); possible Dexcom special codes of 13 or more (needs a sensor warm-up log); APK signing secrets in CI (owner decision, not needed for local releases).
