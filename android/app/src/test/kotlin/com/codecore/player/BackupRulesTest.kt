package com.codecore.player

import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element

/** Pins the system-backup rules: exclusion-based today, inclusion-based after phase 193. */
class BackupRulesTest {
    private fun xml(name: String): Element {
        val f = listOf("src/main/res/xml/$name", "app/src/main/res/xml/$name").map { File(it) }.first { it.exists() }
        return DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(f).documentElement
    }

    private fun tags(e: Element, tag: String) = (0 until e.getElementsByTagName(tag).length).map { e.getElementsByTagName(tag).item(it) as Element }

    @Test
    fun backupRulesOnlyExclude() {
        // CHAR-DEFECT F-303: flips on purpose in phase 193
        val root = xml("backup_rules.xml")
        assertEquals("full-backup-content", root.tagName)
        assertEquals(0, root.getElementsByTagName("include").length)
        assertEquals(listOf("datastore/FlutterSharedPreferences.preferences_pb"), tags(root, "exclude").map { it.getAttribute("path") })
    }

    @Test
    fun dataExtractionRulesOnlyExcludeInCloudAndTransfer() {
        // CHAR-DEFECT F-303: flips on purpose in phase 193
        val root = xml("data_extraction_rules.xml")
        assertEquals(0, root.getElementsByTagName("include").length)
        for (section in listOf("cloud-backup", "device-transfer")) {
            val s = tags(root, section).single()
            assertTrue(s.getElementsByTagName("include").length == 0)
            assertEquals(1, s.getElementsByTagName("exclude").length)
        }
    }
}
