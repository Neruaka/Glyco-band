package com.neruaka.glycoband

/** Drops readings whose timestamp is not newer than the last one sent. */
class ReadingDeduplicator(private var lastSentTs: Long = Long.MIN_VALUE) {
    @Synchronized
    fun shouldSend(ts: Long): Boolean = ts > lastSentTs

    @Synchronized
    fun markSent(ts: Long) {
        if (ts > lastSentTs) lastSentTs = ts
    }
}
