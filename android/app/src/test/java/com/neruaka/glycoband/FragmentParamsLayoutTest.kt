package com.neruaka.glycoband

import org.junit.Assert.assertEquals
import org.junit.Test

class FragmentParamsLayoutTest {
    @Test
    fun writesFieldsInMiFitnessOrder() {
        val calls = mutableListOf<String>()
        FragmentParamsLayout.write(object : FragmentParamsSink {
            override fun writeByte(value: Int) { calls += "byte:$value" }
            override fun writeEmptyBundle() { calls += "bundle" }
            override fun writeString(value: String) { calls += "string:$value" }
        })
        assertEquals(
            listOf(
                "byte:1",
                "bundle",
                "string:com.xiaomi.xms.wearable.ui.debug.ThirdAppDebugFragment",
                "byte:0",
            ),
            calls,
        )
    }
}
