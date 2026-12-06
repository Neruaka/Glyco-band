package com.neruaka.glycoband

/** Receiver of the parcel fields, so the field order can be unit-tested without a real Parcel. */
interface FragmentParamsSink {
    fun writeByte(value: Int)
    fun writeEmptyBundle()
    fun writeString(value: String)
}

/**
 * Parcel layout of Mi Fitness 3.52.0i `FragmentParams.writeToParcel` (see
 * docs/research/hidden-installer.md): backAble, bundle, className, isResizeMode.
 */
object FragmentParamsLayout {
    const val FRAGMENT_CLASS = "com.xiaomi.xms.wearable.ui.debug.ThirdAppDebugFragment"

    fun write(sink: FragmentParamsSink, backAble: Boolean = true, resizeMode: Boolean = false) {
        sink.writeByte(if (backAble) 1 else 0)
        sink.writeEmptyBundle()
        sink.writeString(FRAGMENT_CLASS)
        sink.writeByte(if (resizeMode) 1 else 0)
    }
}
