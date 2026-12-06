package com.codecore.player

import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertEquals
import org.junit.Test
import org.w3c.dom.Element

/** Pins the system-backup rules: include-only (F-303, D-871). */
class BackupRulesTest {
    private fun xml(name: String): Element {
        val f = listOf("src/main/res/xml/$name", "app/src/main/res/xml/$name").map { File(it) }.first { it.exists() }
        return DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(f).documentElement
    }

    private fun tags(e: Element, tag: String) = (0 until e.getElementsByTagName(tag).length).map { e.getElementsByTagName(tag).item(it) as Element }

    private val wanted = listOf(
        "root:app_flutter/codecore.sqlite",
        "root:shared_prefs/FlutterSharedPreferences.xml",
    )

    private fun includes(e: Element) = tags(e, "include").map { it.getAttribute("domain") + ":" + it.getAttribute("path") }

    @Test
    fun backupRulesIncludeOnlyDatabaseAndSettings() {
        val root = xml("backup_rules.xml")
        assertEquals("full-backup-content", root.tagName)
        assertEquals(wanted, includes(root))
        assertEquals(0, root.getElementsByTagName("exclude").length)
    }

    @Test
    fun dataExtractionRulesIncludeSameSetInCloudAndTransfer() {
        val root = xml("data_extraction_rules.xml")
        for (section in listOf("cloud-backup", "device-transfer")) {
            val s = tags(root, section).single()
            assertEquals(wanted, includes(s))
            assertEquals(0, s.getElementsByTagName("exclude").length)
        }
    }
}
