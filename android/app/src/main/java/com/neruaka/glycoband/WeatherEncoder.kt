package com.neruaka.glycoband

import java.time.Instant
import java.time.ZoneOffset

/** How the glucose value was bounded to the 40-400 mg/dL wire range. */
enum class GlucoseFlag { OK, LOW, HIGH, NO_DATA }

/**
 * Glucose reading carried in weather fields (docs/research/weather-channel.md, UTC per ADR-13).
 * Wire fields: aqi = glucose (0 = no data), uvIndex = trend code, hour/minute/day of the reading
 * in UTC, check = (glucose + 7*trend + 3*hour + minute + day) mod 41.
 */
data class WeatherPayload(
    val glucose: Int,
    val trend: Int,
    val hour: Int,
    val minute: Int,
    val day: Int,
    val check: Int,
    val timestampSec: Long,
    val flag: GlucoseFlag,
) {
    /**
     * WeatherJson for Gadgetbridge. Temperatures are in Kelvin because Gadgetbridge subtracts 273
     * (GenericWeatherReceiver / XiaomiWeatherService.sendCurrentConditions).
     */
    fun toJson(): String = buildString {
        append("{\"timestamp\":").append(timestampSec)
        append(",\"location\":\"").append(WeatherEncoder.LOCATION).append('"')
        append(",\"currentTemp\":").append(WeatherEncoder.KELVIN + hour)
        append(",\"currentHumidity\":").append(minute)
        append(",\"uvIndex\":").append(trend)
        append(",\"todayMaxTemp\":").append(WeatherEncoder.KELVIN + day)
        append(",\"todayMinTemp\":").append(WeatherEncoder.KELVIN + check)
        append(",\"airQuality\":{\"aqi\":").append(glucose).append("}}")
    }
}

object WeatherEncoder {
    const val LOCATION = "G"
    const val KELVIN = 273
    const val MIN_MGDL = 40
    const val MAX_MGDL = 400
    const val MAX_SPECIAL_CODE = 12
    const val ERROR_MARKER = 38
    private const val MODULUS = 41

    /** Trend codes from the research note: 0 none, 1 DoubleDown ... 7 DoubleUp. */
    fun trendCode(name: String?): Int = when (name?.trim()?.lowercase()) {
        "doubledown" -> 1
        "singledown" -> 2
        "fortyfivedown" -> 3
        "flat" -> 4
        "fortyfiveup" -> 5
        "singleup" -> 6
        "doubleup" -> 7
        else -> 0
    }

    fun encode(reading: GlucoseReading): WeatherPayload {
        if (isSpecialCode(reading)) return noData(reading.ts)
        val flag = when {
            reading.sgv < MIN_MGDL -> GlucoseFlag.LOW
            reading.sgv > MAX_MGDL -> GlucoseFlag.HIGH
            else -> GlucoseFlag.OK
        }
        val g = reading.sgv.coerceIn(MIN_MGDL, MAX_MGDL)
        return build(g, trendCode(reading.trend), reading.ts, flag)
    }

    /**
     * xDrip+ special values that are not glucose (docs/research/xdrip-special-values.md):
     * 12 or below (Dexcom special codes, xDrip+ treats `calculated_value > 12` as usable), and the
     * error marker 38 sent with a hidden slope.
     */
    fun isSpecialCode(r: GlucoseReading): Boolean =
        r.sgv <= MAX_SPECIAL_CODE || (r.sgv == ERROR_MARKER && hiddenSlope(r.trend))

    private fun hiddenSlope(trend: String): Boolean {
        val t = trend.trim().lowercase().replace(" ", "").replace("_", "")
        return t == "9" || t == "notcomputable"
    }

    /** Explicit "no data": glucose 0, time of the attempt. */
    fun noData(attemptMs: Long): WeatherPayload = build(0, 0, attemptMs, GlucoseFlag.NO_DATA)

    private fun build(g: Int, t: Int, ms: Long, flag: GlucoseFlag): WeatherPayload {
        val utc = Instant.ofEpochMilli(ms).atOffset(ZoneOffset.UTC)
        val h = utc.hour
        val m = utc.minute
        val d = utc.dayOfMonth
        return WeatherPayload(g, t, h, m, d, checkValue(g, t, h, m, d), Math.floorDiv(ms, 1000L), flag)
    }

    fun checkValue(g: Int, t: Int, h: Int, m: Int, d: Int): Int = (g + 7 * t + 3 * h + m + d) % MODULUS
}
