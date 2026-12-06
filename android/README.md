# Android companion app

Kotlin app that pushes glucose readings to the band app through the Xiaomi XMS
wearable SDK (via the Mi Fitness mod). Package: `com.neruaka.glycoband`
(must match the band app package and be signed with the same key).

Current state (fallback A, ADR-14): `BridgeService` listens for the xDrip+ local broadcast
`com.eveningoutpost.dexdrip.BgEstimate` and publishes each new reading to Gadgetbridge as a
weather broadcast (`ACTION_GENERIC_WEATHER`, extra `WeatherJson`), encoded as in
`docs/research/weather-channel.md` with hour, minute and day in UTC (ADR-13).
The XMS code (`BandSender`) is kept in the repository as evidence of the phase 4 spike; the service
does not call it.

## xDrip+ and Gadgetbridge setup

- xDrip+: Settings > Inter-app settings > "Broadcast locally" on. The broadcast is guarded by the
  permission `com.eveningoutpost.dexdrip.permissions.RECEIVE_BG_ESTIMATE`, which xDrip+ does not
  declare; this app declares it. If nothing arrives, also enable "Broadcast through intents without
  permission" (xDrip+ `SendXdripBroadcast.java`).
- Extras used (xDrip+ `utilitymodels/Intents.java:9-16`, filled in `BroadcastGlucose.java`):
  `...Extras.BgEstimate` (double, mg/dL), `...Extras.BgSlopeName` (string), `...Extras.Time` (ms).
  The receiver logs the extra names of every broadcast (`adb logcat -s GlycoBridge`) to confirm them.
- The receiver is registered at runtime inside the foreground service (exported, because the sender
  is another app).
- Gadgetbridge must be installed; the publisher sends an explicit broadcast to its package
  (release or nightly). Mi Fitness must not compete for the band.

## Gadgetbridge cache and reconnection

Gadgetbridge keeps the latest weather and pushes it again, so the app does not republish:
`GenericWeatherReceiver` stores each accepted broadcast even when the device service is not running
(it only skips the push, lines 115-117); `WeatherRepository.setWeatherSpec` saves it to the cache
(`cache_weather` preference, default on); `XiaomiWeatherService` sends the cached weather when the
device connects and when the band requests it (subtype 3). A reading published while the band is out
of range therefore reaches the band on reconnection; its age is computed by the face from the
reading time, so it shows as stale or hidden. Caveat: Gadgetbridge must not be force-stopped, and
`cache_weather` must stay enabled for a restart of Gadgetbridge itself.

## Wire encoding

Glucose is bounded to 40-400 mg/dL on the wire. Values below 40 are sent as 40 and values above
400 as 400 (flags LOW / HIGH in the app); the face should show LOW at 40 and HIGH at 400.
No usable reading is sent as glucose 0 ("no data"). Unit tests cover bounds, every trend,
midnight UTC, month end and the check value.

## Debug build

The debug variant has two extra buttons: "Send test reading" (fake 123 Flat, now) and
"Open band app installer" (spike leftover).

## Build

```sh
android/scripts/fetch-xms-sdk.sh          # once: downloads the official AAR
cd android && ./gradlew testDebugUnitTest assembleDebug assembleRelease
```

The Android SDK location is read from `ANDROID_HOME` or `android/local.properties`
(`sdk.dir=...`, git-ignored). Outputs: `app/build/outputs/apk/{debug,release}/`.

## XMS SDK

The official AAR (`xms-wearable-lib_1.4_release.aar`) has no redistribution
license, so it is not in the repository. `fetch-xms-sdk.sh` downloads Xiaomi's
interconnect demo package, verifies the SHA-256 of the zip and of the AAR, and
installs the AAR into `app/libs/`. The build fails with a clear message if it is
missing.

## Signing

Debug and release builds are both signed with the owner key, read from
`android/keystore.properties` (git-ignored) with the keys `storeFile`,
`storePassword`, `keyAlias`, `keyPassword`. `storeFile` is resolved against
`android/`, then `android/app/`. Without the file, APKs are unsigned.

## Debugging

```sh
adb logcat -s GlycoBridge
```

### Signing troubleshooting

If the build reports `keystore password was incorrect` while the keystore file
is found, the usual cause is the properties syntax. `java.util.Properties`
treats `\`, `#`, `!`, `:` and `=` specially (escapes, comments, separators) and
keeps trailing spaces as part of the value. Escape them (`\\`, `\#`, ...) and
remove trailing spaces.

Fallback for local testing only: `./gradlew assembleDebug -PuseDefaultDebugKey=true`
signs the debug build with the standard Android debug key. The band
interconnect will reject it (signature mismatch); use the owner key for real tests.
