package com.codecore.player

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Characterization of MediaPublishBridge's write path. The object cannot be loaded on the JVM
 * (static Handler/Looper, no Robolectric or mock library in the build), so the pinned shape is
 * read from the source, like the CHAR-DEFECT tests on the Dart side.
 */
class MediaPublishBridgeTest {
    private val src: String = listOf(
        "src/main/kotlin/com/codecore/player/MediaPublishBridge.kt",
        "app/src/main/kotlin/com/codecore/player/MediaPublishBridge.kt",
    ).map { File(it) }.first { it.exists() }.readText()

    @Test
    fun nullOutputStreamIsForcedWithBangBang() {
        // CHAR-DEFECT F-301: flips on purpose in phase 192
        // A null stream from openOutputStream is an NPE today (both publish and replace).
        val forced = Regex("""openOutputStream\([^)]*\)!!""").findAll(src).count()
        assertEquals(2, forced)
    }

    @Test
    fun replaceTruncatesBeforeTheCopy() {
        // CHAR-DEFECT F-301: flips on purpose in phase 192
        // "wt" truncates the entry when the stream opens, then the copy starts: a crash in between loses the file.
        val open = src.indexOf("""openOutputStream(uri, "wt")""")
        val copy = src.indexOf("copyTo(out)", open)
        assertTrue(open in 0 until copy)
    }
}
