# Installing our own `.rpk` on a Smart Band 9 Pro

Status date: 2026-12-06.

## Question

How can a third-party `.rpk`, signed with our own key, be installed on a Xiaomi Smart Band 9 Pro
(global firmware), while Mi Fitness stays the phone app that carries XMS messages?

## Short answer

No single confirmed path exists yet for a **global** 9 Pro. There are five candidates, in this order:

| # | Method | Keeps Mi Fitness paired? | Confidence it works on a global 9 Pro |
| --- | --- | --- | --- |
| 1 | Mi Fitness → Profile → About → **Debug** → Third-party apps → Install third app (official developer path) | yes | hypothesis: the menu is documented, but it ships only in developer builds; nobody has confirmed it in the community mod |
| 2 | EasyFace ≥ 4.50: **pack the rpk inside a watchface** (`_rpk/` folder); the band installs it when the face is installed | yes | hypothesis: the feature was released on 2026-11-23 and is announced together with Band 10 Pro support |
| 3 | Gadgetbridge (`Install .rpk` / App Manager) | no: Gadgetbridge replaces Mi Fitness while it is connected | likely on CN firmware, unknown on global |
| 4 | AstroBox (desktop / mobile) or Notify for Xiaomi | no: takes over the Bluetooth link | likely on CN firmware; reports disagree for global |
| 5 | Mi Fitness mod catalog ("Device → Apps → Available") | yes | confirmed for catalog apps only; we cannot publish there ourselves |

**Main risk.** Community analyses say that Xiaomi **removed the `THIRDPARTY_APP` Bluetooth service
(protobuf command type 20) from global firmware** of Band 9 / 10 / 10 Pro. If that is true on firmware
2.1.58, methods 1, 3 and 4 all fail, because they all use that service. Method 2 uses the watchface
service instead. The fact that catalog apps (Wallet, Calculator) run on the band does **not** prove that
the service exists: these apps may be installed the same way as method 2. This is the first thing to test.

## Evidence

### Method 1: official developer path

- Official Vela FAQ (zh): <https://iot.mi.com/vela/quickapp/zh/guide/other/faq.html>.
  Path: 【小米运动健康】→【我的】→【关于】→【Debug】→【第三方应用】, type any text as package name,
  then 【Install third app】 and pick the local rpk. The FAQ says this app build comes through business
  onboarding (contact by e-mail on the page). No version and no download link are given.
- The same Debug menu also pulls firmware logs to `/sdcard/Android/data/com.mi.health/files/log` (same FAQ).
- The official interconnect demo (`interconnect_dev_test_demo.zip`, linked from
  <https://iot.mi.com/vela/quickapp/en/features/network/interconnect.html>) contains
  `小米穿戴第三方APP能力开放接入文档.pdf`, which describes the older Xiaomi Wear build:
  "我的 → 设备工厂设置 → ThirdAppDemo → click to input package name → install third app".
  Its test guide `interconnect测试.pdf` step 1 says: install the demo rpk "通过小米运动健康".
- A community project points to the same path and states that it is unknown whether a retail
  Mi Fitness build (3.59.1) has the entry:
  <https://github.com/laizhixingxingdeli/MiNavigateRing/blob/main/PROJECT_SPEC.md> (section 10).

### Method 2: rpk packed into a watchface (EasyFace)

- EasyFace release v4.50 (2026-11-23), notes: "added support of rpk packing into watchfaces, automatic
  installation fires on it, Mi Band 10 Pro supported". <https://github.com/m0tral/EasyFace/releases/tag/v4.50>
- `Compiler.exe` from `EasyFace_Gen2_CompilerV451.zip`
  (sha256 `70d4ee7a6f3595ac6c9a436b55798e5aa229c50542c89d49689a87a74a534d1e`) contains these UTF-16 strings
  (`strings -el -n 2 Compiler.exe`): `App found, packing..`, `_rpk/`, `_rpk/rpk_info.json`,
  `Rpk packing failed, missing manifest: `, `Rpk packing failed, manifest rpk_info.json missing "`
  (followed by `package`, `versionName`), `missing numeric "versionCode"`,
  `Rpk packing failed, manifest fileName must be a plain file name: `.
  So a project folder `_rpk/` holds the `.rpk` plus `rpk_info.json` with `fileName`, `package`,
  `versionName` and `versionCode`. The exact JSON layout is not documented anywhere we found.

### Method 3: Gadgetbridge

- PR #5864 "Xiaomi: RpkService and App management", merged 2026-03-23, tested on Mi Band 9 only:
  <https://codeberg.org/Freeyourgadget/Gadgetbridge/pulls/5864>.
- Source at commit `87c7c32` (2026-12-04):
  - `service/devices/xiaomi/services/XiaomiRpkService.java:55`: `COMMAND_TYPE = 20`
    (the service said to be missing on global firmware).
  - `devices/xiaomi/XiaomiCoordinator.java:256`: `supportsAppsManagement()` returns `true` for all
    Xiaomi protobuf devices, so it also applies to `devices/xiaomi/watches/MiBand9ProCoordinator.java`
    (`isExperimental()` at line 43, `BT_CLASSIC` at line 49, `336 x 480` at line 71).
- Gadgetbridge's device page lists the 9 Pro as "Unknown support": <https://gadgetbridge.org/gadgets/wearables/xiaomi/>.
- Pairing needs the auth key from the Xiaomi account: <https://gadgetbridge.org/basics/pairing/huami-xiaomi-server/>.

### Method 4: AstroBox, Notify for Xiaomi

- A Band 9 Pro quick app (MIT) is installed with AstroBox: "设备 → 安装应用 → 本地文件 → 一键安装";
  its band side talks to the phone through `interconnect` and Xiaomi Health:
  <https://github.com/fangzhengc/bandpad> (README; commit `19ed2ac`, 2026-11-27).
  It does not say whether that band runs CN or global firmware.
- QRVelaCards README, line 30: "On Global firmware of Band 9 / 10 / 10 Pro, Xiaomi removed the
  `THIRDPARTY_APP` Bluetooth service, so third-party `.rpk` sideloading is unavailable on stock Global
  firmware." It lists Notify for Xiaomi ("Tools / Update firmware -> Third party app (.rpk)"),
  Gadgetbridge, the Mi Fitness mod and AstroBox as methods for CN firmware:
  <https://github.com/ddnlv/QRVelaCards>.
- Band 10 Pro global firmware analysis: the band never answers command type 20; string counts in
  `vela_ap.bin` global vs CN: `rpk` 4 vs 47, `thirdparty` 0 vs 3. Comments disagree on AstroBox
  (2026-08-27: works on global; 2026-12-02: does not):
  <https://github.com/atc1441/MiBand10-BES2700iMP-BEST1503-Hacking/issues/3>.

### Method 5: Mi Fitness mod catalog

- WatchDrip+ procedure: "Device -> Apps -> Apps", then "Available", then install. If the second "Apps" tab
  is missing, the Mi Fitness build is wrong: <https://bigdigital.home.blog/2024/11/28/xiaomi-89-support/>.
- Publishing a face in the mod's online database needs editor access, granted manually per band MAC
  address by the Telegram admins: <https://github.com/m0tral/EasyFace> (README, "How to put custom
  watchface into MiFitness db"). Nothing says that apps can be published the same way.

## Signing (applies to every method)

- Package name and signing certificate must match the Android app, or communication is refused
  (official FAQ; <https://iot.mi.com/vela/quickapp/en/features/network/interconnect.html>).
- `aiot build` signs with `sign/debug/*.pem`, then `sign/*.pem`, and if neither exists falls back to a
  certificate bundled in the toolkit. `aiot release` uses `sign/release/*.pem`, then `sign/*.pem`.
  Source: `aiot-toolkit` 2.0.5,
  `node_modules/@aiot-toolkit/aiotpack/lib/compiler/javascript/vela/utils/signature/SignUtil.js:38-67`.
  **Consequence:** a debug rpk built without `sign/debug/` is signed with the toolkit's key and can never
  talk to our APK (XMS status `-6`, signature verify failed).

## How to test (in this order, all on the real band, all reversible)

1. **Debug menu in the mod.** Mi Fitness mod → Profile → About: look for a "Debug" entry (try tapping the
   version line several times). If it exists, look for "Third-party apps / Install third app".
   Go if it is there; then install the official demo rpk `com.xiaomi.xms.wearable.demo.debug.1.0.0.rpk`.
2. **Is the type-20 service alive?** On the band, open the app list: catalog apps that sit at the very end
   of the list are third-party rpk apps (QRVelaCards FAQ, line 56). Then, from the phone,
   `adb logcat | grep -i -E "rpk|thirdapp|third_app"` while installing or uninstalling a catalog app from the
   mod. Log lines about an rpk install mean the service exists; this is a hypothesis to confirm.
3. **Face-embedded rpk.** Build a test face with EasyFace ≥ 4.50 that contains `_rpk/` with the demo rpk
   and install it. Go if the demo app appears in the app list.
4. Only if 1-3 fail: Gadgetbridge or AstroBox, accepting that Mi Fitness loses the link during the install.
   Afterwards, check that Mi Fitness reconnects without a factory reset (unknown).

## Confidence

- Official Debug path exists in developer builds: **confirmed** (official FAQ).
- That path is available in the community Mi Fitness mod: **hypothesis**.
- Global firmware lacks the `THIRDPARTY_APP` service: **likely** for Band 10 Pro, **hypothesis** for 9 Pro 2.1.58.
- EasyFace can embed an rpk into a face and the band installs it: **hypothesis** (release notes and strings only).
- Gadgetbridge can install an rpk on a CN Band 9: **confirmed** by the PR; on a global 9 Pro: **hypothesis**.
