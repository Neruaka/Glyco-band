package com.neruaka.glycoband

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FieldProbeTest {
    private val file = JSONObject(
        javaClass.classLoader!!.getResourceAsStream("field_probe.json")!!.readBytes().toString(Charsets.UTF_8)
    ).getJSONObject("probes")

    @Test
    fun sentJsonMatchesSharedFile() {
        assertTrue(JSONObject(FieldProbe.MAIN).similar(file.getJSONObject("main").getJSONObject("json_fields")))
        assertTrue(JSONObject(FieldProbe.NEGATIVES).similar(file.getJSONObject("negatives").getJSONObject("json_fields")))
    }

    @Test
    fun knownExpectedValuesAreDistinct() {
        val e = file.getJSONObject("main").getJSONObject("expected")
        val values = e.keys().asSequence().map { e.getJSONObject(it) }.filter { !it.isNull("value") }
            .map { it.getInt("value") }.toList()
        assertEquals(values.size, values.toSet().size)
    }

    @Test
    fun negativesVariantHasNegativeTomorrowValues() {
        val e = file.getJSONObject("negatives").getJSONObject("expected")
        assertEquals(-3, e.getJSONObject("weatherTomorrowTemperatureMax").getInt("value"))
        assertEquals(-10, e.getJSONObject("weatherTomorrowTemperatureMin").getInt("value"))
        assertEquals(-3 * 256, e.getJSONObject("weatherTomorrowTemperatureMax").getInt("raw"))
    }
}
