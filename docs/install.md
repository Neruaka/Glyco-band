# Installation guide (Band 9 Pro, Gadgetbridge route)

> [!WARNING]
> **Experimental project. This is not a medical device.**
> Never use it to make treatment decisions. The band shows no alarms: keep the alarms of your official CGM app and of xDrip+ turned on, on your phone.
> Data older than 10 minutes is flagged as stale, and beyond 30 minutes the value is no longer displayed.

This guide is for another owner of a Xiaomi Smart Band 9 Pro. It describes what has been done and observed on one setup. It has not been validated by anyone else, and several parts are marked as not tested yet. Read it fully before changing anything: a wrong move on the Mi Fitness side can factory-reset your band.

## How the route works

xDrip+ broadcasts each reading locally, the Glyco Bridge Android app receives it and publishes it to Gadgetbridge as weather data, Gadgetbridge pushes that to the band, and the watchface decodes it. Why this route and not a band app: [README](../README.md#history-why-there-is-no-band-app). The encoding is documented in [research/weather-channel.md](research/weather-channel.md).

## Tested setup

| Part | Version |
| --- | --- |
| Band | Xiaomi Smart Band 9 Pro, global firmware 2.1.58 |
| Mi Fitness | Mi Fitness mod 3.52.0i |
| Phone | Android 17 |
| xDrip+ | 805ba04-2026-03-01 |
| Gadgetbridge | 2026.11.1, installed from the F-Droid APK |

Other versions are not tested yet.

## Read this first

### Never unpair the band in Mi Fitness

Do not tap "Unpair" or "Remove device" in Mi Fitness, and do not clear its storage. Either one invalidates the band's key and forces a factory reset of the band (local watchfaces and data on the band are lost). Muting Mi Fitness (step 4) is enough.

### The key is a secret

Gadgetbridge needs the band's authentication key. Treat it like a password:

- do not paste it in an issue, a pull request, a chat or any file of this repository;
- type it into Gadgetbridge directly and do not keep a copy.

### What you lose and keep with Gadgetbridge

While the band is paired with Gadgetbridge, Mi Fitness does not manage it. Gadgetbridge replaces Mi Fitness; the two do not run side by side.

- **Observed:** Gadgetbridge connects, a made-up reading and then real readings reach the watchface.
- **Not tested yet:** step, heart rate and notification sync through Gadgetbridge over several days, and sleep history.
- **Lost or changed:** your Xiaomi cloud sync of activity data while Gadgetbridge is in charge, and anything else Mi Fitness provided (hypothesis: verify on your own setup before relying on it).
- **Weather:** the glucose encoding uses all the weather fields, so the band's weather is no longer usable. No other app may push weather to Gadgetbridge: it would overwrite the reading until the next one arrives.
- **Experimental support:** Gadgetbridge labels the Band 9 Pro as experimental, and some features may fail.

Before you start, let Mi Fitness sync fully. Anything not synced then may never reach Mi Fitness.

## Prerequisites

- The tested setup above, with the band already paired and working in Mi Fitness.
- A computer with `adb` and a USB cable or wireless debugging (used to read the key and install the APKs).
- xDrip+ already receiving your CGM data.
- The Glyco Bridge APK and the Orbit watchface `.face`, from the [Releases page](https://github.com/Neruaka/glyco-band/releases). You can also build them yourself (see [Build it yourself](#build-it-yourself)).

## Steps

1. **Sync Mi Fitness.** Open it, pull down on the main screen and wait until the sync finishes. Check that today's steps are there.
2. **Find the band key.** With the phone connected over `adb`, run:

   ```sh
   adb shell "grep -h -o -E '(encryptKey|token|authKey|huamiAuthKey)[\":= ]+[0-9a-fA-F]{32}' /sdcard/Android/data/com.xiaomi.wearable/files/log/*.log" | tail -n 1
   ```

   The key is the 32 hexadecimal characters at the end of the line. It worked on Mi Fitness mod 3.52.0i; on other versions it is not tested yet. If nothing is printed, check that `adb shell ls /sdcard/Android/data/com.xiaomi.wearable/files/log/` lists `.log` files. If there are none or they hold no key, another method exists (the Xiaomi Cloud Tokens Extractor, see the [Gadgetbridge documentation](https://gadgetbridge.org/basics/pairing/huami-xiaomi-server/)); it needs your Xiaomi account password in a third-party tool, so decide for yourself whether you accept that.
3. **Install Gadgetbridge.** Get the APK from [F-Droid](https://f-droid.org/packages/nodomain.freeyourgadget.gadgetbridge/). If the phone browser blocks the download or install ("App blocked to protect your device"), download the APK on your computer and install it with `adb install <file>.apk`.
4. **Mute Mi Fitness.** Settings, Apps, Mi Fitness, Force stop. In the same screen, Permissions, Nearby devices, Don't allow. Then Settings, Notifications, Device & app notifications (notification access), Mi Fitness, off. Do not unpair and do not clear storage.
5. **Pair the band in Gadgetbridge.** Open it and grant what it asks (Nearby devices, notifications, notification access, battery unrestricted). Tap the **+** button (Connect new device) and pick the Smart Band 9 Pro. If it says the device is already bound in Android settings, tap OK first. Only if pairing then fails, forget the band in Android's Bluetooth settings (this is the Android bond, not the Mi Fitness pairing; that this does not reset the band is a hypothesis).
6. **Enter the key** as `0x` followed by the 32 characters and accept the Bluetooth pairing request if Android shows one. Wait for the device card to show Connected.
7. **Check the basics.** Use Synchronize on the device card and see whether steps and heart rate appear; send a test notification. Gadgetbridge support for this band is experimental.
8. **Install Glyco Bridge** (APK from the Releases page, or your own build). Install it with `adb install -r <file>.apk` or from the phone. Open it, tap START and check that it reports Gadgetbridge as installed.
9. **Configure xDrip+.** Settings, Inter-app settings, **Broadcast locally**, on. If the Glyco Bridge shows no reading after the next sensor value (about 5 minutes), also enable the option to broadcast through intents without permission in the same menu.
10. **Install the watchface.** Copy the `.face` file to the phone. In Gadgetbridge, open the band's **App Manager**, tap **+**, pick the file, confirm the risk prompt and install. Then select the face on the band.
11. **Verify.** Wait for a new reading. The watchface should show the value, the trend arrow and the data age. Compare the value with xDrip+. If they differ, trust xDrip+ and see [Troubleshooting](#troubleshooting).

### Known limitations

- Sleep shows `--` until data is available. With data, the duration is correct, and tapping the sleep item opens the band's sleep page (both confirmed on the band with Orbit).
- The language and date format are not yet configurable.
- Gadgetbridge support for the Band 9 Pro is experimental; steps, heart rate and notification sync over several days are not fully verified.
- Glyco Bridge accepts the xDrip+ broadcast, so another app installed on the phone could send it a false reading: install only apps you trust, and remember this is a comfort display where xDrip+ remains the reference.
- The face knows only the day of the month, not the month: a reading left without any update for exactly one month, at the same day and time, would be taken as recent (unlikely, since Glyco Bridge resends a reading every 5 minutes; see [research/weather-channel.md](research/weather-channel.md)).

## Build it yourself

You need your own signing key. Do not reuse anyone else's, and never commit your keystore or its passwords.

1. Install a JDK 21 and the Android SDK command-line tools; set `ANDROID_HOME` or put `sdk.dir=...` in `android/local.properties`.
2. Create a keystore (`keytool -genkeypair ...`) and put its location and credentials in `android/keystore.properties` with the keys `storeFile`, `storePassword`, `keyAlias`, `keyPassword`. Both files are git-ignored. Without them the APKs are unsigned.
3. Fetch the Xiaomi SDK archive used at build time, then build:

   ```sh
   android/scripts/fetch-xms-sdk.sh
   cd android && ./gradlew testDebugUnitTest assembleDebug assembleRelease
   ```

   APKs are written to `android/app/build/outputs/apk/`. See [android/README.md](../android/README.md) for details, including signing troubleshooting.
4. The watchface is built from `watchface/` with the EasyFace command-line compiler on Windows. Instructions: [watchface/README.md](../watchface/README.md) and [research/easyface-cli.md](research/easyface-cli.md).
5. Run `./scripts/verify.sh` to run the test suites.

## Troubleshooting

| Symptom | Things to check |
| --- | --- |
| No value on the watchface | Is Gadgetbridge connected to the band (device card says Connected)? Is Glyco Bridge started (START)? Is "Broadcast locally" on in xDrip+? Does `adb logcat -s GlycoBridge` show incoming broadcasts? |
| xDrip+ readings never reach the app | Enable the option to broadcast through intents without permission in xDrip+ (Settings, Inter-app settings). Then wait for the next sensor value. |
| Value shown as stale or dimmed | The last reading is older than 10 minutes. Check the sensor, xDrip+, the phone's Bluetooth link to the band and battery optimization for Glyco Bridge and Gadgetbridge. After 30 minutes the value is hidden by design. |
| `---` on the watchface | The face could not read or decode the data ("no data"). Check that Gadgetbridge is connected and that Glyco Bridge has sent a reading. |
| `LOW` or `HIGH` | Values are bounded to 40 to 400 mg/dL on the wire: 40 is shown as LOW and 400 as HIGH. Check the exact value in xDrip+. |
| Value wrong or missing after a while | Another app may be pushing weather to Gadgetbridge and overwriting the reading. Stop it; the next reading restores the display. |
| Gadgetbridge shows an error about weather data | The app sent malformed data; update both apps to the same release. |
| Pairing fails in Gadgetbridge | Re-check that the key is `0x` plus 32 characters; see step 5 for the "already bound" case. |

## Return to Mi Fitness

Not tested yet; the following is a hypothesis.

1. In Gadgetbridge, disconnect the band, force-stop Gadgetbridge and revoke its Nearby devices permission.
2. Give Mi Fitness back its Nearby devices permission and notification access, then open it.
3. Mi Fitness should reconnect to the band, which stays bound to your account. If it asks to pair again, stop and ask in an issue before going further: that would mean the band is being reset.
