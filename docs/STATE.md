# Project state

_Last update: 2026-12-08 20:10 UTC_

## Current milestone

**v1.0.0 released** (2026-12-06): https://github.com/Neruaka/glyco-band/releases/tag/v1.0.0. Next: the owner's field test.

## Gates

| Gate | Question | Status |
| --- | --- | --- |
| 1 | Does the Band 9 Pro accept a third-party app? | **no-go** — apps install, but every one (ours included) crashes and reboots the band on opening (CP-08) |
| 2 | Does the XMS SDK reach the band app on the 9 Pro? | **no-go** (moot) — the SDK sees the band, but there is no band app that can run |
| 3 | Can the watchface read the data? (now: weather fields pushed by Gadgetbridge) | **go** — live readings decoded on the band (CP-09) |

## Session plan (2026-12-08)

Owner field test, 3 days in: everything works except the sleep value.

1. `fix/sleep-unit`: the sleep data source is in hours, not minutes (to be confirmed on the band); fix, test, rebuild Orbit.
2. Research: can a Lua watchface on the 9 Pro open the system sleep page on tap?
3. Review, merge, checkpoint for the owner to install and check; release v1.0.1.

## Done

- Bootstrap (PR #1) and phase 4 spike (PR #2) merged; gate 1 no-go on the global Band 9 Pro.
- Proven on the band: custom Lua watchfaces install and run; `io.popen` and `os.time` (UTC) work; weather data sources are readable (raw value × 256).
- Fallback A software: phone app reads xDrip+ and publishes encoded weather to Gadgetbridge (UTC time, check value, ADR-13, ADR-15); watchface decoder with 23 shared test vectors (no divergence between Kotlin and Lua); Orbit face with the weather source, LOW/HIGH, on-band delta and fail-safe `---`; probe v4.

## In progress

- v1.0.1 on `fix/sleep-unit` (PR #4, reviewed, nothing blocking): sleep read as hours, native tap zone to the sleep page, compiler no longer runs adb.

## Blocked

- CP-13: the owner installs Orbit 1.0.1 and checks the sleep value and the tap.

## Next

- On the CP-13 answer: merge PR #4, changelog, release v1.0.1. If the tap zone causes trouble, remove it and ship the sleep fix alone.
- With the release: update `README.md`, `docs/install.md` and the sleep data source line of `docs/design/watchface.md`.
- Open: possible Dexcom special codes of 13 or more (needs a sensor warm-up log).
