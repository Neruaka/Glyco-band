# Android companion app

Kotlin app that pushes glucose readings to the band app through the Xiaomi XMS
wearable SDK (via the Mi Fitness mod). Package: `com.neruaka.glycoband`
(must match the band app package and be signed with the same key).

Current state: spike. `BridgeService` sends a fake reading (123 mg/dL) every
30 s; the xDrip+ receiver comes in a later phase.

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
