# XMS wearable SDK (`com.xiaomi.xms.wearable`)

Status date: 2026-12-06.

## Question

Where does the Android-side XMS SDK officially come from, can we redistribute it, what is its exact API,
and how does Watchdrip-Xiaomi use it?

## Short answer

- **Official source:** the "Interconnect development and testing demo" zip linked from the official
  interconnect page. It contains `libs/xms-wearable-lib_1.4_release.aar` (SDK 1.4) and the API PDF.
  There is no Maven artifact from Xiaomi.
- **License:** the zip has no license file. Redistribution is **not** granted, so the AAR must not be
  committed. Confidence: confirmed (no license text exists; absence of a grant means no grant).
- **Redistributable alternative:** `OrPudding/XMS_Wearable_SDK_CleanRoom`, an MIT-licensed clean-room
  reimplementation of SDK 1.4 with the same `com.xiaomi.xms.wearable.*` API. It can be vendored with its
  license. Confidence that it works with Mi Fitness: likely (used by a third project), not tested by us.
- **Transport:** the SDK binds to the service action `com.xiaomi.wearable.XMS_WEARABLE_SERVICE` in
  `com.mi.health` (CN Xiaomi Health / newer Mi Fitness) or `com.xiaomi.wearable` (Mi Fitness).
  On our phone the Mi Fitness mod 3.52.0i is `com.xiaomi.wearable` and exports
  `com.xiaomi.xms.wearable.WearableXmsService` for that action, so the SDK finds it on its fallback
  branch (confirmed, adb output below).
- **Flow we need:** `NodeApi.getConnectedNodes` → `AuthApi.checkPermissions/requestPermission(DEVICE_MANAGER)`
  → `NodeApi.launchWearApp(nodeId, uri)` → `MessageApi.sendMessage(nodeId, bytes)`.

## Evidence

### Official source and terms

- Official page <https://iot.mi.com/vela/quickapp/en/features/network/interconnect.html> links:
  - demo zip: <https://cdn.cnbj3-fusion.fds.api.mi-img.com/quickapp-vela/interconnect_dev_test_demo.zip>
    (downloaded 2026-12-06, sha256 `8e3d74eebda558e2bef45e32f0965c5b77ef939a06cdc55136929f9427a95ca7`);
  - API PDF "小米穿戴第三方APP能力开放接口文档_1.4.pdf" on `vela-docs.cnbj1.mi-fds.com` (same file is in the zip).
- Content of the zip (`unzip -l`): `libs/xms-wearable-lib_1.4_release.aar`, `app-debug.apk`,
  `com.xiaomi.xms.wearable.demo.debug.1.0.0.rpk`, the quick-app source `interconnect-demo/`,
  the Android demo `XMS Wearable Demo/`, three PDFs. No LICENSE or NOTICE file.
- AAR: 102453 bytes, sha256 `9c40fd1c5409bb948523d503af71e2978ae522c35636afe7d64f474c0f6bc195`
  (`sha256sum`, `stat -c %s`). The same hash is recorded independently in
  <https://github.com/laizhixingxingdeli/MiNavigateRing/blob/main/docs/sdk-provenance.md>, which also keeps
  the AAR out of git for lack of a redistribution license.
- Integration doc in the zip ("接入文档"): copy the AAR into `libs/` and add
  `implementation fileTree(dir: "libs", include: ["*.jar", "*.aar"])`.

### API (SDK 1.4 PDF, sections 1-6)

All calls return a `Task` with `addOnSuccessListener` / `addOnFailureListener`.

| Call | Permission | Result |
| --- | --- | --- |
| `Wearable.getNodeApi(ctx).getConnectedNodes()` | none | `List<Node>`; "currently only one device can be connected at a time" |
| `Wearable.getAuthApi(ctx).checkPermission(nodeId, Permission.DEVICE_MANAGER)` / `checkPermissions(nodeId, Permission[])` | none | `Boolean` / `Boolean[]` |
| `authApi.requestPermission(nodeId, Permission.DEVICE_MANAGER, Permission.NOTIFY)` | none | granted `Permission[]`; the PDF says the first request grants both by default |
| `nodeApi.query(nodeId, DataItem.ITEM_CONNECTION / ITEM_BATTERY / ITEM_CHARGING / ITEM_WEARING / ITEM_SLEEP)` | DEVICE_MANAGER | `DataQueryResult` (`isConnected`, `battery`, `isCharging`, `isWearing`, `isSleeping`) |
| `nodeApi.subscribe(nodeId, DataItem, OnDataChangedListener)` / `unsubscribe` | DEVICE_MANAGER | connection, charging, wearing, sleep events |
| `nodeApi.isWearAppInstalled(nodeId)` | DEVICE_MANAGER | `Boolean` |
| `nodeApi.launchWearApp(nodeId, uri)` | DEVICE_MANAGER | `Void`; "uri is defined by each app, used to open a given page of the watch app" |
| `Wearable.getMessageApi(ctx).sendMessage(nodeId, byte[])` | DEVICE_MANAGER | `Integer` |
| `messageApi.addListener(nodeId, OnMessageReceivedListener)` / `removeListener` | DEVICE_MANAGER | `onMessageReceived(String nodeId, byte[] message)` |
| `Wearable.getNotifyApi(ctx).sendNotify(nodeId, title, message)` | NOTIFY | `Status` |
| `Wearable.getServiceApi(ctx).registerServiceConnectionListener(...)` | none | `onServiceConnected()` / `onServiceDisconnected()` |

Permission names on the wire: `data_manager` and `notify` (screenshots in `interconnect测试.pdf`, page 3).

Status codes (Watchdrip-Xiaomi `SDK/src/main/java/com/xiaomi/xms/wearable/Status.java:21-29`, consistent
with the clean-room `exception/` classes): `0` success, `-1` cancelled, `-2` timeout, `-3` interrupted,
`-4` disconnected, `-5` package not installed, `-6` signature verify failed, `-7` permission denied,
`-8` app not installed.

### Phone-side requirements

- Package queries for `com.mi.health` and `com.xiaomi.wearable`, plus `QUERY_ALL_PACKAGES` in the
  Watchdrip-Xiaomi SDK manifest (`SDK/src/main/AndroidManifest.xml`). On Android 11+ the `<queries>`
  block is what makes the service resolvable.
- Service binding: `ApiClient.java:147-157` creates `Intent("com.xiaomi.wearable.XMS_WEARABLE_SERVICE")`,
  tries package `com.mi.health`, falls back to `com.xiaomi.wearable`, then `bindService(..., BIND_AUTO_CREATE)`.
  The clean-room SDK uses the same constants (`org/zxor/oronbox/xms/internal/WearableClient.java:35-38`).
- The band app must have the same package name and be signed with the same certificate (official FAQ:
  "手表和手机通信前会检查应用的签名，如果签名不正确通信会被拒绝").

### How Watchdrip-Xiaomi uses it (read only; ADR-01)

Repository <https://github.com/miguelavh/Watchdrip-Xiaomi>, commit `0690935` (2025-09-01), no license file.

- Its `SDK/` module is **not** the official AAR: it is source code with `@author user` headers and AIDL
  files (`SDK/src/main/aidl/com/xiaomi/xms/wearable/IWearableInterface.aidl`, 15 methods), apparently a
  decompiled or rewritten copy. It has no license either, so it cannot be reused.
- `MyService.java`: polls the WatchDrip+ local server every 10 s; when `bg.time` changes, calls
  `launchApp("com.application.watch.watchdrip", ...)` (line 130), sleeps 1 s, then sends the raw JSON string
  three times with `sendMessageToWear` (lines 138, 149, 160).
- `XiaomiWatchHelper.java:182-185`: `launchApp(packageName)` calls
  `nodeApi.launchWearApp(lastMonitorDeviceId, packageName, result)`, so the "uri" is the band package name.
  Gadgetbridge notes the same about the official app ("sends the package of the app on the band as launch
  target", `XiaomiRpkService.java`, `launchWearApp`).
- `XiaomiWatchHelper.java:105`: checks `DEVICE_MANAGER` and `NOTIFY` before registering listeners.

### Clean-room SDK

- <https://github.com/OrPudding/XMS_Wearable_SDK_CleanRoom>, commit `6483f93` (2026-08-05), `LICENSE`: MIT.
- README: "contains no Xiaomi source code, signing material, or redistributed Xiaomi binaries";
  public API kept under `com.xiaomi.xms.wearable.*`; backends `AUTO` (default), `ORONBOX`, `XIAOMI`
  set with `WearableBackendConfig.setBackend(context, ...)` before the first `Wearable.get*Api()`.
  We need `XIAOMI` so that it binds Mi Fitness.
- Used with the `XIAOMI` backend by <https://github.com/RogerLang/codex-quota-band> (README says 9 Pro
  is only validated by a standalone communication probe so far).

## What this changes

- ADR-01 can stay strict: either vendor the MIT clean-room SDK (with its license, credited), or keep the
  official AAR as a local, uncommitted build input fetched from the official zip and checked by sha256.
  Copying Watchdrip-Xiaomi's `SDK/` is not an option.

## Checked on the phone (read-only adb, 2026-12-06)

```text
$ adb shell pm list packages | grep -i -E 'mi.health|wearable|xiaomi'
package:com.xiaomi.wearable
$ adb shell dumpsys package com.xiaomi.wearable | grep -i -E "versionName|versionCode"
    versionCode=352000 minSdk=26 targetSdk=35
    versionName=3.52.0i
$ adb shell dumpsys package com.xiaomi.wearable | grep -A1 "XMS_WEARABLE_SERVICE:"
      com.xiaomi.wearable.XMS_WEARABLE_SERVICE:
        fb30d53 com.xiaomi.wearable/com.xiaomi.xms.wearable.WearableXmsService filter e7e2690
```

Consequence: the official SDK and the clean-room SDK first try `com.mi.health` (absent), then bind
`com.xiaomi.wearable`. With the clean-room SDK, force the `XIAOMI` backend.

## How to verify the open point (end to end)

Without our code: install the official demo `app-debug.apk` and the demo rpk (install path: see
`rpk-install.md`), then run "GET CONNECTED DEVICE", "PERMISSIONS DEMO" and "SEND MESSAGE" as in
`interconnect测试.pdf`. The demo is signed with Xiaomi's demo key, so both sides match. Then repeat
with our APK and our rpk. Go if the band logs or displays the message; status `-6` means a signature mismatch.

## Confidence

- Official source (demo zip) and API: **confirmed**.
- No redistribution license for the AAR: **confirmed**.
- The mod exposes the XMS service under `com.xiaomi.wearable`: **confirmed** (adb).
- Clean-room SDK works against the Mi Fitness mod: **hypothesis** (end-to-end test above).
- `launchWearApp` accepts the band package name as `uri`: **likely** (two independent codebases do it).
