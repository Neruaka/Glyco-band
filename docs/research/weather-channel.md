# Fallback A: carrying a glucose reading in Gadgetbridge weather data

Status date: 2026-12-06. Paper design only; nothing is coded or tested. Sources: Gadgetbridge tag
`2026.11.1` (commit `0a56a2c`), probe v3 output on the owner's Band 9 Pro (CP-06), the EasyFace 4.51
device table, and Gadgetbridge documentation. All values in examples are dummy values.

## Question

1. Exactly how does Gadgetbridge push weather to a Xiaomi Vela band?
   - which protobuf fields, ranges, rounding;
   - when it sends;
   - how another app supplies the weather.
2. What is a safe encoding for:
   - glucose (40–400 mg/dL);
   - trend (7 values + none);
   - **the reading time**, so the face can apply the rule ">10 min = stale, >30 min = hidden"?
   It must survive stale resends, disconnections and real weather updates.
3. With Gadgetbridge on a global Band 9 Pro:
   - what does the owner lose and keep?
   - do custom faces still install?
   - how to go back to Mi Fitness?

## Short answer

- **Path:** an app sends an explicit broadcast `nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER`
  with a JSON `WeatherSpec`. Gadgetbridge stores it (and caches it on disk), then sends three protobuf
  commands of type 10:
  - *current* (subtype 0);
  - *daily forecast* (1);
  - *hourly forecast* (2).
  It sends them on each broadcast, on reconnect, and when the band asks. Confidence: **confirmed (source)**.
- **Fields the band really exposes to Lua** (probe v3):
  - current: `Temperature`, `Humidity`, `Weather` (condition), `AirQualityIndex`, `UVIndex`, `Pressure`;
  - forecast: `TodayMax`, `TodayMin`.
  - Every value is read as **raw = value × 256**: 768 → 3, 20480 → 80, 16896 → 66, −512 → −2.
  - At least 32 bits: Pressure raw is 265728.
  - Confidence: **likely** (one sample, every field consistent).
- **Proposed encoding.** Only integer fields, each kept inside its natural weather range:

  | Band field (dataman) | Gadgetbridge JSON key | Carries | Range sent |
  | --- | --- | --- | --- |
  | `weatherCurrentAirQualityIndex` | `airQuality.aqi` | glucose mg/dL, `0` = no reading | 0, 40–400 |
  | `weatherCurrentUVIndex` | `uvIndex` | trend code (table below) | 0–7 |
  | `weatherCurrentTemperature` | `currentTemp` (Kelvin, Gadgetbridge subtracts 273) | **hour** of the reading, local time | 0–23 |
  | `weatherCurrentHumidity` | `currentHumidity` | **minute** of the reading | 0–59 |
  | `weatherTodayTemperatureMax` | `todayMaxTemp` (Kelvin) | **day of month** of the reading | 1–31 |
  | `weatherTodayTemperatureMin` | `todayMinTemp` (Kelvin) | check value `(g + 7·t + 3·h + m + d) mod 41` | 0–40 |

  - Precision: glucose to 1 mg/dL, time to 1 minute; the date tells readings up to about a month apart.
  - The face computes the age itself, with `os.time()`.
  - Values that fail the check are ignored, so a real weather update can never show up as glucose.
  - Confidence: **hypothesis** until a probe shows the band keeps these values unchanged.
- **Gadgetbridge on the 9 Pro** (experimental device):
  - **Keeps:** steps, sleep (with REM/awake), heart rate and resting HR, SpO2, stress, notifications,
    calls, music info, alarms, calendar, weather.
  - **Can install `.face`/`.bin` faces itself**, so the mod's uploader is no longer needed.
  - **Loses:** Mi Fitness cloud sync and history, the mod catalogue, the XMS route, and Mi Fitness
    features that Gadgetbridge does not have.
  - Mi Fitness must have no permissions or be uninstalled while Gadgetbridge runs.
  - The band must **never be unpaired** in Mi Fitness. Unpairing invalidates the key, and on this band it
    also means a factory reset.
- **Going back to Mi Fitness without a reset:** probably yes — reconnect Gadgetbridge off, restore Mi
  Fitness permissions, open it. The band stays bound to the same Xiaomi account. Confidence: **hypothesis**
  (not documented).

## 1. Gadgetbridge weather path (tag 2026.11.1)

### Third-party input

`externalevents/GenericWeatherReceiver.java`:

- Line 48: action `nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER`.
- Line 50: extra `WeatherJson`, a JSON object. Lines 49 and 51 add the alternatives `WeatherGz` (gzipped
  JSON array) and `WeatherSecondaryJson`.
- The receiver is `exported="true"` (`AndroidManifest.xml:764-770`).
  - Since Android 8, manifest receivers do not get implicit broadcasts. The sender must call
    `setPackage("nodomain.freeyourgadget.gadgetbridge")` (or the nightly package name).
  - Confidence: **likely**. This is the general Android rule; it was not tested here.
- Lines 115-117: the band push happens only if `DeviceCommunicationService` is already running.
  Otherwise the data is only stored.
- Lines 126-150, `weatherFromJson` keys:
  - **current:** `timestamp` (Unix s, default now), `location`, `currentTemp` (int, **Kelvin**),
    `todayMinTemp`, `todayMaxTemp` (Kelvin), `currentCondition`, `currentConditionCode` (OpenWeatherMap
    code), `currentHumidity` (int);
  - **wind, sky and pressure:** `windSpeed`, `windDirection`, `uvIndex` (float), `precipProbability`,
    `dewPoint`, `pressure` (float, hPa), `cloudCover`, `visibility`;
  - **sun and moon:** `sunRise`, `sunSet`, moon fields;
  - **position and extras:** `latitude`, `longitude`, `feelsLikeTemp`, `isCurrentLocation`, `airQuality`
    (object, `aqi` int, line 219), `forecasts[]`, `hourly[]`.
  - Missing keys default to 0, or −1 for the AQI fields.
- `model/weather/Weather.kt:12-17`: `setWeatherSpec` stores the list and saves it to a disk cache
  (`cacheManager?.save`). The cache is resent later (see below).

### Band output

`service/devices/xiaomi/services/XiaomiWeatherService.java`, protobuf
`GBProtobufGenerator/src/main/proto/xiaomi/wear_weather.proto`.

- **Command type 10.** Subtypes are listed at lines 69-78: 0 current, 1 daily, 2 hourly, 3 the band
  requests conditions, 5-8 locations, 10 prefs.
- **Current** (`sendCurrentConditions`, lines 304-328). The proto `WeatherCurrent` has fields 1-9, with
  values in `WeatherUnitValue{unit, sint32 value}`:
  - `weatherCondition` = `convertOwmConditionToXiaomi(code)`: a lossy mapping, **do not use for data**;
  - `temperature` = `currentTemp − 273`, unit "℃";
  - `humidity` = `currentHumidity`, "%";
  - `wind` = Beaufort value, unit = direction;
  - `uv` = `Math.round(uvIndex)` (comment line 317: "seems to be displayed with a decimal point");
  - `aqi` = `aqi` if ≥ 0, else 0;
  - `pressure` = `pressure * 100f` (float, so Pa). The band's own value from Mi Fitness reads as 1038,
    so the unit the band expects is uncertain: **do not use**;
  - `metadata.publicationTimestamp` = ISO string of `timestamp`. No data source exposes it to Lua: **not found**.
- **Daily forecast** (lines 330-387). The first entry is rebuilt from the current spec:
  - `temperatureRange.from = todayMaxTemp − 273`, `to = todayMinTemp − 273`;
  - `aqi`;
  - `sunriseSunset` (ISO strings).
  - Up to 6 more days follow.
  - Status 1 from the band = "Daily forecasts not supported" (line 121). The probe shows `TodayMax/Min`,
    so the 9 Pro accepts it (at least from Mi Fitness).
- **Hourly forecast** (lines 389-418): up to 23 entries; it can be left empty.
- **Triggers:**
  - (a) every accepted broadcast → `onSendWeather()` (lines 424-435). With a single location it sends
    "add location" + current + daily + hourly;
  - (b) on connect, `initialize()` → "get weather locations" → cached weather is sent (lines 584-594);
  - (c) on band request (subtype 3) → the cached spec is resent (lines 522-562).
  - There is no timer: the frequency is the frequency of our broadcasts.
- **Multiple locations:** at most 5 are sent (line 443). Location key = `"accu:" + |hash(name)| % 1e6`
  (line 279). Use **one** fixed location name.
- **Units:** `setMeasurementSystem` sends Celsius/Fahrenheit from the Gadgetbridge app setting (lines
  498-520). Keep **Celsius**: the probe reads `weatherTemperatureUnit=0`, and the Celsius sources.

### Ranges and rounding

- JSON ints → `sint32` on the wire, with no clamping in Gadgetbridge.
- The band then stores value × 256 in at least 32 bits (probe), so the stored value itself is not the
  limit.
- The unknown is whether the firmware **clamps** values outside its normal weather ranges, or rejects
  the whole message. The encoding therefore keeps every field inside a believable range: AQI ≤ 500,
  UV 0–11, temperatures −40…50, humidity 0–100. Confidence: **hypothesis**.

## 2. Encoding

### Trend codes (UV field)

| Code | Trend |
| --- | --- |
| 0 | none / unknown |
| 1 | DoubleDown |
| 2 | SingleDown |
| 3 | FortyFiveDown |
| 4 | Flat |
| 5 | FortyFiveUp |
| 6 | SingleUp |
| 7 | DoubleUp |

### Phone side (per new reading, every ~5 min)

Build one `WeatherJson` with a fixed `location` (e.g. `"G"`) and `timestamp` = reading time (Unix s):

```json
{"timestamp": 1796569200, "location": "G",
 "currentTemp": 287, "currentHumidity": 20, "uvIndex": 4,
 "todayMaxTemp": 279, "todayMinTemp": 287,
 "airQuality": {"aqi": 123}}
```

Example values: hour 14 (287 − 273), minute 20, day 6 (279 − 273), dummy glucose 123, trend Flat (4).
Check value: (123 + 28 + 42 + 20 + 6) mod 41 = 219 mod 41 = 14, so `todayMinTemp` = 273 + 14 = 287.

- The hour, minute and day come from the **reading time**, not the send time.
- If there is no reading, send `aqi` 0 with the time of the last attempt. The face then shows "no data".
- Send it explicitly to the Gadgetbridge package.
- Install no other weather provider in Gadgetbridge (for example Breezy Weather). It would overwrite
  the fields.

### Face side (Lua)

1. Read each field. Hypothesis: `dataman.subscribe` fires on change, so also re-read the last values on
   a 30 s `lvgl.Timer`.
2. Decode: `v = math.floor(raw / 256 + 0.5)` for non-negative values. Use rounding that handles the
   sign for the min/max temperatures.
3. Validate:
   - `g == 0 or 40 <= g <= 400`, `0 <= t <= 7`;
   - `0 <= h <= 23`, `0 <= m <= 59`, `1 <= d <= 31`;
   - `(g + 7*t + 3*h + m + d) % 41 == c`.
   - On failure, show "no data" (never a number).
4. Reading time:
   - start from `now = os.date("*t")` and take `{year=now.year, month=now.month, day=d, hour=h, min=m}`;
   - if `d > now.day`, use the previous month;
   - then `ts = os.time(that)` and `age = os.time() - ts`.
5. Display:
   - `age < -120` → "no data" (clock problem);
   - `age > 30 min` → value hidden;
   - `age > 10 min` → value shown as stale;
   - otherwise normal.

### Cases

| Case | What happens | Result |
| --- | --- | --- |
| Gadgetbridge resends cached weather on reconnect or on band request | Same fields, same reading time | Correct age, shown stale or hidden |
| Phone or Gadgetbridge stops; the band keeps the last weather | Fields unchanged; age grows with `os.time()` | Stale after 10 min, hidden after 30 min |
| Disconnected for exactly one day or more | Day-of-month differs from today | Correct up to ~28 days; older (same day next month) would look fresh; any interruption that long also means the band clock and data are suspect (hypothesis, rare) |
| Real weather arrives (another provider, or Mi Fitness after switching back) | Check value fails (≈1/41 false accept, then the range checks also apply) | "no data" |
| Daily forecast arrives a moment after current | Fields briefly mixed; check fails | "no data" for seconds, then fine |
| Band clock wrong | Gadgetbridge sets the time on connect (hypothesis); `age < -120` guard | "no data" instead of a wrong fresh value |
| Band clamps a field | Probe test below shows it before use | Change field mapping |

Alternative to check later: sunrise hour/minute (`CurrentSunRiseHour` `20009031`,
`CurrentSunRiseMinute` `20009831` in the 9 Pro EasyFace table) could carry hh:mm as a real timestamp
(`sunRise` = reading time). It is not read by probe v3, so it is **hypothesis**.

## 3. Gadgetbridge on a global Band 9 Pro

| Item | Status | Source |
| --- | --- | --- |
| Device support | `MiBand9ProCoordinator`: experimental, BT classic, 336×480 | `devices/xiaomi/watches/MiBand9ProCoordinator.java` |
| Steps, sleep (REM, awake), HR, resting HR, stress, SpO2, PAI, workouts | supported by the Xiaomi base coordinator | `XiaomiCoordinator.java:316-510` |
| Notifications, calls, music info, alarms, calendar, weather | supported | `XiaomiCoordinator.java:426, 514, 758-806` |
| Watchface install | `supportsWatchfaceManagement` = apps management = true. `XiaomiInstallHandler` accepts face files (`5A A5` header, preview checked against 230×328) | `XiaomiCoordinator.java:256-278`, `XiaomiInstallHandler.java:84-148` |
| Health data | Stays in Gadgetbridge's local database. It does not reach Mi Fitness or the Xiaomi cloud, which fits the project's privacy rule. Whether Mi Fitness can later fetch what Gadgetbridge already fetched: **hypothesis**, probably not | — |
| Lost | Mi Fitness history and cloud, mod catalogue and uploader, XMS route, firmware updates through Mi Fitness | — |
| Auth key | Needed. Taken from the existing Mi Fitness pairing: "print the auth key in the logs" or the cloud extractor | <https://gadgetbridge.org/basics/pairing/huami-xiaomi-server/> |
| Do not | Unpair in Mi Fitness: "Anytime you unpair your gadget … the pairing key will be invalidated". On the 9 Pro, unpairing in Mi Fitness factory-resets the band | same page; <https://www.mi.com/global/support/faq/details/KA-513113/> |
| Coexistence | "remove all permissions from the vendor app or uninstall it, since it can conflict with Gadgetbridge" | same page |

Going back (hypothesis, ordered to avoid a reset):
1. In Gadgetbridge, disconnect. Do **not** use "unpair from vendor app".
2. Turn Bluetooth off and on.
3. Give Mi Fitness its permissions back and open it. It should find the band still bound to the account.
4. If Mi Fitness asks to pair again, that would mean a reset. Stop and open a checkpoint.

## How to verify (no glucose involved)

1. **Probe v4, phone with Gadgetbridge in a test period:**
   - Send the example JSON above (dummy values) with `adb shell am broadcast -a
     nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER -p nodomain.freeyourgadget.gadgetbridge
     --es WeatherJson '<json>'`.
   - On the band, read the six fields raw.
   - Expected: AQI 123×256, UV 4×256, Temperature 14×256, Humidity 20×256, TodayMax 6×256, TodayMin 14×256.
2. **Range test:**
   - Send AQI 400, then 40, then 0.
   - Send temperature 0 and 23, humidity 0 and 59.
   - Each value must come back unchanged.
3. **Latency:** time from broadcast to the change on the face. Expected: seconds (hypothesis).
4. **Cache resend:** toggle Bluetooth; the same values must come back with no new broadcast.
