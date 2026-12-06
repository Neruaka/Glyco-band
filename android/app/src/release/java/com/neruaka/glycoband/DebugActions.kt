package com.neruaka.glycoband

import android.app.Activity
import android.widget.LinearLayout

/** No debug tools in release builds. */
object DebugActions {
    @Suppress("UNUSED_PARAMETER")
    fun install(activity: Activity, root: LinearLayout) = Unit
}
