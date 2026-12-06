package com.codecore.player

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Source-shape pins (the object needs a Looper, as for MediaPublishBridgeTest). */
class BackupStoreBridgeTest {
    private val src: String = listOf(
        "src/main/kotlin/com/codecore/player/BackupStoreBridge.kt",
        "app/src/main/kotlin/com/codecore/player/BackupStoreBridge.kt",
    ).map { File(it) }.first { it.exists() }.readText()

    @Test
    fun writesAPendingZipEntryInMusicBackupThroughTheFilesCollection() {
        assertTrue(src.contains("MediaStore.Files.getContentUri"))
        assertTrue(src.contains("\"application/zip\""))
        assertTrue(src.contains("\"Music/FreeKmusic/Backup/\""))
        assertTrue(src.indexOf("IS_PENDING, 1") in 0 until src.indexOf("IS_PENDING, 0"))
    }

    @Test
    fun anInsertRefusalIsReportedAsRefusedAndAFailedCopyDropsTheEntry() {
        assertTrue(src.contains("""result.error("refused""""))
        assertEquals(1, Regex("""resolver\.delete\(uri, null, null\)""").findAll(src).count())
        assertEquals(0, Regex("""openOutputStream\([^)]*\)!!""").findAll(src).count())
    }

    @Test
    fun registeredInMainActivity() {
        val main = listOf("src/main/kotlin/com/codecore/player/MainActivity.kt", "app/src/main/kotlin/com/codecore/player/MainActivity.kt")
            .map { File(it) }.first { it.exists() }.readText()
        assertTrue(main.contains("BackupStoreBridge.register("))
    }
}
