# Moving the Band 9 Pro from Mi Fitness to Gadgetbridge (fallback A)

Status date: 2026-12-06. Procedure written from sources; **nothing has been run**. Target setup:

- Smart Band 9 Pro, global firmware 2.1.58;
- Mi Fitness mod 3.52.0i (`com.xiaomi.wearable`);
- Pixel 9 Pro XL on Android 17;
- Gadgetbridge 2026.11.1 (latest Codeberg tag; the F-Droid build follows the tags).

## Question

How do we move the band to Gadgetbridge **without unpairing it in Mi Fitness**? This covers:

- the auth key;
- muting Mi Fitness;
- pairing;
- checks;
- face install;
- going back;
- risks;
- the adb test broadcast for the weather channel.

## Short answer

- **Auth key:** Gadgetbridge only takes a key typed by hand: 32 hex characters, or `0x` + 32. It has
  **no Xiaomi login**. Confidence: **confirmed**.
  - The mod has **no screen that shows the key**: not found in the bytecode.
  - The documented no-root way is to search the Mi Fitness log files with
    `adb shell`. The logs live in `/sdcard/Android/data/com.xiaomi.wearable/files/log/` (confirmed in
    3.52.0i: `Logger.getLogFilePath` uses `getExternalFilesDir("log")`, with the file prefix `XiaomiFit` and
    the suffix `.log`).
  - Whether 3.52.0i really writes the key there is a **hypothesis**. Gadgetbridge says "there are reports".
  - Fallback: the Xiaomi Cloud Tokens Extractor. It needs the owner's Xiaomi password on their PC.
- **The key is a secret.** The owner extracts it and types it into Gadgetbridge directly. It never goes
  into the repo, a checkpoint answer or a message.
- **Muting Mi Fitness:** force-stop it and revoke its Nearby devices and Notification access
  permissions. Do **not** unpair the band in Mi Fitness and do **not** clear Mi Fitness data; either
  would invalidate the key.
- **Faces:** Gadgetbridge installs `.face`/`.bin` files from **App Manager → + button**, or from
  **File Installer**. The mod's uploader is no longer needed. Confidence: **likely** (support is
  experimental for the 9 Pro).
- **Going back:** disconnect Gadgetbridge, restore the Mi Fitness permissions, open Mi Fitness. No reset is
  expected, because the band stays bound to the account. Confidence: **hypothesis**.

## Procedure (owner, click by click)

Before starting:
- open Mi Fitness once, let it sync the band fully, and check that today's steps and last night's sleep
  are there;
- then wait for the team to say go.

### A. Get the auth key (WSL terminal on the PC, phone connected with adb)

1. Make sure Mi Fitness has just connected to the band (step above), so a fresh log exists.
2. Run this command. It prints only the last matching key, and only on your screen:

   ```sh
   adb shell "grep -h -o -E '(encryptKey|token|authKey|huamiAuthKey)[\":= ]+[0-9a-fA-F]{32}' /sdcard/Android/data/com.xiaomi.wearable/files/log/*.log" | tail -n 1
   ```

   - This is the Gadgetbridge pattern, with `[[:xdigit:]]` written as `[0-9a-fA-F]` for the phone's
     `grep`.
   - Keep only the 32 hex characters at the end.
   - Do not save them in any file of the project.
3. If nothing is printed:
   - check that the folder is readable: `adb shell ls /sdcard/Android/data/com.xiaomi.wearable/files/log/`;
   - if it lists `.log` files but no key, the mod does not log it: stop, and tell the team "no key in the
     logs". The fallback is the Xiaomi Cloud Tokens Extractor
     (<https://github.com/PiotrMachowski/Xiaomi-cloud-tokens-extractor>). It needs your Xiaomi password;
     that decision is yours.

### B. Mute Mi Fitness (phone)

1. Settings → Apps → Mi Fitness → **Force stop**.
2. Same page → Permissions → **Nearby devices** → Don't allow.
3. Settings → Notifications → Device & app notifications → Mi Fitness → turn off (notification access).
4. Do **not** tap "Unpair" / "Remove device" in Mi Fitness. Do **not** use "Clear storage".

### C. Install and pair Gadgetbridge

1. Install Gadgetbridge from F-Droid (package `nodomain.freeyourgadget.gadgetbridge`).
2. Open it and grant what it asks for: Nearby devices, Notifications, Notification access,
   Battery → Unrestricted.
3. Tap **Connect new device**. The scan should list **Xiaomi Smart Band 9 Pro XXXX**.
   - Gadgetbridge matches the name `^Xiaomi Smart Band 9 Pro [0-9A-F]{4}$`.
   - The entry carries an **EXPERIMENTAL** label. That label is only shown; it does not hide the device
     (`adapter/DeviceCandidateAdapter.java:100`).
4. If it shows **Already bound** ("This device is already bound in Android settings, which can make
   pairing fail…"):
   - tap OK first;
   - only if pairing then fails: Android Settings → Connected devices → the band → **Forget**.
     This is the Android Bluetooth bond, not the Mi Fitness pairing.
   - Hypothesis: forgetting it there does not reset the band.
5. Type the auth key with the `0x` prefix (`0x` + 32 hex) and confirm. Accept the Bluetooth pairing
   request if Android shows one.
6. Wait until the device card shows **Connected**. The band clock is set by Gadgetbridge on connect
   (hypothesis).

### D. Checks (same day)

1. Device card → **Synchronize**. Steps appear in the activity chart.
2. The next morning: last night's sleep, with REM/awake if the band recorded them.
3. Heart rate chart filled. Optional: a manual HR measurement from the card.
4. Send yourself a test message from another app; it must appear on the band.
5. Battery level shown on the device card.

### E. Install a face from Gadgetbridge

1. Copy the `.face` file to the phone (the plain EasyFace output; no zip needed).
2. Device card → **App Manager** → **+** button → pick the file. Or use **File Installer** from the file
   manager's "Open with".
3. Gadgetbridge shows a preview check against 230×328, then **I understand the risk, install anyway** →
   install.

### F. Go back to Mi Fitness (if needed)

1. Gadgetbridge → device card → **Disconnect**. Then Settings → Apps → Gadgetbridge → Force stop, and
   revoke its Nearby devices permission.
2. Give Mi Fitness back Nearby devices and notification access, then open it.
3. It should reconnect to the already-bound band. If it asks to **pair again**, stop: that would mean a
   reset. Report to the team.

## Test broadcast for the weather probe (v4)

Exact extras, read in `externalevents/GenericWeatherReceiver.java` (tag 2026.11.1):

- action `nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER` (line 48);
- string extra `WeatherJson`, a JSON object (lines 50, 86-95);
- optional extras: `WeatherSecondaryJson` (JSON array) and `WeatherGz` (gzipped JSON array, byte array —
  cannot be sent with `am`).
- The band is updated only if Gadgetbridge's service is running (lines 115-117), so the device must be
  connected.

Dummy values from `weather-channel.md`: hour 14, minute 20, day 6, glucose 123, trend 4, check 14.

```sh
adb shell "am broadcast -a nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER -p nodomain.freeyourgadget.gadgetbridge --es WeatherJson '{\"timestamp\":1796569200,\"location\":\"G\",\"currentTemp\":287,\"currentHumidity\":20,\"uvIndex\":4,\"todayMaxTemp\":279,\"todayMinTemp\":287,\"airQuality\":{\"aqi\":123}}'"
```

- `-p` makes the broadcast explicit. Android 8+ does not deliver implicit broadcasts to manifest
  receivers. The receiver is `exported="true"` (`AndroidManifest.xml:764-770`).
- Expected: `Broadcasting: Intent { … }` then `Broadcast completed: result=0`.
- If Gadgetbridge rejects the JSON, it shows the toast "Gadgetbridge received broken or incompatible
  weather data" (line 119).

## Risks

| Risk | Likelihood | Mitigation |
| --- | --- | --- |
| Unpairing in Mi Fitness or clearing its data invalidates the key and resets the band (factory settings, local faces and data lost) | certain if done | Never do it; step B lists only safe actions |
| Activity not yet synced to Mi Fitness is fetched by Gadgetbridge and never reaches Mi Fitness | likely | Full Mi Fitness sync just before step B |
| Mi Fitness reconnects in the background and conflicts | likely if permissions stay | Step B (force stop + Nearby devices off) |
| The key is not in the 3.52.0i logs | hypothesis | Cloud extractor (owner's decision) |
| Android 17 forbids `adb shell` reading `Android/data` | hypothesis | `adb shell ls` in step A.3 shows it at once |
| 9 Pro support is experimental: some features fail | likely for some features | Step D checks; going back is step F |
| Data on the band (custom faces, alarms) changes after the switch | hypothesis, low | Note the installed faces before the switch |
| The auth key leaks | — | The owner types it directly; never in the repo, checkpoints or messages |
| The band asks to pair again when going back to Mi Fitness (= reset) | hypothesis, low | Stop at step F.3 and report |

## Evidence

| Fact | Source |
| --- | --- |
| Gadgetbridge Xiaomi auth key: hand-typed; 32 chars, `0x` + 32, or numeric; help URL = server pairing page | `devices/xiaomi/XiaomiCoordinator.java:93-125`, `getBondingStyle()` = `BONDING_STYLE_REQUIRE_KEY` (line 306-307); `activities/AuthKeyActivity.kt` |
| No Xiaomi account login for wearables in Gadgetbridge (login code exists only for scooters and external services) | `grep -rli "login\|account.xiaomi.com"` over the Gadgetbridge sources |
| Log locations and search fields; "Accessing the logs does not require root"; Termux cannot read them on stock Pixel ROMs; cloud extractor; "Do not unpair the watch from the vendor app"; "remove all permissions from the vendor app or uninstall it" | <https://gadgetbridge.org/basics/pairing/huami-xiaomi-server/> |
| Mi Fitness 3.52.0i log directory: `Logger.getLogFilePath` → `getExternalFilesDir("log")` (fallback: `getFilesDir()`); strings `"XiaomiFit"`, `".log"` | `com.xiaomi.fitness.common.log.Logger` (dex 9, @645bac), offline dexdump |
| Mi Fitness logs at INFO level in release builds (level 4 unless debug) | `Logger.init` (dex 9) |
| The mod has only internal `toString()` methods with `authKey`/`huamiAuthKey` (`DeviceInfo`, `BindRequestData`, `DeviceInfoExt`), and no UI string that shows a key | dexdump string search, 3.52.0i |
| Device name pattern, experimental, BT classic, preview 230×328 | `devices/xiaomi/watches/MiBand9ProCoordinator.java` |
| "Already bound" dialog text | Gadgetbridge `res/values/strings.xml` (tag 2026.11.1) `unbind_before_pair_message`; default `suggestUnbindBeforePair()` = true (`AbstractDeviceCoordinator.java:817-819`) |
| App Manager "+" opens a document picker for any file when flashing is supported (`supportsFlashing` = true for Xiaomi) | `activities/appmanager/AppManagerActivity.java:110-117`; `XiaomiCoordinator.java:241-242` |
| Face install: header check, preview-size check, confirmation "I understand the risk, install anyway" | `devices/xiaomi/XiaomiInstallHandler.java:84-148`; `strings.xml` `watchface_install_confirm_risk` |
| Weather receiver extras and behaviour | `externalevents/GenericWeatherReceiver.java:48-120` (tag 2026.11.1) |

## How to verify

- Step A.2 prints a 32-hex key → the log method works on 3.52.0i (confirms the hypothesis).
- Step C.6 shows Connected, and step D passes → the switch works.
- Probe v4 shows AQI 123 after the broadcast → the weather path works end to end.
- Step F works without re-pairing → going back is safe (confirms the hypothesis).
