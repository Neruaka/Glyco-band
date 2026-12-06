# Project state

_Last update: 2026-12-06 15:33 UTC_

## Current milestone

`feat/fallback-a` — glucose as weather through Gadgetbridge (ADR-14). Phase 4 spike merged to `main` (PR #2) as a documented negative result.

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

- Nothing; the team is stopped until the owner answers CP-10.

## Blocked

- CP-10: install the Orbit face with the steps fix (steps were shown unscaled, raw = value x 256) and compare with the band's own count.
- CP-09 item 6: a few days of normal wear with Gadgetbridge.

## Next

- After CP-10: open a checkpoint for probe v5 (`dist/faces/glyco-probe5.face`, debug buttons "Send field probe" and "Send field probe (negatives)") and the Breezy Weather decision, then code weather encoding v2.
- If the channel works: fix what the band shows on Orbit, field test plan (qa), install docs (docs), release `v0.2.0-alpha.1`.
- If the band key cannot be found: owner decision on the cloud token extractor (needs the Xiaomi password).
