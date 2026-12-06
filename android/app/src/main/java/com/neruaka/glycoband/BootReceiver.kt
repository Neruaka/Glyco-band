package com.neruaka.glycoband

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/** Restarts the bridge after a reboot if the user had it running. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        if (!BridgeService.wasEnabled(context)) return
        Log.i(BandSender.TAG, "boot completed, starting bridge")
        try {
            BridgeService.start(context)
        } catch (e: Exception) {
            Log.e(BandSender.TAG, "start after boot failed", e)
        }
    }
}
