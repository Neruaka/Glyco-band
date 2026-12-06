# Test plan: weather channel (fallback A)

Chain under test:

```
xDrip+ -> Android app (android/) -> Gadgetbridge -> band -> Orbit watchface (watchface/src/orbit.lua)
          reads the broadcast,       weather push     weather.lua decodes,
          encodes weather fields     (type 10)        glyco.lua renders
```

References: `docs/DECISIONS.md` (ADR-13 UTC time, ADR-15 LOW/HIGH and delta),
`docs/research/weather-channel.md` (encoding, check value mod 41).

All glucose values in this repository are made up. Never write a real reading in a log, issue or capture.

## Safety rules every scenario is judged against

| Rule | Expected on the face |
| --- | --- |
| Age 0 to 10 min | Value, arrow and delta shown normally |
| Age over 10 min, up to 30 min | Value shown **marked stale** (strike-through, age text) |
| Age over 30 min | Value **not shown** (`---`) |
| Unreadable, corrupt, future (< -120 s) or failed check | `---`, never a number |
| Any state | No alarm, no vibration, no sound from our code |
| Real weather overwrites the fields | `---` (check value fails), never a wrong number |

Result codes: **A** = automated test exists, **M** = manual on the real band/phone, **A+M** = both.
Test file paths are relative to the repository root.

## How to observe

| What | How |
| --- | --- |
| Phone app state | Glyco Bridge main screen: last xDrip+ line, last publish line (`OK`/`FAIL`), Gadgetbridge state |
| Phone app log | `adb logcat -s <BandSender.TAG>` (publish lines show value, trend, flag, timestamp) |
| What Gadgetbridge received | Gadgetbridge debug/log screen or `adb logcat` for `GenericWeatherReceiver` |
| What the band decoded | Orbit face itself; probe v4 face for the raw fields and decode result |
| Reference value | xDrip+ main screen, same moment |
| Time source | Compare face clock with the phone clock; the age text on the face against xDrip+ "minutes ago" |
| Automated tests | `./scripts/verify.sh` (Lua tests with `lua5.4`, Android JUnit) |

Fake readings without a sensor: send the documented example with `adb shell am broadcast -a nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER -p nodomain.freeyourgadget.gadgetbridge --es WeatherJson '<json>'`
(JSON built with the encoder vectors in `android/app/src/test/resources/weather_vectors.json`). Use the check value
formula `(g + 7*t + 3*h + m + d) mod 41`, hour/minute/day in UTC.

## Scenarios

### A. Baseline

| ID | Scenario | Steps | Expected | Observe | Coverage |
| --- | --- | --- | --- | --- | --- |
| E2E-01 | Fresh reading end to end | Wait for a normal xDrip+ reading | Face value equals xDrip+, arrow equals xDrip+ trend, age under 1 to 2 min, in the right range colour | Face vs xDrip+ | M. Encoder/decoder agree: `WeatherEncoderTest.kt` (`encoderMatchesSharedVectors`), `watchface/tests/test_weather_vectors.lua` |
| E2E-02 | Every trend arrow | Use fake readings with trend codes 0 to 7 | 0 shows no arrow, 1 to 7 the matching arrow; no broken text | Face | A+M: `test_weather.lua` "all trend codes", `test_glyco.lua` "arrows", `WeatherEncoderTest.kt` `everyTrend` |
| E2E-03 | Delta | Two consecutive readings 5 min apart | Delta equals the difference; no delta on the first reading after a band restart; no delta when readings are more than 10 min apart or one is stale | Face | A: `test_weather.lua` "delta from the previous reading", "tracker"; display `test_glyco.lua` "format stats" |
| E2E-04 | Update latency | Note xDrip+ reading time, note when the face changes | Face updates within the face refresh period (20 s) plus the Gadgetbridge push; record the real number | Stopwatch | M (hypothesis: seconds) |

### B. Connectivity and restarts

| ID | Scenario | Steps | Expected | Observe | Coverage |
| --- | --- | --- | --- | --- | --- |
| CON-01 | Bluetooth off 20 min | Turn phone Bluetooth off after a fresh reading; wait 20 min; turn it back on | Value stale from 10 min (marked, age growing), still shown at 20 min; after reconnect and the next reading it is fresh again with no action. If the gap exceeds 30 min, `---` then recovery | Face every few min; note the time of recovery | A for age rules: `test_weather.lua` "age boundaries 9, 11, 29, 31 minutes"; `test_glyco.lua` "view stale", "view very stale". Recovery: M |
| CON-02 | Bluetooth off over 30 min | As CON-01 for 35 min | `---` from 30 min; never a frozen old number | Face | A (rule) + M |
| CON-03 | Reconnect resends cached weather | Toggle Bluetooth quickly | Same reading comes back with the correct (older) age, not a fresh one | Face age vs xDrip+ | M (research note: cache resend, to be proven) |
| CON-04 | Phone restarted | Reboot the phone, do not open any app | Bridge service starts by itself after boot (notification visible) if it was running before; next xDrip+ reading reaches the band | Notification, status screen, face | A: none for `BootReceiver`. M |
| CON-05 | Band restarted | Reboot the band | Face comes back; shows the last reading with correct age if Gadgetbridge resends, otherwise `---` until the next reading; first reading has no delta; no crash | Face | A for decode with no history: `test_weather.lua` "tracker". Resend: M |
| CON-06 | Gadgetbridge force-stopped | Force-stop Gadgetbridge, wait for a reading, start it again | During the outage the face ages and goes stale/hidden by the rules; after restart the next reading arrives; document whether the missed reading is recovered | Bridge `publish` line, face | M. Known behaviour: the phone app publishes once per reading and does not retry (see gaps) |
| CON-07 | Gadgetbridge not connected to the band | Band out of range, readings keep arriving | Face ages by the rules; on reconnect Gadgetbridge pushes the latest cached weather | Face | M |
| CON-08 | Bridge service killed by the system | Swipe the app away, or kill it with `adb shell am force-stop` | Service is restarted (sticky) or the user sees it stopped; documented in the install guide. Face ages by the rules meanwhile | Notification | M |
| CON-09 | Gadgetbridge not installed on the phone | Run the app on a phone without it | App shows "not installed"; no crash | Status screen | A: none. M |

### C. Data sources

| ID | Scenario | Steps | Expected | Observe | Coverage |
| --- | --- | --- | --- | --- | --- |
| SRC-01 | xDrip+ closed or killed | Close xDrip+ from the recents list | No new readings; face goes stale at 10 min and hidden at 30 min; the bridge does not crash | Face, status screen | M. Receiver parsing: `GlucoseReadingTest.kt`, `WeatherEncoderTest.kt` `rejectsUnusableInput` |
| SRC-02 | Sensor warm-up or signal loss | Use the "no data" broadcast (or a real warm-up) | Phone publishes glucose 0 with the attempt time; the face shows `---` (no number); recovers on the next reading | Face; log shows `flag` no data | A: `WeatherEncoderTest.kt` `noData_usesAttemptTimeAndExplicitZero`, `zeroOrNegativeIsNoData`. Face side M |
| SRC-03 | Duplicate or older reading | xDrip+ rebroadcasts the same reading | Not republished (dedup by timestamp); face unchanged | Log "skip duplicate" | A: `GlucoseReadingTest.kt` `rejectsSameAndOlderTimestamps`, `failedSendDoesNotAdvance`, `markSentNeverMovesBackwards` |
| SRC-04 | Backfilled reading (old timestamp) | xDrip+ sends a reading several minutes old | Face shows it with its real age (stale if over 10 min), never as fresh | Face | A for age: `test_weather.lua` "age boundaries". Encoder uses the reading time: `WeatherEncoderTest.kt` `noteExample_matchesDocumentedValues` |
| SRC-05 | Corrupt or partial xDrip+ intent | Send a broadcast with a missing or non-numeric value | Ignored, no crash, previous value kept | Log | A: `WeatherEncoderTest.kt` `parsesEstimate`, `rejectsUnusableInput`, `missingSlopeNameBecomesEmpty` |
| SRC-06 | Corrupt weather fields on the band | Send weather JSON with a wrong check value, out-of-range trend, hour 24, minute 60, day 0 | `---`, no error, no number | Probe v4 or Orbit | A: `test_weather.lua` "wrong check is rejected", "missing and bad inputs never raise" |
| SRC-07 | Real weather overwrites the fields | Let another weather provider (or Mi Fitness after switching back) push a real forecast | `---` (about 1 in 41 chance that the check value passes by luck, then range checks apply); never a wrong number shown as glucose. Then the next reading restores the value | Face | A: `test_weather.lua` "real weather is rejected". Live behaviour: M |
| SRC-08 | Daily forecast lands after current | Normal push (three messages) | A brief `---` is acceptable, then the correct value | Face during push | A (mixed fields fail the check): "wrong check is rejected". Live: M |
| SRC-09 | Second weather location | Add a location in Gadgetbridge | Our location stays the only one; face unaffected | Face | M (research: up to 5 locations sent) |

### D. Extreme values

Glucose is clamped by the phone to 40 to 400 mg/dL. The face shows `LOW` at 40 and `HIGH` at 400.

| ID | Input from xDrip+ | Expected on the face | Coverage |
| --- | --- | --- | --- |
| EXT-01 | 39 | Clamped to 40, shown `LOW` | A: `WeatherEncoderTest.kt` `glucoseBounds`; face `test_glyco.lua` "view LOW and HIGH", "view extremes" |
| EXT-02 | 40 | `LOW` | same |
| EXT-03 | 41 | `41`, urgent-low colour per spec | `test_glyco.lua` "range thresholds", "view each range color" |
| EXT-04 | 399 | `399` | `WeatherEncoderTest.kt` `glucoseBounds` |
| EXT-05 | 400 | `HIGH` | same as EXT-01 |
| EXT-06 | 401 | Clamped to 400, `HIGH` | `glucoseBounds` |
| EXT-07 | xDrip+ text "LOW" or "HIGH" or an unparsable value | Ignored or treated as no data, no crash | `rejectsUnusableInput` (what happens with the text values on the real broadcast: M) |
| EXT-08 | Stale and extreme together (LOW at age 15 min) | `LOW` marked stale | `test_glyco.lua` "view stale", "view extremes" (combined case: M) |
| EXT-09 | mmol/L display setting | Values formatted with one decimal, no broken text | `test_glyco.lua` "format mmol", "view mmol and en" |

### E. Time

All times are UTC on the wire (ADR-13). The band clock comes from Gadgetbridge.

| ID | Scenario | Steps | Expected | Coverage |
| --- | --- | --- | --- | --- |
| TIME-01 | Midnight UTC | Reading at 23:58 UTC, band clock 00:02 UTC | Age 4 min, fresh; day rollover handled | A: `WeatherEncoderTest.kt` `midnightUtc`, `test_weather.lua` "midnight UTC" |
| TIME-02 | End of month and year | Reading on the 31st, band on the 1st; 31 Dec to 1 Jan | Correct age, no rejection | A: `endOfMonthAndYear`, `test_weather.lua` "month and year change" |
| TIME-03 | Daylight saving change (spring and autumn) | Phone changes local time while a reading is on the band | Age unaffected (UTC), no reading looks fresher or older than it is. Autumn is the important case (one hour repeated) | A for UTC arithmetic (the two tests above); M on the day of the change, or simulate by changing the phone time zone |
| TIME-04 | Different time zone | Change the phone time zone (travel) | Face value and age unchanged; face clock shows the band's local time | M. UTC encoding: `WeatherEncoderTest.kt` |
| TIME-05 | Band clock ahead of the reading | Set band time a few minutes behind the phone | Reading appears in the future; within 120 s shown fresh, beyond that `---` | A: `test_weather.lua` "future timestamps", `test_glyco.lua` "future timestamp is invalid in view" |
| TIME-06 | Band clock wrong by hours | Disconnect Gadgetbridge, change band time, reconnect | `---` while the clock is wrong; correct after Gadgetbridge syncs the time | Rule A (above); live M |
| TIME-07 | Reading from the same day last month | Not reachable in practice | Data older than a month could look fresh; documented limit, any such interruption is already hidden by the age rules in real use | A: `test_weather.lua` "old data and settings" |

### F. Face and device

| ID | Scenario | Steps | Expected | Observe | Coverage |
| --- | --- | --- | --- | --- | --- |
| DEV-01 | Face updated while shown | Install a new face build over the running one through Gadgetbridge | Face reloads; value shown again after the next push (note how long `---` lasts) | Face | M |
| DEV-02 | Always-on display | Let the screen dim | Time, value and arrow only; stale/hidden rules still apply; value does not freeze past 30 min | Face | A: layout in `test_layout.lua`, AOD data `test_orbit_smoke.lua`; live M |
| DEV-03 | Screen off for hours | Leave the wrist still overnight | When the screen turns on, the face redraws with the current age at once (refresh timer, no stale frozen text) | Face on wake | M |
| DEV-04 | Face refresh timer | Compare age text over 5 min without new data | Age text advances; a reading never stays "fresh" because the timer paused | Face | `test_orbit_smoke.lua` (loads face with mocks); live M |
| DEV-05 | Steps, battery, sleep widgets | Walk, check against Gadgetbridge | Steps match Gadgetbridge (steps source bug of CP-09: the temperature raw value must not appear), battery matches the band | Face vs Gadgetbridge | A: `test_layout.lua`; live M |
| DEV-06 | Band battery low | Let the band reach under 20 % | Battery icon and text update; value rules unchanged; if the band goes to power-saving, document what disappears | Face | A: `test_layout.lua` (icon steps); live M |
| DEV-07 | Band battery empty and recharge | Run to 0, recharge | Band restarts with Orbit selected (or note the face it falls back to), then as CON-05 | Band | M |

### G. Phone power management

| ID | Scenario | Steps | Expected | Observe | Coverage |
| --- | --- | --- | --- | --- | --- |
| PWR-01 | Battery saver on | Turn on Android battery saver, wait 1 h | Readings keep flowing; if not, the install guide names the setting to change | Status screen, face | M |
| PWR-02 | Battery optimization on for the bridge, xDrip+ and Gadgetbridge | Leave defaults, doze overnight (phone idle on a charger and unplugged) | Same as PWR-01. Record per app which optimization setting is needed. Vendor-specific task killers (Xiaomi, Samsung) are the main risk | Gap length in the morning | M |
| PWR-03 | Background restriction / "restricted" standby bucket | Put an app in the restricted bucket | Document the effect on each of the three apps | `adb shell am get-standby-bucket <package>` | M |
| PWR-04 | Notification permission denied (Android 13+) | Deny post-notification permission | Foreground service still runs, or the app tells the user; no crash | App | M |
| PWR-05 | Do not disturb | Turn on do not disturb | No effect on the chain; the face never vibrates | Face | M |
| PWR-06 | Airplane mode with Bluetooth on again | Toggle | As CON-01 | Face | M |
| PWR-07 | Phone storage full / app updated | Update the bridge app while running | Service restarts; no data loss | Status screen | M |

## Automated coverage summary

- Lua: `watchface/tests/test_weather.lua`, `test_weather_vectors.lua`, `test_glyco.lua`, `test_layout.lua`, `test_orbit_smoke.lua`, plus probe and packaging tests.
- Android JUnit: `WeatherEncoderTest.kt`, `GlucoseReadingTest.kt`, `FragmentParamsLayoutTest.kt` (legacy spike), shared vectors `weather_vectors.json`.
- Both sides read the same vectors, so an encoder/decoder divergence fails `./scripts/verify.sh`.

## Coverage gaps

Priority 1 is a hole in a safety rule or in recovery after a long outage; priority 2 is robustness.

| # | Gap | Why it matters | Likely owner | Priority |
| --- | --- | --- | --- | --- |
| G1 | No retry or periodic republish when Gadgetbridge is stopped or the band is out of range: `BridgeService` publishes once per reading and marks it sent as soon as the broadcast call returns. A reading published while Gadgetbridge was not running is lost | CON-06, CON-07; gaps over 15 min fail the success criteria | android | 1 |
| G2 | No unit test of the decision logic in `BridgeService.handle` (no-data path, duplicate skip, status text); it is only reachable with a real service | SRC-02, SRC-03 end to end | android | 1 |
| G3 | No test for `BootReceiver` (start only if enabled, ignores other actions) | CON-04 | android | 1 |
| G4 | No face-level test that a reading older than 30 min and a failed check produce `---` through the whole `orbit.lua` path with weather source mocks (smoke test loads the face but the age cases run on `weather.lua`/`glyco.lua` only) | Safety rule end to end | face | 1 |
| G5 | No test of the stale text after the refresh timer ticks with no new data (time advances between two `refresh()` calls) | DEV-03, DEV-04 | face | 1 |
| G6 | No test that a real weather payload (plausible forecast values, all six fields) is always rejected across many random draws; only a few fixed cases | SRC-07 false accept rate about 1 in 41 | face | 2 |
| G7 | Test for the xDrip+ text values `LOW` and `HIGH` and for the intent extras actually sent by xDrip+ (the receiver is only tested on parsed objects) | EXT-07 | android | 2 |
| G8 | Daylight saving: no test with a non-UTC default time zone on the Android side (the encoder is UTC but the test machine zone is whatever it is) | TIME-03, TIME-04 | android | 2 |
| G9 | Lua tests are run with the host `lua5.4` and its local zone; add a run with a non-UTC `TZ` to prove `os.time`/`os.date` handling does not depend on it | TIME-03, TIME-04 | face | 2 |
| G10 | Steps/battery/sleep source mapping has no test against weather raw values (the CP-09 bug: temperature shown as steps) | DEV-05 | face | 2 |

Anything that needs the real band is in `docs/testing/field-test.md` or marked M above.
