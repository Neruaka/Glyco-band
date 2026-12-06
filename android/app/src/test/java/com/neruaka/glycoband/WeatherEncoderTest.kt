package com.neruaka.glycoband

import java.time.ZoneOffset
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Test

class WeatherEncoderTest {
    private fun ms(y: Int, mo: Int, d: Int, h: Int, mi: Int, s: Int = 0): Long =
        ZonedDateTime.of(y, mo, d, h, mi, s, 0, ZoneOffset.UTC).toInstant().toEpochMilli()

    private fun reading(sgv: Int, trend: String = "Flat", ts: Long = ms(2026, 12, 6, 14, 20)) =
        GlucoseReading(sgv, trend, 0, ts)

    @Test
    fun noteExample_matchesDocumentedValues() {
        // docs/research/weather-channel.md: glucose 123, Flat, 14:20 on day 6 -> check 14
        val p = WeatherEncoder.encode(reading(123))
        assertEquals(123, p.glucose)
        assertEquals(4, p.trend)
        assertEquals(14, p.hour)
        assertEquals(20, p.minute)
        assertEquals(6, p.day)
        assertEquals(14, p.check)
        assertEquals(GlucoseFlag.OK, p.flag)
        assertEquals(
            """{"timestamp":${ms(2026, 12, 6, 14, 20) / 1000},"location":"G","currentTemp":287,"currentHumidity":20,"uvIndex":4,"todayMaxTemp":279,"todayMinTemp":287,"airQuality":{"aqi":123}}""",
            p.toJson(),
        )
    }

    @Test
    fun glucoseBounds() {
        assertEquals(40, WeatherEncoder.encode(reading(40)).glucose)
        assertEquals(GlucoseFlag.OK, WeatherEncoder.encode(reading(40)).flag)
        assertEquals(400, WeatherEncoder.encode(reading(400)).glucose)
        assertEquals(GlucoseFlag.OK, WeatherEncoder.encode(reading(400)).flag)
        WeatherEncoder.encode(reading(39)).let {
            assertEquals(40, it.glucose); assertEquals(GlucoseFlag.LOW, it.flag)
        }
        WeatherEncoder.encode(reading(401)).let {
            assertEquals(400, it.glucose); assertEquals(GlucoseFlag.HIGH, it.flag)
        }
        WeatherEncoder.encode(reading(2000)).let {
            assertEquals(400, it.glucose); assertEquals(GlucoseFlag.HIGH, it.flag)
        }
        WeatherEncoder.encode(reading(1)).let {
            assertEquals(40, it.glucose); assertEquals(GlucoseFlag.LOW, it.flag)
        }
    }

    @Test
    fun zeroOrNegativeIsNoData() {
        for (v in listOf(0, -5)) {
            val p = WeatherEncoder.encode(reading(v))
            assertEquals(0, p.glucose)
            assertEquals(0, p.trend)
            assertEquals(GlucoseFlag.NO_DATA, p.flag)
        }
    }

    @Test
    fun everyTrend() {
        val expected = mapOf(
            "DoubleDown" to 1, "SingleDown" to 2, "FortyFiveDown" to 3, "Flat" to 4,
            "FortyFiveUp" to 5, "SingleUp" to 6, "DoubleUp" to 7,
            "NONE" to 0, "NOT COMPUTABLE" to 0, "NotComputable" to 0, "RateOutOfRange" to 0, "" to 0, "9" to 0,
        )
        for ((name, code) in expected) {
            assertEquals(name, code, WeatherEncoder.encode(reading(100, name)).trend)
        }
        assertEquals(0, WeatherEncoder.trendCode(null))
        assertEquals(4, WeatherEncoder.trendCode("  flat "))
    }

    @Test
    fun midnightUtc() {
        val p = WeatherEncoder.encode(reading(100, ts = ms(2026, 12, 7, 0, 0)))
        assertEquals(0, p.hour); assertEquals(0, p.minute); assertEquals(7, p.day)
        val before = WeatherEncoder.encode(reading(100, ts = ms(2026, 12, 6, 23, 59, 59)))
        assertEquals(23, before.hour); assertEquals(59, before.minute); assertEquals(6, before.day)
        assertEquals(273, WeatherEncoder.encode(reading(100, ts = ms(2026, 12, 7, 0, 0))).toJson().let {
            Regex("\"currentTemp\":(\\d+)").find(it)!!.groupValues[1].toInt()
        })
    }

    @Test
    fun endOfMonthAndYear() {
        val a = WeatherEncoder.encode(reading(100, ts = ms(2026, 12, 31, 23, 59)))
        assertEquals(31, a.day)
        val b = WeatherEncoder.encode(reading(100, ts = ms(2027, 1, 1, 0, 0)))
        assertEquals(1, b.day)
        val leap = WeatherEncoder.encode(reading(100, ts = ms(2028, 2, 29, 12, 0)))
        assertEquals(29, leap.day)
    }

    @Test
    fun checkValueFormula() {
        assertEquals(14, WeatherEncoder.checkValue(123, 4, 14, 20, 6))
        assertEquals(0, WeatherEncoder.checkValue(0, 0, 0, 0, 0))
        // maximum raw sum 400 + 49 + 69 + 59 + 31 = 608 -> 608 mod 41 = 34
        assertEquals(34, WeatherEncoder.checkValue(400, 7, 23, 59, 31))
        for (g in 40..400) for (t in 0..7) {
            val c = WeatherEncoder.checkValue(g, t, 23, 59, 31)
            assert(c in 0..40)
        }
    }

    @Test
    fun noData_usesAttemptTimeAndExplicitZero() {
        val p = WeatherEncoder.noData(ms(2026, 12, 6, 9, 5))
        assertEquals(0, p.glucose); assertEquals(0, p.trend)
        assertEquals(9, p.hour); assertEquals(5, p.minute); assertEquals(6, p.day)
        assertEquals(GlucoseFlag.NO_DATA, p.flag)
        assertEquals(WeatherEncoder.checkValue(0, 0, 9, 5, 6), p.check)
        assertEquals(true, p.toJson().contains("\"airQuality\":{\"aqi\":0}"))
    }

    @Test
    fun payloadFieldsStayInWeatherRanges() {
        val p = WeatherEncoder.encode(reading(400, "DoubleUp", ms(2026, 12, 31, 23, 59)))
        val kelvinFields = listOf(273 + p.hour, 273 + p.day, 273 + p.check)
        for (k in kelvinFields) assert(k - 273 in 0..40)
    }
}

class XdripParserTest {
    @Test
    fun parsesEstimate() {
        val r = XdripParser.parse(142.4, "Flat", 1000L, 145)!!
        assertEquals(142, r.sgv); assertEquals(-3, r.delta); assertEquals("Flat", r.trend); assertEquals(1000L, r.ts)
    }

    @Test
    fun noPreviousMeansZeroDelta() {
        assertEquals(0, XdripParser.parse(100.0, "Flat", 5L, null)!!.delta)
    }

    @Test
    fun rejectsUnusableInput() {
        assertEquals(null, XdripParser.parse(null, "Flat", 5L, null))
        assertEquals(null, XdripParser.parse(0.0, "Flat", 5L, null))
        assertEquals(null, XdripParser.parse(Double.NaN, "Flat", 5L, null))
        assertEquals(null, XdripParser.parse(100.0, "Flat", null, null))
        assertEquals(null, XdripParser.parse(100.0, "Flat", 0L, null))
    }

    @Test
    fun missingSlopeNameBecomesEmpty() {
        assertEquals("", XdripParser.parse(100.0, null, 5L, null)!!.trend)
    }
}

class WeatherVectorsTest {
    @Test
    fun encoderMatchesSharedVectors() {
        val text = javaClass.classLoader!!.getResourceAsStream("weather_vectors.json")!!.readBytes().toString(Charsets.UTF_8)
        val vectors = org.json.JSONObject(text).getJSONArray("vectors")
        assertEquals(true, vectors.length() >= 20)
        for (i in 0 until vectors.length()) {
            val v = vectors.getJSONObject(i)
            val payload = WeatherEncoder.encode(GlucoseReading(v.getInt("sgv"), v.getString("trend"), 0, v.getLong("ts_ms")))
            val sent = org.json.JSONObject(payload.toJson())
            val f = v.getJSONObject("fields")
            val name = v.getString("name")
            assertEquals(name, f.getInt("airQuality.aqi"), sent.getJSONObject("airQuality").getInt("aqi"))
            for (key in listOf("uvIndex", "currentTemp", "currentHumidity", "todayMaxTemp", "todayMinTemp", "timestamp")) {
                assertEquals("$name $key", f.getLong(key), sent.getLong(key))
            }
        }
    }
}
