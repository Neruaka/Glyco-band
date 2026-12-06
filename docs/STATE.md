# Project state

_Last update: 2026-12-06 15:18 UTC_

## Current milestone

`feat/phase-4-spike` wraps up as a negative result (gate 1 no-go); next milestone `feat/fallback-a` (weather channel through Gadgetbridge, ADR-14).

## Gates

| Gate | Question | Status |
| --- | --- | --- |
| 1 | Does the Band 9 Pro accept a third-party app? | **no-go** — apps install, but every one (ours included) crashes and reboots the band on opening (CP-08) |
| 2 | Does the XMS SDK reach the band app on the 9 Pro? | **no-go** (moot) — the SDK sees the band, but there is no band app that can run |
| 3 | Can the watchface read the data? (now: weather fields pushed by Gadgetbridge) | untested — weather fields are readable from Lua (CP-06) |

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

- Phase 0 and bootstrap (PR #1 merged).
- Spike software: phone app (owner-signed, same certificate as the band app), band app, probe faces v1-v3, uploader packaging (`make-mwz.sh`), command-line face build (`build-face.sh`), Orbit v1 layer.
- Proven on the hardware: custom watchfaces install through the Mi Fitness mod local uploader (CP-04); the hidden "Third App Support" page opens from our app; the XMS SDK sees the band (CP-05).
- Embedding the band app in a watchface (`_rpk/`) does not install it on the band.

## In progress

- Nothing; the team is stopped until the owner answers.

## Blocked

- CP-06: probe v3 photos (band folders, system info, weather fields).
- CP-07: owner decisions (try our own band app; fallback if band apps cannot run).

## Next

- If our band app runs: gate 2 end to end, then gate 3 with the band app writing its file.
- If not: the owner's fallback choice (Gadgetbridge weather channel, other watch, or stop).
