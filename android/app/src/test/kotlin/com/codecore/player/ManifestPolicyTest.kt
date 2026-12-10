package com.codecore.player

import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element

/** Pins the manifest policy of phase 215: network config (F-804), permissions with a written reason (F-806..808). */
class ManifestPolicyTest {
    private fun file(rel: String) = listOf("src/main/$rel", "app/src/main/$rel").map { File(it) }.first { it.exists() }

    private fun root(rel: String): Element =
        DocumentBuilderFactory.newInstance().apply { isNamespaceAware = true }.newDocumentBuilder().parse(file(rel)).documentElement

    private fun all(e: Element, tag: String) = (0 until e.getElementsByTagName(tag).length).map { e.getElementsByTagName(tag).item(it) as Element }

    private val a = "http://schemas.android.com/apk/res/android"

    @Test
    fun appUsesNetworkSecurityConfigNotTheBlanketFlag() {
        val app = all(root("AndroidManifest.xml"), "application").single()
        assertEquals("@xml/network_security_config", app.getAttributeNS(a, "networkSecurityConfig"))
        assertFalse(app.hasAttributeNS(a, "usesCleartextTraffic"))
    }

    @Test
    fun cleartextIsOffForInternetHostsAndOnForTheLanBase() {
        val cfg = root("res/xml/network_security_config.xml")
        // Android matches names, not RFC1918 ranges: the IP-literal LAN needs the base on.
        assertEquals("true", all(cfg, "base-config").single().getAttribute("cleartextTrafficPermitted"))
        val dc = all(cfg, "domain-config").single()
        assertEquals("false", dc.getAttribute("cleartextTrafficPermitted"))
        val domains = all(dc, "domain").map { it.textContent.trim() }
        for (h in listOf("youtube.com", "googlevideo.com", "github.com", "apple.com", "radio-browser.info")) {
            assertTrue("$h missing", h in domains)
        }
        assertTrue(all(dc, "domain").all { it.getAttribute("includeSubdomains") == "true" })
    }

    @Test
    fun everyPermissionHasAReasonComment() {
        val lines = file("AndroidManifest.xml").readLines().map { it.trim() }
        val perms = lines.withIndex().filter { it.value.startsWith("<uses-permission") }
        assertTrue(perms.size >= 15)
        for ((i, l) in perms) assertTrue("no reason above: $l", lines[i - 1].startsWith("<!--") && lines[i - 1].endsWith("-->"))
    }

    @Test
    fun installerPermissionAndFileProviderStayTogether() {
        // Full and lite are both released on GitHub and update themselves: neither can drop them.
        val m = root("AndroidManifest.xml")
        val perms = all(m, "uses-permission").map { it.getAttributeNS(a, "name") }
        assertTrue("android.permission.REQUEST_INSTALL_PACKAGES" in perms)
        assertEquals(1, all(m, "provider").count { it.getAttributeNS(a, "authorities") == "\${applicationId}.updates" })
    }

    @Test
    fun legacyStorageStaysForAndroid10() {
        val app = all(root("AndroidManifest.xml"), "application").single()
        assertEquals("true", app.getAttributeNS(a, "requestLegacyExternalStorage"))
    }

    @Test
    fun noUndeclaredBroadStoragePermissions() {
        val perms = all(root("AndroidManifest.xml"), "uses-permission").map { it.getAttributeNS(a, "name") }
        assertFalse("android.permission.MANAGE_EXTERNAL_STORAGE" in perms)
        assertFalse("android.permission.WRITE_EXTERNAL_STORAGE" in perms)
    }
}
