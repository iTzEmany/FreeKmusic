package com.codecore.player

import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertTrue
import org.junit.Test

class StringsParityTest {
    private fun keys(f: File): Set<String> {
        val nodes = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(f).getElementsByTagName("string")
        return (0 until nodes.length).map { nodes.item(it) }
            .filter { it.attributes.getNamedItem("translatable")?.nodeValue != "false" }
            .map { it.attributes.getNamedItem("name").nodeValue }.toSet()
    }

    @Test
    fun everyLanguageCarriesTheDefaultKeys() {
        val res = listOf(File("src/main/res"), File("app/src/main/res")).first { it.isDirectory }
        val base = keys(File(res, "values/strings.xml"))
        val langs = res.listFiles { f -> f.name.matches(Regex("values-[a-z]{2}")) }!!
        assertTrue(langs.size >= 5)
        for (d in langs) {
            val missing = base - keys(File(d, "strings.xml"))
            assertTrue("${d.name} lacks $missing", missing.isEmpty())
        }
    }
}
