package com.neruaka.glycoband

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class GlucoseReadingTest {
    @Test
    fun toJson_matchesV1Format() {
        val r = GlucoseReading(sgv = 142, trend = "Flat", delta = -3, ts = 1764512345000)
        assertEquals(
            """{"v":1,"sgv":142,"trend":"Flat","delta":-3,"ts":1764512345000,"unit":"mgdl"}""",
            r.toJson(),
        )
    }

    @Test
    fun toJson_escapesTrendText() {
        val r = GlucoseReading(sgv = 100, trend = "a\"b", delta = 0, ts = 1)
        assertTrue(r.toJson().contains("\"trend\":\"a\\\"b\""))
    }
}

class ReadingDeduplicatorTest {
    @Test
    fun rejectsSameAndOlderTimestamps() {
        val d = ReadingDeduplicator()
        assertTrue(d.shouldSend(1000))
        d.markSent(1000)
        assertFalse(d.shouldSend(1000))
        assertFalse(d.shouldSend(999))
        assertTrue(d.shouldSend(1001))
    }

    @Test
    fun failedSendDoesNotAdvance() {
        val d = ReadingDeduplicator()
        assertTrue(d.shouldSend(5))
        assertTrue(d.shouldSend(5))
    }

    @Test
    fun markSentNeverMovesBackwards() {
        val d = ReadingDeduplicator()
        d.markSent(10)
        d.markSent(5)
        assertFalse(d.shouldSend(10))
    }
}

class RetryPolicyTest {
    @Test
    fun backoffSchedule() {
        val p = RetryPolicy()
        assertEquals(5_000L, p.delayFor(0))
        assertEquals(15_000L, p.delayFor(1))
        assertEquals(60_000L, p.delayFor(2))
        assertNull(p.delayFor(3))
    }
}
