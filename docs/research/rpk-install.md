# Installing our own `.rpk` on a Smart Band 9 Pro

Status date: 2026-12-06.

## Question

How can a third-party `.rpk`, signed with our own key, be installed on a Xiaomi Smart Band 9 Pro
(global firmware), while Mi Fitness stays the phone app that carries XMS messages?

## Short answer

The best candidate is a **hidden install page inside Mi Fitness itself**:
`com.xiaomi.xms.wearable.ui.debug.ThirdAppDebugFragment`, which has the buttons "click to input package name",
"install third app", "uninstall third app" and "go third app list". No menu opens it. A community tool
(MIT) opens it with a one-shot shell command, and another project ships a patched Mi Fitness that opens
it from "Profile → About this app → User Agreement". It is the same page that the official Vela FAQ
documents under "About → Debug → Third-party apps" for developer builds. Mi Fitness stays paired the
whole time. Confidence that it works on our phone and band: **hypothesis**. The test is planned below.

The open risk is on the band side. Community analyses say global firmware removed the
`THIRDPARTY_APP` Bluetooth service (protobuf command type 20) that every rpk install uses. This is
**likely** for the Band 10 Pro, contradicted for at least one Band 10 (install done on firmware 3.2.8,
region not stated), and **unknown** for the 9 Pro on 2.1.58. Only a real install attempt will tell.

All candidates, in test order:

| # | Method | Keeps Mi Fitness paired? | Confidence on a global 9 Pro |
| --- | --- | --- | --- |
| 1 | Hidden `ThirdAppDebugFragment` in Mi Fitness (`com.xiaomi.wearable`) | yes | hypothesis |
| 2 | EasyFace ≥ 4.50: rpk packed inside a watchface (`_rpk/`), installed automatically with the face | yes | hypothesis |
| 3 | Notify for Xiaomi: "Firmware update → Third party app" | no, temporarily | hypothesis (worked on a Band 10) |
| 4 | Gadgetbridge "Install .rpk" / App Manager, AstroBox | no, temporarily | likely on CN firmware, unknown on global |
| 5 | Mi Fitness mod catalog ("Device → Apps → Available") | yes | works for catalog apps only; we cannot publish there |

Methods 1, 3 and 4 all go through command type 20, so they all succeed or all fail together on the band side.
Method 2 goes through the watchface service.

## Evidence

### Phone facts (read-only adb, 2026-12-06)

```text
$ adb shell pm list packages | grep -i -E 'mi.health|wearable|xiaomi'
package:com.xiaomi.wearable
$ adb shell dumpsys package com.xiaomi.wearable | grep -i -E "versionName|versionCode|XMS_WEARABLE"
      com.xiaomi.wearable.XMS_WEARABLE_SERVICE:
    versionCode=352000 minSdk=26 targetSdk=35
    versionName=3.52.0i
$ adb shell dumpsys package com.xiaomi.wearable | grep -A1 "XMS_WEARABLE_SERVICE:"
      com.xiaomi.wearable.XMS_WEARABLE_SERVICE:
        fb30d53 com.xiaomi.wearable/com.xiaomi.xms.wearable.WearableXmsService filter e7e2690
```

The mod keeps the international package name `com.xiaomi.wearable` and exports the XMS service.
`com.mi.health` is not installed. This is the package that method 1 targets.

### Method 1: hidden install page in Mi Fitness

- <https://github.com/mhdbaselar/xiaomi-band-development> (MIT, commit `3a05a10`, 2026-10-18),
  `docs/deployment-real-device.md`: "The international Mi Fitness app (`com.xiaomi.wearable`) has a hidden
  debug page for installing third-party Quick Apps. It's not accessible via any menu". The class is
  `com.xiaomi.xms.wearable.ui.debug.ThirdAppDebugFragment`, hosted by
  `com.xiaomi.fitness.baseui.common.CommonBaseActivity` with an extra `fragment_param`
  (`FragmentParams`). The README says it is a workaround for the international Mi Band 8 Pro, and lists
  the Band 9 Pro (336x480, 168 dp) among target devices without saying it was tested.
- How it is opened (`scripts/deploy.sh:139-203`): a small Java class is compiled to dex, pushed to
  `/data/local/tmp/`, and run with `app_process` as the shell user. It loads the Mi Fitness APK with
  `PathClassLoader` and builds `FragmentParams` through the obfuscated builder
  `FragmentParams$b` (methods `e(Class)` and `b()`). Then it calls `ActivityManager.startActivity`
  with calling package `com.android.shell`. **The obfuscated names depend on the app version**: they
  are still valid in 3.52.0i, and a public constructor makes them unnecessary (see `hidden-installer.md`).
- Then: type the package name, tap "install third app", and pick the `.rpk` in the system file picker.
- The same page in a patched Mi Fitness: "Profile -> About this app -> User Agreement", enter the package
  name, "install third app" (<https://github.com/maga32/RedmiWatch5-Noti/blob/main/README.md>, Redmi Watch 5).
- Official equivalent: the Vela FAQ path 【小米运动健康】→【我的】→【关于】→【Debug】→【第三方应用】→【Install third app】
  (<https://iot.mi.com/vela/quickapp/zh/guide/other/faq.html>). The official demo docs describe the same
  four buttons (`小米穿戴第三方APP能力开放接入文档.pdf` in the interconnect demo zip, see `xms-sdk.md`).

### Method 2: rpk packed into a watchface (EasyFace)

- EasyFace v4.50 (2026-11-23): "added support of rpk packing into watchfaces, automatic installation fires
  on it, Mi Band 10 Pro supported" (<https://github.com/m0tral/EasyFace/releases/tag/v4.50>).
- No public documentation of the layout: the wiki, the releases and a web search for `rpk_info.json` give
  nothing. `Compiler.exe` v4.51 (`strings -el`) contains, in this order: `App found, packing..`, `*`,
  `rpk/`, `_rpk/`, `Rpk packing failed, '..' is not allowed in _rpk file names`, `_rpk/rpk_info.json`,
  `Rpk packing failed, missing manifest: `, `fileName`, `package`, `versionName`, the regex
  `"\s*:\s*"([^"]+)"` (each key is put in front of it, in quotes), `Rpk packing failed, manifest rpk_info.json missing "`,
  the regex `"versionCode"\s*:\s*\d+`, `... missing numeric "versionCode"`, the regex `"fileName"\s*:\s*"([^"]+)"`,
  `Rpk packing failed, manifest fileName must be a plain file name: `,
  `Rpk packing failed, manifest fileName not packed: _rpk/`.
- What this implies:
  - **likely**: `rpk_info.json` is read with regexes, not a JSON parser. `fileName`, `package` and
    `versionName` must be non-empty JSON strings without escaped quotes; `versionCode` must be a bare
    (unquoted) integer. Keep a single flat object.
  - **likely**: the `.rpk` sits in the same `_rpk/` folder as `rpk_info.json`, and `fileName` is its bare
    name (no folder, no `..`).
  - **hypothesis**: in the project, the folder is `app/_rpk/` (or `app/rpk/`; both prefixes appear),
    by analogy with Lua code in `app/lua/` or `app/_lua/`. Whether a widget must reference it: unknown.
- Proposed test layout:

  ```text
  app/_rpk/com.neruaka.glycoband.rpk
  app/_rpk/rpk_info.json
  ```

  ```json
  {"fileName": "com.neruaka.glycoband.rpk", "package": "com.neruaka.glycoband", "versionName": "0.1.0", "versionCode": 1}
  ```

  Check: compile, then read the console. `App found, packing..` without `Rpk packing failed` means the rpk
  was detected; otherwise try `app/rpk/`. See `easyface-cli.md` for the compiler command.

### Method 3: Notify for Xiaomi

- `docs/deployment-notify.md:67-73` of the same MIT repository: a band app is installed through Notify's
  `UpdateFirmwareActivity` ("Valid app file"). The test completed ("Update completed") on 2026-10-17 with
  Notify 23.9.0 and a **Band 10 on firmware 3.2.8**. The firmware region is not stated.

### Method 4: Gadgetbridge, AstroBox

- PR #5864 "Xiaomi: RpkService and App management", merged 2026-03-23, tested on Mi Band 9:
  <https://codeberg.org/Freeyourgadget/Gadgetbridge/pulls/5864>. Source at commit `87c7c32`:
  `XiaomiRpkService.java:55` `COMMAND_TYPE = 20`; `XiaomiCoordinator.java:256` `supportsAppsManagement()`
  returns `true` for every Xiaomi protobuf device, including `MiBand9ProCoordinator` (experimental, 336x480).
- A Band 9 Pro quick app (MIT) is installed with AstroBox ("设备 → 安装应用 → 本地文件"):
  <https://github.com/fangzhengc/bandpad>. Its firmware region is not stated.

### Global firmware risk

- QRVelaCards README, line 30: "On Global firmware of Band 9 / 10 / 10 Pro, Xiaomi removed the
  `THIRDPARTY_APP` Bluetooth service, so third-party `.rpk` sideloading is unavailable on stock Global firmware."
  (<https://github.com/ddnlv/QRVelaCards>)
- Band 10 Pro global `3.201.016`: the band never answers command type 20. String counts in `vela_ap.bin`,
  global vs CN: `rpk` 4 vs 47, `thirdparty` 0 vs 3. Comments disagree about AstroBox
  (<https://github.com/atc1441/MiBand10-BES2700iMP-BEST1503-Hacking/issues/3>).
- Counter-evidence: method 1 was built for the *international* Band 8 Pro, and method 3 worked on a Band 10
  (3.2.8). So "global = no rpk" is not true for every model.

### Method 5: mod catalog

- WatchDrip+ procedure "Device -> Apps -> Apps -> Available"
  (<https://bigdigital.home.blog/2024/11/28/xiaomi-89-support/>). Database access is granted manually by
  the Telegram admins, per band MAC address (<https://github.com/m0tral/EasyFace>, README).

## Signing (applies to every method)

The package name and the certificate must match the Android app, or messages are refused (official FAQ).
`aiot build` without `sign/debug/*.pem` silently signs with a key bundled in the toolkit
(`aiot-toolkit` 2.0.5, `aiotpack/.../signature/SignUtil.js:38-67`). Such an rpk installs, but XMS then
fails with status `-6`.

## Spike test plan (on the real band, reversible)

Inputs: our spike rpk (signed with our key, unique `versionCode`), and the official demo rpk
`com.xiaomi.xms.wearable.demo.debug.1.0.0.rpk` as a control.

1. **Method 1.** Open `ThirdAppDebugFragment` as described above, using names checked against 3.52.0i.
   This runs our own small dex on the phone through adb, which goes beyond the read-only adb we have
   now: it needs the lead's go, and devops builds it in `scripts/`. Install the demo rpk first, then ours.
   - Go: a success toast, and the app appears at the end of the band's app list.
   - No-go on the band side: a timeout or error toast, while `adb logcat | grep -i -E "rpk|third"` shows
     the request sent and no reply.
   - No-go on the phone side: the class is missing from 3.52.0i (`ClassNotFoundException`).
2. **Method 2** if 1 fails on the band side: a test face built with EasyFace ≥ 4.50 that contains
   `_rpk/` with the demo rpk, installed through the mod. Go if the app appears in the list.
3. **Method 3 or 4** only if 1 failed on the phone side. These methods use the same band service as 1, so
   if 1 already failed on the band side they will fail too. Mi Fitness loses the link during the install:
   check afterwards that it reconnects without a reset.
4. If every method fails: gate 1 is closed for our own rpk on this firmware, and we switch to fallback plan C
   or the "weather" variant.

## Confidence

- A hidden install page exists in international Mi Fitness (`com.xiaomi.wearable`): **likely** (one detailed
  MIT source, plus the matching official FAQ and demo docs); present in the mod 3.52.0i: **hypothesis**.
- The mod uses `com.xiaomi.wearable` and exports the XMS service: **confirmed** (adb output above).
- The global 9 Pro (2.1.58) answers rpk installs (command type 20): **hypothesis**, with evidence both ways.
- `rpk_info.json` keys and value types (strings, integer `versionCode`): **likely** (compiler regexes).
- An EasyFace face can carry an rpk that the band installs: **hypothesis**.
