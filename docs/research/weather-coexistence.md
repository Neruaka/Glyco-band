# Keeping the real weather next to the glucose weather channel

Status date: 2026-12-06. Paper design; the probe v5 described below is not built or run yet. All values in
examples are dummy values.

## Question

The owner wants to keep the **real** weather on the watchface:
- at least the current temperature and the condition icon;
- today's min/max if possible.

No field used by glucose, trend or age may be shared with the real weather. If that is not possible, the
weather is dropped. The v1 encoding (`weather-channel.md`) uses all six current/today fields.

1. Which weather data sources exist on the 9 Pro? Which ones does Gadgetbridge fill, and which can Lua
   read?
2. A v2 encoding that leaves the current temperature, the condition and if possible today's min/max to
   the real weather.
3. Where would the real weather come from, and how does our app merge it into a single send? Also:
   frequency and privacy.
4. Verdict.

## Short answer

- **Verdict: possible with limits.** Confidence: **likely**; the decisive checks are listed under
  probe v5.
  - The real **current temperature, condition icon and today's max/min** can stay. Glucose, trend and
    time move to:
    - AQI, UV and humidity, already proven as carriers by probe v4;
    - **tomorrow's max/min**, readable on the 9 Pro but not proven yet.
  - The check value moves to the pressure or wind-angle field, if one of them passes through unchanged.
- **Lost for the real weather:**
  - humidity, UV, AQI and tomorrow's forecast. The band's own weather screen will show the coded values there;
  - feels-like and chance of rain, which Gadgetbridge never sends to Xiaomi bands.
- **Real weather source:** Breezy Weather.
  - It sends its weather to **whichever installed app the user ticks** among those that declare a
    receiver for `ACTION_GENERIC_WEATHER`, with an explicit `setPackage`. Its README invites apps to reuse
    this intent.
  - So our companion app declares that receiver. The owner ticks **our app only, not Gadgetbridge**.
  - Our app merges Breezy's JSON with the latest reading and sends **one** `WeatherJson` to Gadgetbridge.
  - Confidence: **confirmed (source)** for Breezy's targeting. The merge is **design**.
- **Privacy:** the location goes from Breezy to the weather provider the owner picks in Breezy. That is the
  owner's choice. No glucose data goes there: the merge happens on the phone, after Breezy has sent its data.

## 1. Weather sources on the 9 Pro

### What Gadgetbridge sends to a Xiaomi band

Gadgetbridge tag `2026.11.1`, `service/devices/xiaomi/services/XiaomiWeatherService.java`:

**Current** (`sendCurrentConditions`, lines 304-328):

| Field | Source and conversion | Line |
| --- | --- | --- |
| `weatherCondition` | OWM code → Xiaomi code | 313 |
| `temperature` | `currentTemp − 273` | 314 |
| `humidity` | `currentHumidity` | 315 |
| `wind` | value = Beaufort from `windSpeed`; unit = `windDirection` as text | 316 |
| `uv` | `round(uvIndex)` | 317 |
| `aqi` | `airQuality.aqi` | 318-321 |
| `pressure` | `pressure × 100` (float) | 323 |

Not sent: feels-like, chance of rain, visibility, dress index.

**Daily** (`sendDailyForecast`, lines 330-387):
- Entry 0 is "today", rebuilt from the current spec: `todayMaxTemp`/`todayMinTemp`, AQI, condition,
  sunrise/sunset ISO strings (lines 337-352).
- Entries 1-6 come from `forecasts[0..5]`. **`forecasts[0]` = tomorrow** (lines 356-373). Each entry has
  max/min, condition, AQI and sunrise/sunset.

**Hourly** (`sendHourlyForecast`, lines 389-418): up to 23 temperatures, conditions and wind.

### What the band exposes

Sources: 9 Pro block of EasyFace `DeviceInfo.db` (absolute line numbers), the 8 Pro `dataman` name list
(`MiBand8Pro/dataman_dataSrc_list.txt`), and probe v3 on the owner's band (Mi Fitness weather).

| `dataman` name (8 Pro list line) | 9 Pro ID (`DeviceInfo.db` line) | Filled by Gadgetbridge? | Read on our 9 Pro? | Confidence of Lua read |
| --- | --- | --- | --- | --- |
| `weatherCurrentTemperature` (87) | `2031` (1392) | yes | yes (v3, v4) | confirmed |
| `weatherCurrentWeather` (91) | `3031` (1391) | yes | yes (v3: 0) | confirmed |
| `weatherCurrentHumidity` (90) | `2831` (1399) | yes | yes (v3, v4) | confirmed |
| `weatherCurrentAirQualityIndex` (96) | `5031` (1404) | yes | yes (v3, v4) | confirmed |
| `weatherCurrentUVIndex` (101) | `7831` (1409) | yes | yes (v3, v4) | confirmed |
| `weatherCurrentPressure` (99) | `6831` (1407) | yes (×100, unit unclear) | yes (v3: raw 265728 = 1038×256) | confirmed; Gadgetbridge scaling unknown |
| `weatherTodayTemperatureMax/Min` (103-104) | `1832`/`2032` (1412-1413) | yes (daily entry 0) | yes (v3, v4) | confirmed |
| `weatherTemperatureUnit` (86) | — | yes (prefs, Celsius) | yes (v3: 0) | confirmed |
| `weatherTomorrowTemperatureMax/Min` (107-108) | `1833`/`2033` (1415-1416) | yes (daily entry 1 = `forecasts[0]`) | not read yet | likely |
| `weatherCurrentSunRiseHour/Minute`, `…SunSetHour/Minute` (82-85) | `20009031`/`20009831`, `30009031`/`30009831` (1394-1397) | yes (daily entry 0, ISO strings) | not read yet | hypothesis (time-zone conversion unknown) |
| `weatherCurrentWindDirection`/`WindAngle`/`WindSpeed`/`WindLevel` (92-95) | `10009831`/`3831`/`4031`/`4831` (1400-1403) | partly (Beaufort + direction text) | v3: `WindSpeed` = nil | hypothesis |
| `weatherCurrentTemperatureFeel` (89) | `1831` (1398) | **no** | v3: nil | not usable |
| `weatherCurrentChanceOfRain` (98) | `6031` (1406) | **no** | v3: nil | not usable |
| `weatherCurrentAirQualityLevel` (97) | `5831` (1405) | no (only a text unit "Unknown") | v3: nil | not usable |
| Days after tomorrow, hourly entries | none in the 8 Pro list or the 9 Pro block | yes | — | **not readable from Lua** (not found) |

Probe evidence: CP-06 answer (probe v3 raw values) and CP-09 answer (probe v4 decodes
`g/t/h/m/d/c ok` with dummy 123). Both are in `human/CHECKPOINTS.md` on `main`.

## 2. Encoding v2

Kept for the real weather (taken from Breezy's JSON, untouched by our app):
- `currentTemp`;
- `currentConditionCode`;
- `todayMaxTemp`, `todayMinTemp`;
- today's `sunRise`/`sunSet`.

| Carries | JSON key sent to Gadgetbridge | Band source (Lua) | Range | Status |
| --- | --- | --- | --- | --- |
| glucose mg/dL (`0` = none) | `airQuality.aqi` | `weatherCurrentAirQualityIndex` | 0, 40–400 | proven (v4) |
| trend code 0–7 | `uvIndex` | `weatherCurrentUVIndex` | 0–7 | proven (v4) |
| minute of the reading | `currentHumidity` | `weatherCurrentHumidity` | 0–59 | proven (v4) |
| hour of the reading | `forecasts[0].maxTemp` (Kelvin = h + 273) | `weatherTomorrowTemperatureMax` | 0–23 | **v5** |
| day of month | `forecasts[0].minTemp` (Kelvin = d + 273) | `weatherTomorrowTemperatureMin` | 1–31 | **v5** |
| check `(g + 7t + 3h + m + d) mod 41` | `pressure` = 1000 + c (hPa) **or** `windDirection` = c | `weatherCurrentPressure` **or** `weatherCurrentWindAngle` | 0–40 | **v5** (pick whichever comes back unchanged) |

- Precision is unchanged from v1: 1 mg/dL, 1 minute, day of month. The real temperature keeps its usual
  1 °C (Gadgetbridge sends integers).
- The face logic (decode raw/256, validate, compute the age with `os.time()`, stale > 10 min, hidden
  > 30 min) is the same as in `weather-channel.md`, with the field names above.
- **If neither pressure nor wind angle passes c unchanged:** drop the check value. Keep the range checks
  and the rule "one sender only".
  - The rule: our app is the only app that sends weather to Gadgetbridge.
  - A real weather update can then only reach Gadgetbridge through our merge, which always rewrites all
    six carriers.
  - Residual risk: Breezy is accidentally left ticked for Gadgetbridge. Its update would overwrite the
    carriers with real values until our next send (≤ 5 min). Real values could pass the range checks
    (e.g. AQI 45, UV 3), so without a check this risk is real. The check value is strongly preferred.
- **Real weather on the face:**
  - `weatherCurrentTemperature`;
  - `weatherCurrentWeather` (icon; Gadgetbridge's OWM→Xiaomi mapping is coarse);
  - `weatherTodayTemperatureMax/Min`.
  - The face never reads humidity, UV, AQI or tomorrow's values as weather.
- **Steps:** the probe v4 face showed the raw temperature as the step count (CP-09). Whatever fix the face
  uses, it must read `healthStepCount` and never a weather source.

### Probe v5 (sources to display, raw)

Show these names with their raw values:
- current: `weatherCurrentTemperature`, `weatherCurrentWeather`, `weatherCurrentHumidity`,
  `weatherCurrentAirQualityIndex`, `weatherCurrentUVIndex`, `weatherCurrentPressure`;
- wind: `weatherCurrentWindDirection`, `weatherCurrentWindAngle`, `weatherCurrentWindSpeed`,
  `weatherCurrentWindLevel`;
- daily: `weatherTodayTemperatureMax`, `weatherTodayTemperatureMin`, `weatherTomorrowTemperatureMax`,
  `weatherTomorrowTemperatureMin`;
- sun: `weatherCurrentSunRiseHour`, `weatherCurrentSunRiseMinute`, `weatherCurrentSunSetHour`,
  `weatherCurrentSunSetMinute`;
- the two Gadgetbridge never sends (expected nil): `weatherCurrentTemperatureFeel`,
  `weatherCurrentChanceOfRain`.

Test broadcast (dummy values, every field different):

```sh
adb shell "am broadcast -a nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER -p nodomain.freeyourgadget.gadgetbridge --es WeatherJson '{\"location\":\"G\",\"currentTemp\":280,\"currentConditionCode\":500,\"todayMaxTemp\":284,\"todayMinTemp\":276,\"currentHumidity\":42,\"uvIndex\":4,\"airQuality\":{\"aqi\":123},\"pressure\":1013,\"windDirection\":222,\"windSpeed\":5.0,\"forecasts\":[{\"maxTemp\":288,\"minTemp\":279,\"conditionCode\":800}]}'"
```

Expected values (raw = value × 256):
- temperature 7, condition = Xiaomi code for OWM 500 (light rain);
- today 11 / 3, **tomorrow 15 / 6**;
- humidity 42, UV 4, AQI 123;
- pressure 1013 **or** 101300 (unit found here);
- wind angle 222 if the direction text is parsed.

Pass criteria for v2:
- tomorrow max/min come back exactly (negative values too: also send 270 → −3);
- either the pressure or the wind angle comes back as an exact function of what was sent.

## 3. Real weather source and merge

- **Breezy Weather sends to apps the user selects.**
  - `RefreshHelper.kt:1203-1271` (breezy-weather `main`, commit `eb563b5`, 2026-12-05): it reads the
    enabled package list from the source's settings.
  - It keeps those that answer `queryBroadcastReceivers(Intent(source.intentAction))`, then calls
    `sendBroadcast(... .setPackage(it))` for each one.
  - The selection UI lists every receiver of the action (`MultiListPreference.kt`, same call).
- **What Breezy sends** (`sources/gadgetbridge/GadgetbridgeService.kt`):
  - `intentAction = "nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER"`;
  - extras **`WeatherGz`** (gzipped JSON array of all locations) **and** `WeatherJson` (first location).
  - The README says: "Before creating a fork, check if the intent action
    `nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER` can cover your need … It can be enabled
    from Settings > Widgets & Live Wallpaper > Data sharing."
- **Our app (design):**
  1. Declare an exported receiver with that intent-filter.
  2. Keep the latest Breezy `WeatherJson` in memory or private storage.
  3. On each glucose reading, and on each Breezy update, build one JSON:
     - start from Breezy's object;
     - overwrite `airQuality.aqi`, `uvIndex`, `currentHumidity`, `forecasts[0].maxTemp/minTemp` and the
       check field;
     - create `forecasts[0]` if missing.
  4. Send it with `setPackage("nodomain.freeyourgadget.gadgetbridge")` and **only** the `WeatherJson`
     extra. Gadgetbridge uses `WeatherGz` first if it is present (`GenericWeatherReceiver.java:74-95`).
  - If no Breezy data has arrived yet, send the carriers alone. The face then shows no real weather.
- **Owner setup:**
  - In Breezy: Settings → Widgets & Live Wallpaper → Data sharing (newer builds: External modules → Send
    Gadgetbridge data).
  - Tick **our app** and untick **Gadgetbridge**.
  - Labels can differ between Breezy versions (from the Breezy README and the Gadgetbridge weather page).
- **Frequency:**
  - Real weather changes at Breezy's own refresh interval (set in Breezy).
  - Glucose sends every reading (~5 min).
  - Each send carries both, so the band always has the latest of each.
  - The real weather can be older than the reading. Its age is not shown; that is acceptable for comfort
    weather.
- **Privacy:**
  - Breezy sends the phone's location to the weather provider chosen in Breezy. That is the owner's
    choice, and some providers need no key.
  - Glucose never leaves the phone except to the band over Bluetooth, which is the same as v1.

## 4. Verdict

**Possible with limits.**

- **Kept:** current temperature, condition icon, today's max/min.
- **Lost:** humidity, UV, AQI, tomorrow and later days, feels-like, chance of rain. The band's own weather
  screen shows coded values in the lost fields.
- **Depends on:** probe v5 confirming tomorrow max/min (needed) and one check carrier (strongly preferred).
- If tomorrow max/min fail, glucose and the real weather cannot share the channel without giving up
  today's max/min. Option: hour and day into today's max/min, keeping only the temperature and the icon,
  which is the owner's stated minimum.
- If that is not acceptable either, drop the weather.

## Confidence

| Claim | Level |
| --- | --- |
| Gadgetbridge field list and conversions | confirmed (source, tag 2026.11.1) |
| AQI, UV, humidity carry values exactly | confirmed (probe v4) |
| Tomorrow max/min reach Lua unchanged | likely (source + EasyFace list), v5 pending |
| Pressure or wind angle usable for the check | hypothesis, v5 pending |
| Breezy sends to any selected receiver of the action | confirmed (source) |
| Breezy's UI will list our app | likely (the same `queryBroadcastReceivers` call feeds the list) |
| Hourly and day+2 forecasts readable from Lua | not found |

## Sources

- Gadgetbridge `2026.11.1`: `XiaomiWeatherService.java`, `GenericWeatherReceiver.java`,
  `GBProtobufGenerator/src/main/proto/xiaomi/wear_weather.proto`; <https://codeberg.org/Freeyourgadget/Gadgetbridge>
- Gadgetbridge weather sender guide: <https://gadgetbridge.org/internals/development/weather-support/>
- Gadgetbridge weather integrations: <https://gadgetbridge.org/basics/integrations/weather/>
- Breezy Weather: <https://github.com/breezy-weather/breezy-weather>
  - `app/src/main/kotlin/org/breezyweather/sources/RefreshHelper.kt`;
  - `.../sources/gadgetbridge/GadgetbridgeService.kt`;
  - `README.md`.
- EasyFace 4.51 `DeviceInfo.db` (9 Pro block) and `MiWatchLuaWatchfaces/MiBand8Pro/dataman_dataSrc_list.txt`
  (<https://github.com/m0tral/MiWatchLuaWatchfaces>)
- Probe v3 and v4 results: CP-06 and CP-09 answers.
