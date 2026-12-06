package com.neruaka.glycoband

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Extra names and actions of the xDrip+ local broadcast, from xDrip master (b20dbda):
 * app/src/main/java/com/eveningoutpost/dexdrip/utilitymodels/Intents.java:9-16 (action, extras) and
 * :29 (no-data action); values put in BroadcastGlucose.java:112-119 / 139-148 and 177.
 * EXTRA_BG_ESTIMATE is a double in mg/dL, EXTRA_BG_SLOPE_NAME a string such as "Flat",
 * EXTRA_TIMESTAMP a long in ms. Delivery is guarded by the permission in Intents.java:7
 * (SendXdripBroadcast.java:37-42), declared in our manifest.
 */
object XdripIntents {
    const val ACTION_BG_ESTIMATE = "com.eveningoutpost.dexdrip.BgEstimate"
    const val ACTION_BG_ESTIMATE_NO_DATA = "com.eveningoutpost.dexdrip.BgEstimateNoData"
    const val EXTRA_BG_ESTIMATE = "com.eveningoutpost.dexdrip.Extras.BgEstimate"
    const val EXTRA_BG_SLOPE_NAME = "com.eveningoutpost.dexdrip.Extras.BgSlopeName"
    const val EXTRA_TIMESTAMP = "com.eveningoutpost.dexdrip.Extras.Time"
}

/** Pure conversion of the xDrip+ extras, kept free of Android types for unit tests. */
object XdripParser {
    /** Returns null when the broadcast carries no usable estimate (xDrip skips it when noisy). */
    fun parse(estimateMgdl: Double?, slopeName: String?, tsMs: Long?, previousSgv: Int?): GlucoseReading? {
        if (estimateMgdl == null || estimateMgdl.isNaN() || estimateMgdl <= 0.0 || tsMs == null || tsMs <= 0L) return null
        val sgv = Math.round(estimateMgdl).toInt()
        val delta = if (previousSgv != null) sgv - previousSgv else 0
        return GlucoseReading(sgv = sgv, trend = slopeName ?: "", delta = delta, ts = tsMs)
    }
}

/** Registered at runtime by [BridgeService]; forwards each reading (or a no-data event). */
class XdripReceiver(private val onReading: (GlucoseReading?) -> Unit) : BroadcastReceiver() {
    private var previousSgv: Int? = null

    override fun onReceive(context: Context, intent: Intent) {
        Log.i(BandSender.TAG, "xdrip action=${intent.action} extras=${intent.extras?.keySet()?.sorted()}")
        if (intent.action != XdripIntents.ACTION_BG_ESTIMATE) {
            onReading(null)
            return
        }
        val extras = intent.extras
        val estimate = if (extras?.containsKey(XdripIntents.EXTRA_BG_ESTIMATE) == true)
            extras.getDouble(XdripIntents.EXTRA_BG_ESTIMATE) else null
        val ts = if (extras?.containsKey(XdripIntents.EXTRA_TIMESTAMP) == true)
            extras.getLong(XdripIntents.EXTRA_TIMESTAMP) else null
        val reading = XdripParser.parse(estimate, extras?.getString(XdripIntents.EXTRA_BG_SLOPE_NAME), ts, previousSgv)
        if (reading != null) previousSgv = reading.sgv
        onReading(reading)
    }
}
