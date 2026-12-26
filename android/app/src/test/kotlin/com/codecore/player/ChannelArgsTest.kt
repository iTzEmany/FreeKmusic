package com.codecore.player

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Pins the channel handlers and the Wi-Fi locks from the source (Android classes do not load on the JVM). */
class ChannelArgsTest {
    private fun src(name: String): String = listOf(
        "src/main/kotlin/com/codecore/player/$name",
        "app/src/main/kotlin/com/codecore/player/$name",
    ).map { File(it) }.first { it.exists() }.readText()

    @Test
    fun noForcedUnwrapOnChannelArguments() {
        for (f in listOf("ShareBridge.kt", "AudioChannel.kt")) {
            assertEquals(f, 0, Regex("""call\.argument[s]?<[^>]*>\([^)]*\)!!""").findAll(src(f)).count())
        }
    }

    @Test
    fun missingArgumentIsATypedError() {
        for (f in listOf("ShareBridge.kt", "AudioChannel.kt")) assertTrue(f, src(f).contains("""result.error("bad_args""""))
    }

    /** Source guard: the engine outlives the activity, so the activity must not register or drop channels. */
    @Test
    fun theActivityOwnsNoChannel() {
        val s = src("MainActivity.kt")
        for (banned in listOf("MethodChannel", "channel = null", "unregister", ".register(")) assertTrue(banned, !s.contains(banned))
    }

    @Test
    fun wifiLocksHaveATimeoutAndAreReleased() {
        for (f in listOf("ReceiveService.kt", "ImportService.kt")) {
            val s = src(f)
            assertTrue("$f: uses TimedWifiLock", s.contains("TimedWifiLock("))
            assertEquals("$f: raw lock", 0, Regex("""createWifiLock""").findAll(s).count())
        }
        val t = src("TimedWifiLock.kt")
        assertTrue(t.contains("postDelayed(expire, TIMEOUT_MS)"))
        assertTrue(t.contains("TIMEOUT_MS = 6 * 60 * 60 * 1000L"))
        assertTrue(src("ReceiveService.kt").contains("onDestroy"))
    }
}
