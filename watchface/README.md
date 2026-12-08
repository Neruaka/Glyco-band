# watchface

Lua watchface for the Xiaomi Smart Band 9 Pro (design: `docs/design/watchface.md`).

- `src/glyco.lua`: pure logic (JSON parsing, age and states, ring mapping, colors,
  formats, fr/en strings, `view()` model). No LVGL, no I/O. Settings are in
  `glyco.SETTINGS`.
- `tests/`: tests with a minimal assertion helper (`lib.lua`).

Run the tests from this directory (each file is a separate run):

```
for t in tests/test_*.lua; do lua5.4 "$t" || break; done
```

The exit code is non-zero on failure. `scripts/verify.sh` runs them all too.
All values used in tests are made up.

## Spike face (probe)

`src/main.lua` is a debug face, not the final one. Three pages alternate every 10 s
(the timer pauses in `pageOnPause`):

1. candidate paths of the band app file (`CANDIDATE_PATHS` at the top of `main.lua`;
   a line `<n> ok <first 20 chars>` per readable file, a compact list of the failed
   ones), the reading parsed by `glyco.lua`, the time, `SCRIPT_PATH`, the presence of
   `os.execute` / `io.popen` / `os.time`, and the discovery listings;
2. system probe: `ls /bin`, `uname -a`, `ps`, `help`, then the folder of a third-party
   app whose name contains `watchdrip` (`ls -l` and up to 4 KiB of its `manifest.json`);
3. raw values of 13 weather data sources (name = value, `nil` when absent).

Everything the probe runs is read-only and goes through `io.popen`, with the output
bounded to 128 KiB (`DISCOVERY_ENABLED` switches the discovery off). A path taken from a
listing is put in a shell command only after a strict whitelist check
(`probe.safe_path`). At startup the probe also removes one file, `/data/glyco_probe.tmp`,
left by an older probe, and shows whether it was present or gone. Nothing else is written.

Stage the EasyFace project, with the band app embedded (nothing here is committed):

```
watchface/tools/stage-face.sh [--rpk-at=app|root|both] path/to/release.rpk
```

This writes `dist/watchface-spike/GlycoSpike/`. `--rpk-at` chooses where `_rpk/` goes:
`app/_rpk/` (default; the compiler embeds the rpk there), `_rpk/` next to the project
file (the compiler ignores it), or both. Compile with `tools/build-face.sh`:

```
export EASYFACE_COMPILER=/mnt/c/<folder>/EasyFace/Compiler.exe   # WSL path, required
watchface/tools/build-face.sh dist/watchface-spike/GlycoSpike dist/build/probe.face
```

It prints the key lines of the compiler log (full log next to the output), deletes any
previous output first, and fails if the compiler exits with an error, reports errors, or
produces no `.face`. The compiler runs from a temporary copy without `adb`, so a build
never touches a connected device or emulator.

## Orbit v1

`src/orbit.lua` is the LVGL layer of the real face (it becomes `app/lua/main.lua`).
It only consumes `glyco.view()`; geometry and formats are in `src/layout.lua`. Settings
(thresholds, unit, language, data path, refresh, clock offset, ring backend) are at the
top of `orbit.lua`.
`tests/test_orbit_smoke.lua` runs it against a fake `lvgl`.

```
watchface/tools/stage-face.sh --face=orbit [path/to/release.rpk]
```

Unproven on the band (hypotheses): `lvgl.Arc` and its style keys, the `ImageBar` fallback
(needs `ring_fill_<token>.png` assets), `Image` from PNG files, the bold font name, the
label ascent ratio, the sleep tap zone, and the AOD face packaging. The system data
sources are fixed point (raw = value * 256); sleep duration is in hours (6.9 is 6 h 54). `os.time()` is UTC and `os.date()` gives local time (seen on the band).
An error while rendering or reading shows `---` (a decorative ring error only hides the ring).

## Upload package

`tools/make-mwz.sh [--preview preview.png] <file.face> [out.zip]` wraps a compiled
`.face` into the zip layout expected by the phone-side local watchface uploader
(`preview/`, `resources/manifest.xml`, `uidmap.map`, `face.bin`) and checks it with
`tools/check-mwz.py`. Default output: `~/glyco-band/dist/upload/<name>.zip`.
