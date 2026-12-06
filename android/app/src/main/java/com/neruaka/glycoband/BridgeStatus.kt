package com.neruaka.glycoband

import android.os.Handler
import android.os.Looper

/** Process-wide status shown by the activity. Updated from any thread, observed on the main thread. */
object BridgeStatus {
    data class Snapshot(
        val running: Boolean = false,
        val lastXdrip: String = "-",
        val lastPublish: String = "-",
        val gadgetbridge: String = "-",
    )

    private val main = Handler(Looper.getMainLooper())
    private val listeners = mutableListOf<(Snapshot) -> Unit>()

    @Volatile
    var current = Snapshot()
        private set

    @Synchronized
    fun update(change: (Snapshot) -> Snapshot) {
        current = change(current)
        val snap = current
        val targets = listeners.toList()
        main.post { targets.forEach { it(snap) } }
    }

    @Synchronized
    fun observe(l: (Snapshot) -> Unit) {
        listeners += l
        val snap = current
        main.post { l(snap) }
    }

    @Synchronized
    fun unobserve(l: (Snapshot) -> Unit) {
        listeners -= l
    }
}
