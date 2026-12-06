package com.neruaka.glycoband

/** Backoff schedule for failed sends: 5 s, 15 s, 60 s, then give up until the next value. */
class RetryPolicy(private val delaysMs: List<Long> = listOf(5_000L, 15_000L, 60_000L)) {
    /** Delay before retry number [attempt] (0-based), or null when retries are exhausted. */
    fun delayFor(attempt: Int): Long? = delaysMs.getOrNull(attempt)
}
