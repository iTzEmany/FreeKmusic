package com.codecore.player

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Bluetooth auto-resume reads the saved queue from `playbackSession`, then from the 1.9.0 list. */
class QueueSavedTest {
    private fun saved(session: String?, legacy: String? = null) = ResumeReceiver.queueSavedFrom(session, legacy)

    @Test
    fun sessionWithIdsIsSaved() = assertTrue(saved("""{"ids":[3,4],"index":0}"""))

    @Test
    fun emptySessionIsNotSavedEvenIfTheOldKeyStillHasIds() = assertFalse(saved("""{"ids":[ ],"index":0}""", "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu![\"1\"]"))

    @Test
    fun oldKeyUsedOnlyWithoutSession() {
        assertTrue(saved(null, "prefix![\"1\"]"))
        assertFalse(saved(null, "prefix![]"))
        assertFalse(saved(null, null))
    }
}
