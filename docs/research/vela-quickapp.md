# Vela quick app: toolkit, interconnect, file

Status date: 2026-12-06.

## Question

How do we build and sign the band app from the command line, target the Band 9 Pro, receive messages
with `@system.interconnect`, and write a file with `@system.file`? Where does `internal://files/` live
on the band?

## Short answer

- CLI: `aiot-toolkit` 2.0.5 on npm (`aiot build` = debug rpk, `aiot release` = release rpk, both in `dist/`).
  Scaffold with `npm create aiot`. Signing keys: `sign/debug/` and `sign/release/` with `private.pem` and
  `certificate.pem`.
- Band 9 Pro: 336 x 480, 168 dp wide. A working 9 Pro project uses `"designWidth": 168`,
  `"deviceTypeList": ["watch"]`, `"minPlatformVersion": 1200`.
- Interconnect: `interconnect.instance()`; `onmessage(res)` with the string in **`res.data`**;
  `onopen({isReconnected})`, `onclose({code, data})`, `onerror({code, data})`, `send({data: Object})`.
- File: `file.writeText({uri, text})`, `file.move({srcUri, dstUri})`, `file.readText({uri})`.
  `internal://files/` is private to the app. **Its physical path on the band is not documented: not found.**

## Evidence

### Toolkit and project

- Official command list (<https://iot.mi.com/vela/quickapp/en/tools/toolkit/start.html>): `npm create aiot`,
  `aiot start`, `aiot build`, `aiot release`, `aiot getConnectedDevices`, `aiot getPlatforms`, plus emulator
  commands.
- Installed version (local check):

  ```text
  $ aiot --version
  2.0.5
  $ aiot --help
  Commands: build, release, start, getConnectedDevices, getPlatforms, installDbgAndMkp,
            createVVD, deleteVVD, initEmulatorEnv, resign, help
  ```

  `aiot build --help` and `aiot release --help` list the same options, among them `--enable-jsc`,
  `--enable-protobuf`, `--complete-feature`, `--drop-console <value>`, `--enable-image-png8`.
  `aiot resign` "resign build folder to dist/rpk".
- `npm view aiot-toolkit version license bin` → `2.0.5`, `ISC`, `{ aiot: 'lib/bin.js' }`;
  `npm view create-aiot version` → `2.0.5`; `npm view @aiot-toolkit/velasim version` → `0.1.26`.
- Official demo `package.json` (in `interconnect_dev_test_demo.zip`, see `xms-sdk.md`): scripts
  `"build": "aiot build"`, `"release": "aiot release"`, devDependencies `aiot-toolkit ^2.0.5`,
  `@aiot-toolkit/velasim ^0.1.23`. Output: `dist/com.xiaomi.xms.wearable.demo.release.1.0.0.rpk`.
- Debug packages go to `dist/` (<https://iot.mi.com/vela/quickapp/en/tools/release/start.html>).

### Signing

- `aiot-toolkit` 2.0.5, `@aiot-toolkit/aiotpack/lib/compiler/javascript/vela/utils/signature/SignUtil.js:38-67`:
  - build mode tries `sign/debug/{private,certificate}.pem`, then `sign/{private,certificate}.pem`,
    then a default key bundled in the toolkit;
  - release mode tries `sign/release/{private,certificate}.pem`, then `sign/`.
- Interconnect page: convert the Android `.jks` to `.p12` with `keytool`, then to `.pem` with `openssl`,
  split into `private.pem` and `certificate.pem`, and place them in `sign/debug` and `sign/release`.
  It also links a browser-only signature tool:
  <https://cdn.hybrid.xiaomi.com/aiot-ide/signature-generate-tool/v2/index.html>.
- Rule for us: `sign/` holds secrets (`*.pem`), never committed; CI must recreate it from repository secrets.

### Band 9 Pro target

- Official multi-screen table (<https://iot.mi.com/vela/quickapp/en/guide/multi-screens/>):
  Smart Band 9 Pro, rectangular, 1.74", 336x480, 336 PPI, **168 dp** width.
- Band 9 Pro project (MIT) <https://github.com/fangzhengc/bandpad>, `band/manifest.9pro.json`
  (commit `19ed2ac`): `"minPlatformVersion": 1200`, `"deviceTypeList": ["watch"]`,
  `"config": {"designWidth": 168}`, features `system.router`, `system.interconnect`, `system.vibrator`,
  `system.app`, `system.device`. Its README says it uses `designWidth=168` "对应 336×480" and that the
  9 Pro quick-app sandbox has no BLE GATT and no WebSocket.
- Official demo manifest: `"minPlatformVersion": 1200`, `"minAPILevel": 1`, `"deviceTypeList": ["watch"]`,
  `"designWidth": 480` (it targets a round watch).

### `@system.interconnect`

Official page: <https://iot.mi.com/vela/quickapp/en/features/network/interconnect.html>.

- Manifest: `{ "name": "system.interconnect" }`. Import: `import interconnect from '@system.interconnect'`.
- `interconnect.instance()` returns the app's singleton connection.
- `conn.getReadyState({success, fail})`: status `1` connected, `2` disconnected; fail code `1006`.
  Note: the official demo reads `res.data.status` in the promise form
  (`interconnect-demo/src/pages/index/index.ux:344-350`), while the page says `status`. Log both when testing.
- `conn.diagnosis({timeout, success, fail})`: status `0` OK, `204` timeout, `1000` other, `1001` phone app not installed.
- `conn.send({data: Object, success, fail})`: fail codes `204` (timeout), `1006` (disconnected).
- `conn.onmessage = (res) => ...`: `res.data` is a **String**. Demo: `` `received message: ${res.data}` ``
  (`index.ux:290-296`).
- `conn.onopen = ({isReconnected}) => ...`; `conn.onclose = ({code, data}) => ...`;
  `conn.onerror = ({code, data}) => ...` with codes `1000` unknown, `1001` phone app not installed, `1006` disconnected.
- Undocumented: `conn.getApkStatus()` returns `"UNINSTALLED"`, `"CONNECTED"`, `"DISCONNECTED"` (demo
  `index.ux:313-316`; <https://github.com/A5245/WatchSDK> README).
- Test guide `interconnect测试.pdf`: the band log shows `[quickapp] received message: qqq` after the phone
  sends `qqq`; `onopen` fires when the page is open and the phone app runs; `onclose` fires when the phone
  app exits.

### `@system.file`

Official page: <https://iot.mi.com/vela/quickapp/en/features/data/file.html>.

- Manifest `{ "name": "system.file" }`; import `import file from '@system.file'`.
- `writeText({uri, text, encoding = 'UTF-8', append = false})`, `readText({uri, encoding})`,
  `move({srcUri, dstUri})`, `copy`, `list`, `get`, `delete`, `mkdir`, `rmdir`, `access`,
  `writeArrayBuffer`, `readArrayBuffer`.
- Error codes: `202` parameter error, `300` I/O error, `301` file does not exist (read calls).
- Warning on the page: "ensure to clean up unused files promptly, especially on IoT devices with limited memory".
- URI table (<https://iot.mi.com/vela/quickapp/en/guide/framework/project-structure.html>): `/path` app
  resources (read-only), `internal://cache/`, `internal://files/`, `internal://mass/`, `internal://tmp/`
  (read-only, system generated). "An internal URI represents private app files."
- **Physical path of `internal://files/`: not found** in the official docs or in the community sources read.
  The only band path seen in an official document is `/data/mass/tmp/<hash>` in a Bluetooth transfer log
  (`interconnect测试.pdf`, page 5); it does not prove the mapping of `internal://mass/`.

## How to find the physical path (hypothesis test)

1. Marker test in an emulator with a shell: a quick app writes `internal://files/glyco_marker.txt` with a
   unique string; then search the file system (`ls -R /data`, or `find / -name glyco_marker.txt` if the
   shell has `find`). The aiot emulator (`aiot createVVD`, `aiot start`) and the EasyFace emulator
   (Watch S3 image, adb shell, <https://github.com/m0tral/MiWatchEmulator>) are candidates.
2. On the band itself (no shell): a test watchface lists candidate folders with `io.open` on guessed paths
   derived from step 1 and shows the result in a label (see `lua-watchface.md`).

## Confidence

- CLI commands, signing lookup order, interconnect and file API: **confirmed** (official docs, toolkit source, demo).
- `designWidth: 168` for 9 Pro: **likely** (official 168 dp plus one working 9 Pro project).
- Physical path of `internal://files/`: **not found**.
