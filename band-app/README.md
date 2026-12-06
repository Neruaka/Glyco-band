# band-app

Vela quick app for the Xiaomi Smart Band 9 Pro (336x480, `designWidth` 168). Package
`com.neruaka.glycoband`, same as the Android companion app, so both are signed with the same key.

It receives glucose messages from the phone through `@system.interconnect`, validates them and stores
them with `@system.file`. A single status page shows the link state, the last value and reception time,
the last write result and a message counter.

## Message format (v1)

```json
{"v":1,"sgv":142,"trend":"Flat","delta":-3,"ts":1764512345000,"unit":"mgdl"}
```

A message is kept only if `v` is 1, `sgv` is a number in 20..600 and `ts` is a positive number.
Valid messages are written atomically: `glyco.tmp`, then `move` to `glyco.json`.

## Spike behaviour

To find out where `internal://files/` lives, the app also writes `glyco_marker.txt` (content
`GLYCO_MARKER_42`) at startup and mirrors every valid message to `internal://mass/`,
`internal://cache/` and `internal://tmp/`. Failures are ignored but shown on the status page.

## Build

```bash
npm install
npm test            # node unit tests of src/common/glyco.js
npm run build       # debug rpk, signed with sign/debug
npm run release     # release rpk, signed with sign/release
```

Output goes to `dist/`. Signing keys go in `sign/debug/` and `sign/release/` (`private.pem` and
`certificate.pem`); they are not tracked by git.
