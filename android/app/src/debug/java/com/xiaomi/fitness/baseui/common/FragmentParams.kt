package com.xiaomi.fitness.baseui.common

import android.os.Bundle
import android.os.Parcel
import android.os.Parcelable
import com.neruaka.glycoband.FragmentParamsLayout
import com.neruaka.glycoband.FragmentParamsSink

/**
 * Debug-only mirror of Mi Fitness' FragmentParams: same class name and parcel layout, so the
 * receiving process can read it from an Intent extra. Never part of the release build.
 */
class FragmentParams : Parcelable {
    override fun describeContents(): Int = 0

    override fun writeToParcel(dest: Parcel, flags: Int) {
        FragmentParamsLayout.write(object : FragmentParamsSink {
            override fun writeByte(value: Int) = dest.writeByte(value.toByte())
            override fun writeEmptyBundle() = dest.writeBundle(Bundle())
            override fun writeString(value: String) = dest.writeString(value)
        })
    }

    companion object {
        @JvmField
        val CREATOR = object : Parcelable.Creator<FragmentParams> {
            override fun createFromParcel(source: Parcel): FragmentParams = FragmentParams()
            override fun newArray(size: Int): Array<FragmentParams?> = arrayOfNulls(size)
        }
    }
}
