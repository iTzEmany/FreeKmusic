package com.codecore.player

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Characterization of MediaPublishBridge's write path. The object cannot be loaded on the JVM
 * (static Handler/Looper, no Robolectric or mock library in the build), so the pinned shape is
 * read from the source, like the characterization tests on the Dart side.
 */
class MediaPublishBridgeTest {
    private val src: String = listOf(
        "src/main/kotlin/com/codecore/player/MediaPublishBridge.kt",
        "app/src/main/kotlin/com/codecore/player/MediaPublishBridge.kt",
    ).map { File(it) }.first { it.exists() }.readText()

    @Test
    fun nullOutputStreamIsAnErrorNotAnNpe() {
        assertEquals(0, Regex("""openOutputStream\([^)]*\)!!""").findAll(src).count())
        assertEquals(2, Regex("""BridgeError\("no_output"""").findAll(src).count())
    }

    @Test
    fun replaceCopyFailureIsReportedAsIo() {
        val open = src.indexOf("""openOutputStream(uri, "wt")""")
        val io = src.indexOf("""BridgeError("io"""", open)
        assertTrue(open in 0 until io)
    }
}
