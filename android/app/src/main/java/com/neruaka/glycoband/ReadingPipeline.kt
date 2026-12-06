package com.neruaka.glycoband

/** Decision logic of the bridge, free of Android types: dedup, encoding, one publication per reading. */
class ReadingPipeline(
    private val dedup: ReadingDeduplicator = ReadingDeduplicator(),
    /** Publishes a payload; returns null on success or an error text. */
    private val publish: (WeatherPayload) -> String?,
) {
    data class Outcome(val payload: WeatherPayload?, val error: String?, val skippedDuplicate: Boolean) {
        val published get() = payload != null && error == null
    }

    /** [reading] null means xDrip+ had no usable value (explicit no-data publication). */
    fun handle(reading: GlucoseReading?, nowMs: Long): Outcome {
        if (reading == null) {
            val p = WeatherEncoder.noData(nowMs)
            return Outcome(p, publish(p), false)
        }
        if (!dedup.shouldSend(reading.ts)) return Outcome(null, null, true)
        val p = WeatherEncoder.encode(reading)
        val error = publish(p)
        if (error == null) dedup.markSent(reading.ts)
        return Outcome(p, error, false)
    }
}

/** Boot rule: restart only on BOOT_COMPLETED and only if the service was running before. */
object BootPolicy {
    fun shouldStart(action: String?, wasEnabled: Boolean): Boolean =
        action == "android.intent.action.BOOT_COMPLETED" && wasEnabled
}
