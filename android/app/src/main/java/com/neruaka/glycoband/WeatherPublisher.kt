package com.neruaka.glycoband

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.util.Log

/**
 * Sends the encoded reading to Gadgetbridge as an explicit generic-weather broadcast.
 * Source: Gadgetbridge GenericWeatherReceiver.java:48 (action), :50 (extra WeatherJson),
 * AndroidManifest.xml:764-770 (exported receiver; implicit broadcasts do not reach it).
 */
class WeatherPublisher(context: Context) {
    private val app = context.applicationContext

    /** Installed Gadgetbridge package, or null. Release first, then the nightly build. */
    fun gadgetbridgePackage(): String? = PACKAGES.firstOrNull { isInstalled(it) }

    fun isGadgetbridgeInstalled(): Boolean = gadgetbridgePackage() != null

    /** Returns null on success, or the reason it was not sent. */
    fun publish(payload: WeatherPayload): String? {
        val pkg = gadgetbridgePackage() ?: return "Gadgetbridge not installed"
        val json = payload.toJson()
        Log.i(TAG, "publish g=${payload.glucose} trend=${payload.trend} flag=${payload.flag} ts=${payload.timestampSec}")
        return try {
            app.sendBroadcast(Intent(ACTION).setPackage(pkg).putExtra(EXTRA_JSON, json))
            null
        } catch (e: Exception) {
            Log.e(TAG, "publish failed", e)
            "${e.javaClass.simpleName}: ${e.message}"
        }
    }

    private fun isInstalled(pkg: String): Boolean = try {
        app.packageManager.getPackageInfo(pkg, 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }

    companion object {
        private const val TAG = BandSender.TAG
        const val ACTION = "nodomain.freeyourgadget.gadgetbridge.ACTION_GENERIC_WEATHER"
        const val EXTRA_JSON = "WeatherJson"
        val PACKAGES = listOf("nodomain.freeyourgadget.gadgetbridge", "nodomain.freeyourgadget.gadgetbridge.nightly")
    }
}
