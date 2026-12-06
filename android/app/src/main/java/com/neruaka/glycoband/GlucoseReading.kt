package com.neruaka.glycoband

/** One glucose sample in the v1 wire format shared with the band app. */
data class GlucoseReading(
    val sgv: Int,
    val trend: String,
    val delta: Int,
    val ts: Long,
    val unit: String = "mgdl",
) {
    /** Compact JSON, field order fixed: {"v":1,"sgv":..,"trend":..,"delta":..,"ts":..,"unit":..}. */
    fun toJson(): String = buildString {
        append("{\"v\":1,\"sgv\":").append(sgv)
        append(",\"trend\":").append(quote(trend))
        append(",\"delta\":").append(delta)
        append(",\"ts\":").append(ts)
        append(",\"unit\":").append(quote(unit))
        append('}')
    }

    private fun quote(v: String): String = buildString {
        append('"')
        for (c in v) when {
            c == '"' -> append("\\\"")
            c == '\\' -> append("\\\\")
            c < ' ' -> append("\\u%04x".format(c.code))
            else -> append(c)
        }
        append('"')
    }
}
