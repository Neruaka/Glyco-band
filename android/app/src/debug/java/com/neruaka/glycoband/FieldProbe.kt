package com.neruaka.glycoband

import android.content.Context
import android.content.Intent
import org.json.JSONObject

/**
 * Debug-only probe v5 (docs/research/weather-coexistence.md): a WeatherJson in which every field the band
 * reads has a distinct, recognisable dummy value. Expected band values: test resource field_probe.json.
 */
object FieldProbe {
    const val MAIN = """{"location":"G","currentTemp":280,"currentConditionCode":500,"todayMaxTemp":284,"todayMinTemp":276,"currentHumidity":42,"uvIndex":4,"airQuality":{"aqi":123},"pressure":1013,"windDirection":222,"windSpeed":5.0,"sunRise":1796533800,"sunSet":1796566200,"forecasts":[{"maxTemp":288,"minTemp":279,"conditionCode":800}]}"""
    const val NEGATIVES = """{"location":"G","currentTemp":270,"currentConditionCode":500,"todayMaxTemp":284,"todayMinTemp":270,"currentHumidity":42,"uvIndex":4,"airQuality":{"aqi":123},"pressure":1013,"windDirection":222,"windSpeed":5.0,"sunRise":1796533800,"sunSet":1796566200,"forecasts":[{"maxTemp":270,"minTemp":263,"conditionCode":800}]}"""

    fun send(ctx: Context, json: String): String {
        val pkg = WeatherPublisher(ctx).gadgetbridgePackage() ?: return "Gadgetbridge not installed"
        val body = JSONObject(json).put("timestamp", System.currentTimeMillis() / 1000).toString()
        return try {
            ctx.sendBroadcast(Intent(WeatherPublisher.ACTION).setPackage(pkg).putExtra(WeatherPublisher.EXTRA_JSON, body))
            "sent"
        } catch (e: Exception) {
            "${e.javaClass.simpleName}: ${e.message}"
        }
    }
}
