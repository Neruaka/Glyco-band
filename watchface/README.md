# watchface

Lua watchface for the Xiaomi Smart Band 9 Pro (design: `docs/design/watchface.md`).

- `src/glyco.lua`: pure logic (JSON parsing, age and states, ring mapping, colors,
  formats, fr/en strings, `view()` model). No LVGL, no I/O. Settings are in
  `glyco.SETTINGS`.
- `tests/`: tests with a minimal assertion helper (`lib.lua`).

Run the tests from this directory:

```
lua5.4 tests/test_glyco.lua
```

The exit code is non-zero on failure. `scripts/verify.sh` runs them too.
All values used in tests are made up.

## Spike face

`src/main.lua` is a debug screen, not the final face. It shows the time, then one
line per candidate path (`<n> ok <first 20 chars>` or `<n> -- <error>`), then the
reading parsed by `glyco.lua`. Candidate paths are the `CANDIDATE_PATHS` table at the
top of `main.lua`; the line number is the index in that table. They are all
hypotheses: the physical folder of the band app files is not documented.
The screen refreshes every 15 s and the timer pauses in `pageOnPause`.

Stage the EasyFace project (the rpk is embedded under `_rpk/` with an
`rpk_info.json`; nothing here is committed):

```
watchface/tools/stage-face.sh path/to/release.rpk
```

This writes `dist/watchface-spike/GlycoSpike/`. Compile it with EasyFace 4.50 or
newer on Windows (the command line form is in `docs/research/easyface-cli.md`).

Options: `--rpk-at=app|root|both` chooses where `_rpk/` goes (`app/_rpk/` by default,
`_rpk/` next to the project file, or both). The layout EasyFace expects is not documented.

Discovery probe: at startup the debug screen runs one read-only `ls -R` through
`os.execute` (switch `DISCOVERY_ENABLED` at the top of `main.lua`), reads at most
128 KiB of its output from a temporary file (deleted right after) and lists the
paths of `glyco.json` / `glyco_marker.txt` it finds. It also shows whether
`os.execute`, `io.popen` and `os.time` exist.

## Orbit v1

`src/orbit.lua` is the LVGL layer of the real face (it becomes `app/lua/main.lua`).
It only consumes `glyco.view()`; geometry and formats are in `src/layout.lua`. Settings
(thresholds, unit, language, data path, refresh, clock offset, ring backend) are at the
top of `orbit.lua`. Every LVGL call is guarded, and any error falls back to `---`.
`tests/test_orbit_smoke.lua` runs it against a fake `lvgl`.

```
watchface/tools/stage-face.sh --face=orbit [path/to/release.rpk]
```

Unproven on the band (hypotheses): `lvgl.Arc` and its style keys, the `ImageBar` fallback
(needs `ring_fill_<token>.png` assets), `Image` from PNG files, the bold font name, the
label ascent ratio, the scale of the step, sleep and battery data sources, `os.time()`
being UTC, and the AOD face packaging.

## Upload package

`tools/make-mwz.sh [--preview preview.png] <file.face> [out.zip]` wraps a compiled
`.face` into the zip layout expected by the phone-side local watchface uploader
(`preview/`, `resources/manifest.xml`, `uidmap.map`, `face.bin`) and checks it with
`tools/check-mwz.py`. Default output: `~/glyco-band/dist/upload/<name>.zip`.
