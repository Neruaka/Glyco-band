# Fallback data channels from the phone to a Lua watchface (no band app)

Status date: 2026-12-06. Facts come from reading the Mi Fitness mod 3.52.0i APK offline (same copy as in
`hidden-installer.md`), the EasyFace device table, community Lua samples and Gadgetbridge sources.
Nothing was run on the band for this note.

## Question

If no band app can run (see `gate1-crash.md`), which channel can carry a glucose reading from the phone to
a Lua watchface while Mi Fitness stays the band's companion? For each channel:

- latency and reliability;
- whether Lua can read it (exact data source or file);
- confidence;
- how to test it with a Lua probe.

## Short answer (ranked by chance of success)

| # | Channel | Phone side | Lua side | Verdict |
| --- | --- | --- | --- | --- |
| 1 | **Weather, pushed by Gadgetbridge** (instead of Mi Fitness) | Any app sends the `ACTION_GENERIC_WEATHER` broadcast; Gadgetbridge forwards it to the band (temperature, humidity, AQI, UV, pressure, condition) | `dataman` weather sources exist for the 9 Pro: temp `2031`, humidity `2831`, AQI `5031`, UV `7831` | Best odds, but it **replaces Mi Fitness**. Push: likely. Lua read on 9 Pro: hypothesis |
| 2 | **Notification relayed by Mi Fitness** | Our app posts a normal (not ongoing, not progress, not media) notification "142 →" | No `dataman` source for notifications. Readable only if the band keeps them in a file that Lua can open | Relay: confirmed (code). Lua read: hypothesis, unlikely |
| 3 | Weather, pushed by Mi Fitness | Not possible to inject: Mi Fitness fetches weather from its server by location key | Same weather sources as #1 | Not feasible (likely) |
| 4 | Music title (MediaSession) | Our app would publish a media session with title "142 →" | No `dataman` source | Not found; hypothesis |
| 5 | Alarm time | No API: only the Mi Fitness UI sets band alarms | `AlarmHour` `0851` / `AlarmMinute` `1051` are readable | Not feasible without UI automation; also a real alarm, which conflicts with the "no alarm" rule |
| 6 | Calendar | Mi Fitness reads `content://com.android.calendar/events`, but only from training-plan and React Native modules | No source | Not found for Vela bands |
| 7 | Re-installing a face with the value baked in | Proven install route (CP-04), but it needs taps on the uploader page every time | n/a | Rejected (manual, slow, heavy on BLE) |

- **Recommendation:** the only automatic channel found that Lua can read for sure is **weather**, and only
  if **Gadgetbridge** replaces Mi Fitness. That is a project decision for the owner:
  - lost: Mi Fitness health sync to the phone;
  - kept: steps, sleep and battery, which the band itself still measures;
  - also needed: the band's auth key.
- With Mi Fitness kept, the only automatic relay is notifications, and reading them from Lua is unproven.

## Details per channel

### 1. Weather through Gadgetbridge

- **Phone side:**
  - Gadgetbridge declares the action `nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER`
    (`AndroidManifest.xml:775`, `externalevents/GenericWeatherReceiver.java:48`).
  - `XiaomiWeatherService.java:305-352` sends:
    - temperature (`getCurrentTemp() - 273`, "℃");
    - humidity (%);
    - wind (Beaufort + direction);
    - UV (rounded int);
    - AQI (int ≥ 0);
    - pressure;
    - today's min/max;
    - a publication timestamp.
  - `MiBand9ProCoordinator` exists (experimental).
- **Lua side:**
  - The 9 Pro block of EasyFace `DeviceInfo.db` (lines 1334-1463) lists:
    - `3031` Weather type, `2031` Weather temp (C), `1831` CurrentTemperatureFeel;
    - `2831` CurrentHumidity, `5031` CurrentAQI, `5831` CurrentAQI Level, `7831` CurrentUVIndex;
    - `1832`/`2032` today max/min.
  - These IDs are the byte-swapped `dataman` IDs of the 8 Pro list (`MiBand8Pro/dataman_dataSrc_list.txt`):
    `0x3120 weatherCurrentTemperature`, `0x3128 weatherCurrentHumidity`,
    `0x3150 weatherCurrentAirQualityIndex`, `0x3178 weatherCurrentUVIndex`.
    The same mapping was shown for sleep in `lua-watchface.md`.
- **Encoding idea** (hypothesis, ranges unverified on the band):
  - AQI = glucose in mg/dL (AQI is usually 0-500);
  - temperature = trend code;
  - humidity = a rolling counter 0-99.
  - The counter lets the face detect a fresh push even when the glucose value repeats. The face then
    stamps `os.time()` in its `dataman.subscribe` callback to compute the data age.
- **Latency:** seconds after the broadcast (likely). **Reliability:** depends on Gadgetbridge staying alive
  in the background.
- **Risks:**
  - the band may clamp or ignore out-of-range values;
  - the band's own weather screen shows the fake weather;
  - after Mi Fitness is removed, the XMS route is gone for good.

### 2. Notifications through Mi Fitness

- `com.xiaomi.fitness.notify.BaseNotifySyncService.handleNotificationPosted` (3.52.0i) drops a
  notification, logging the reason, when it is:
  - ongoing (`"ongoingNotification"`, unless it is an incoming call);
  - a progress notification (`"progressNotification"`);
  - a media notification (`"mediaNotification"`);
  - a group summary;
  - a Mi Health glucose-abnormal notification (`"miHealthGlucoseAbnormalNotification"`).
  - An ordinary notification from a selected app is forwarded.
- So our app must post a **new, non-ongoing** notification for each reading. The band most likely
  vibrates and lists each one, which is noisy every 5 minutes (hypothesis). Mi Fitness lets the user pick
  which apps are relayed (`NotifySelectAppActivity`).
- **Lua side:** no notification source in the 8 Pro `dataman` list (118 entries) or the 9 Pro EasyFace
  block. No community Lua sample reads notifications. The only remaining way is a file on `/data`:
  **not found**.
- **Latency:** seconds (likely).

### 3. Weather through Mi Fitness

- `com.xiaomi.fitness.sync.weather.SyncWeatherManagerImp` requests the location, then fetches weather from
  the server by location key (`WeatherSetting.getLocationKey`, `updateWeatherSettings`). Even
  `syncWeatherToDeviceForTest` takes latitude/longitude, not values.
- The only content provider string related to weather is `"com.miui.weather2"` (class `mit$a`). No public
  interface lets another app supply the values. **Not feasible** (likely).

### 4. Music

- Mi Fitness has a `devicesettings/bluttooth/music` package (music file push and lists). The notification
  relay filters out media notifications.
- No `dataman` source for track info. A `MediaSession` relay to the band was not traced in the bytecode:
  **not found**.

### 5-7. Alarm, calendar, face reinstall

See the table. Alarm sources are readable from Lua, but nothing outside the Mi Fitness UI can set them.
Calendar sync to Vela bands was not found in the bytecode. Reinstalling a face needs the owner's taps
on the uploader page.

## Confidence

| Claim | Level |
| --- | --- |
| Mi Fitness drops ongoing/progress/media notifications and forwards ordinary ones | confirmed (bytecode) |
| No notification or music source in `dataman` (8 Pro list, 9 Pro EasyFace block) | confirmed (files) |
| Weather sources exist for the 9 Pro in EasyFace | confirmed (file) |
| Their `dataman` names on 9 Pro equal the 8 Pro names | hypothesis |
| Gadgetbridge pushes arbitrary weather values to a Band 9 Pro | likely |
| A third-party app can inject weather into Mi Fitness | not feasible (likely) |
| Lua can read relayed notifications from a file | hypothesis (unlikely) |

## How to test with a Lua probe

1. **Weather names (no Gadgetbridge needed):**
   - A face calls `dataman.subscribe` on:
     - `weatherCurrentTemperature`;
     - `weatherCurrentHumidity`;
     - `weatherCurrentAirQualityIndex`;
     - `weatherCurrentUVIndex`.
   - In each callback it prints the value and `os.time()` on screen.
   - Compare the values with the weather shown in Mi Fitness. Same values → names confirmed on the 9 Pro.
2. **Notification storage:**
   - From the probe, run `io.popen("ls /data")` and list the subfolders whose names suggest messages or
     notifications.
   - Then send one test notification from the phone and list them again, to spot a file that changed.
   - Read only; candidate names are unknown.
3. **Gadgetbridge weather (only if the owner accepts replacing Mi Fitness, maybe on a test basis):**
   - Send `ACTION_GENERIC_WEATHER` with a dummy AQI of 142.
   - Check that the probe shows 142, and measure the delay.
