# xDrip+ special glucose values

Status date: 2026-12-06. Source: xDrip master `b20dbda`, `app/src/main/java/com/eveningoutpost/dexdrip/models/BgReading.java`
(<https://github.com/NightscoutFoundation/xDrip>).

- `:81-83` constants: `BG_READING_ERROR_VALUE = 38` ("error marker"), `BG_READING_MINIMUM_VALUE = 39`, maximum 400.
- `:651-657` `updateCalculatedValueToWithinMinMax`: a value below 10 becomes 38 and sets `hide_slope = true`;
  other values are clamped to 39..400. The code comment asks whether other values below 10 are special.
- `:372` and the Dexcom Share path treat `getBGValue() <= 13` as special; `:873` treats only
  `calculated_value > 12` as usable data.
- `:1218-1221` GluPro minus infinity is mapped to 38 ("LOW").
- `:262-277` the xDrip+ display shows "LOW" below 40 and "HIGH" from 400; the code notes it does not understand special low values.
- `BroadcastGlucose.java:116-117,145-146`: with `hide_slope` the broadcast slope name is `"9"`, and `BgEstimate` is a plain
  double, so the broadcast carries 38 plus slope `"9"` for the error marker.

Decision in the app (`WeatherEncoder.isSpecialCode`): glucose 12 or below, and 38 together with a hidden slope
(`"9"`, "NOT COMPUTABLE"), are sent as no data. 13 to 39 is a real low (sent as 40, LOW). A 38 with a real slope is LOW.
Hypothesis: Dexcom codes 13 and above are never special; to be confirmed with a sensor warm-up log.
