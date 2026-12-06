package com.neruaka.glycoband

import android.app.Activity
import android.content.Intent
import android.util.Log
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.xiaomi.fitness.baseui.common.FragmentParams

/** Debug-build-only tools. The release source set has a no-op counterpart. */
object DebugActions {
    fun install(activity: Activity, root: LinearLayout) {
        val error = TextView(activity)
        val button = Button(activity).apply {
            text = "Open band app installer"
            setOnClickListener {
                try {
                    val intent = Intent()
                        .setClassName("com.xiaomi.wearable", "com.xiaomi.fitness.baseui.common.CommonBaseActivity")
                        .putExtra("fragment_param", FragmentParams())
                    Log.i(BandSender.TAG, "opening installer page")
                    activity.startActivity(intent)
                    error.text = ""
                } catch (e: Exception) {
                    Log.e(BandSender.TAG, "installer page failed", e)
                    error.text = "${e.javaClass.simpleName}: ${e.message}"
                }
            }
        }
        val test = Button(activity).apply {
            text = "Send test reading"
            setOnClickListener { BridgeService.publish(activity, GlucoseReading(sgv = 123, trend = "Flat", delta = 0, ts = System.currentTimeMillis())) }
        }
        val probe = Button(activity).apply {
            text = "Send field probe"
            setOnClickListener { error.text = "field probe: " + FieldProbe.send(activity, FieldProbe.MAIN) }
        }
        val probeNeg = Button(activity).apply {
            text = "Send field probe (negatives)"
            setOnClickListener { error.text = "field probe (neg): " + FieldProbe.send(activity, FieldProbe.NEGATIVES) }
        }
        root.addView(test)
        root.addView(probe)
        root.addView(probeNeg)
        root.addView(button)
        root.addView(error)
    }
}
