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
