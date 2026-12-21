package com.codecore.player

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * `codecore/incoming`: a ZIP/CSV opened with FreeKmusic («Apri con», «Condividi»).
 * The content is copied into the cache (at most [MAX_BYTES], a sanitized name)
 * and its path kept until Dart takes it with `takeIncoming`; `incoming` is
 * pushed to Dart when the file arrives while the app already runs.
 */
object IncomingBridge {
    private const val MAX_BYTES = 20L * 1024 * 1024
    private const val MAX_M3U_BYTES = 8L * 1024 * 1024
    private const val MAX_AUDIO_BYTES = 300L * 1024 * 1024
    private const val TAG = "IncomingBridge"
    private var channel: MethodChannel? = null

    // One copy at a time, so two files arriving together do not clash.
    private val copier = java.util.concurrent.Executors.newSingleThreadExecutor()

    // Audio opened with «Apri con» (F-601): real paths for Dart's OpenFiles.
    private val pendingAudio = java.util.concurrent.ConcurrentLinkedQueue<String>()

    @Volatile
    private var pendingPath: String? = null

    // A queue, so shares arriving before Dart drains it are not overwritten.
    private val pendingTexts = java.util.concurrent.ConcurrentLinkedQueue<String>()

    fun detach() {
        channel = null
    }

    fun register(messenger: BinaryMessenger) {
        val ch = MethodChannel(messenger, "codecore/incoming")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeIncoming" -> {
                    result.success(pendingPath)
                    pendingPath = null
                }
                "takeIncomingAudio" -> {
                    val all = ArrayList<String>()
                    while (true) all.add(pendingAudio.poll() ?: break)
                    result.success(all)
                }
                "takeIncomingText" -> {
                    val all = ArrayList<String>()
                    while (true) all.add(pendingTexts.poll() ?: break)
                    result.success(all)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    fun handleIntent(ctx: Context, intent: Intent?) {
        if (intent == null) return
        // A playlist file first: its MIME (audio/x-mpegurl) would otherwise take the audio branch.
        val m3uUri: Uri? = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            else -> null
        }
        if (m3uUri != null && isM3u(ctx, m3uUri, intent.type)) {
            intent.action = null // handled once
            // Only a content:// uri is copied: this activity is exported, a file:// one is not trusted.
            if (m3uUri.scheme == "content") {
                copier.execute {
                    copyToCache(ctx, m3uUri, m3u = true)?.let {
                        pendingPath = it
                        android.os.Handler(android.os.Looper.getMainLooper()).post {
                            channel?.invokeMethod("incoming", null)
                        }
                    }
                }
            }
            return
        }
        if (intent.action == Intent.ACTION_VIEW && intent.type?.startsWith("audio/") == true) {
            val audio = intent.data
            intent.action = null // handled once
            if (audio != null) copier.execute { audioPath(ctx, audio)?.let { queueAudio(it) } }
            return
        }
        val stream = if (intent.action == Intent.ACTION_SEND) {
            intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
        } else null
        // A stream always takes today's path; shared text only when it is not a ZIP/CSV.
        val uri: Uri? = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> stream?.takeIf { isZipOrCsv(ctx, it, intent.type) }
            else -> null
        }
        // An https App Link is text for Dart; toString() keeps the #fragment (the shared list).
        if (intent.action == Intent.ACTION_VIEW && uri?.scheme == "https" &&
            uri.host.equals("itzemany.github.io", ignoreCase = true)
        ) {
            intent.action = null
            pendingTexts.add(uri.toString())
            channel?.invokeMethod("incomingText", null)
            return
        }
        if (uri == null) {
            if (intent.action != Intent.ACTION_SEND || stream != null) return
            val text = intent.getStringExtra(Intent.EXTRA_TEXT)?.takeIf { it.isNotBlank() }
                ?: intent.getStringExtra(Intent.EXTRA_SUBJECT)?.takeIf { it.isNotBlank() }
                ?: return
            intent.action = null
            pendingTexts.add(text)
            channel?.invokeMethod("incomingText", null)
            return
        }
        // Handled once, even if the activity is recreated with the same intent.
        intent.action = null
        // Only a content:// uri is copied: this activity is exported, a file:// one is not trusted.
        if (uri.scheme != "content") return
        copier.execute {
            val path = copyToCache(ctx, uri)
            if (path != null) {
                pendingPath = path
                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    channel?.invokeMethod("incoming", null)
                }
            }
        }
    }

    private fun queueAudio(path: String) {
        pendingAudio.add(path)
        android.os.Handler(android.os.Looper.getMainLooper()).post {
            channel?.invokeMethod("incomingAudio", null)
        }
    }

    // The file itself when the uri names a readable one (file://, MediaStore _data), so a
    // library track matches; otherwise a copy in the cache.
    private fun audioPath(ctx: Context, uri: Uri): String? {
        var real: String? = if (uri.scheme == "file") uri.path else null
        if (uri.scheme == "content") {
            try {
                ctx.contentResolver.query(uri, arrayOf("_data"), null, null, null)
                    ?.use { if (it.moveToFirst()) real = it.getString(0) }
            } catch (e: Exception) {
                Log.d(TAG, "no _data column", e)
            }
        }
        real?.let { if (File(it).canRead()) return it }
        return if (uri.scheme == "content") copyToCache(ctx, uri, audio = true) else null
    }

    private fun isZipOrCsv(ctx: Context, uri: Uri, type: String?): Boolean {
        val t = (type ?: ctx.contentResolver.getType(uri) ?: "").lowercase()
        if (t.contains("zip") || t.contains("csv") || t == "text/comma-separated-values") return true
        val n = displayName(ctx, uri).lowercase()
        return n.endsWith(".zip") || n.endsWith(".csv")
    }

    private fun isM3u(ctx: Context, uri: Uri, type: String?): Boolean {
        val t = (type ?: "").lowercase()
        val byMime = t.endsWith("mpegurl")
        val n = displayName(ctx, uri).lowercase()
        return byMime || n.endsWith(".m3u8") || n.endsWith(".m3u")
    }

    private fun isM3uName(n: String) = n.lowercase().let { it.endsWith(".m3u8") || it.endsWith(".m3u") }

    private fun displayName(ctx: Context, uri: Uri): String {
        var name: String? = null
        try {
            ctx.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) name = it.getString(0) }
        } catch (e: Exception) {
            Log.w(TAG, "no display name", e)
        }
        return name ?: uri.lastPathSegment ?: "import"
    }

    // The shared name may lack an extension; Dart tells ZIP from CSV by it.
    private fun withExtension(ctx: Context, uri: Uri, name: String, m3u: Boolean): String {
        val low = name.lowercase()
        // Chosen as a playlist by the intent: it must end in .m3u/.m3u8 whatever getType says.
        if (m3u) return if (isM3uName(low)) name else "$name.m3u8"
        if (low.endsWith(".zip") || low.endsWith(".csv") || low.endsWith(".m3u8") || low.endsWith(".m3u")) return name
        if (ctx.contentResolver.getType(uri)?.lowercase()?.endsWith("mpegurl") == true) return "$name.m3u8"
        return if (ctx.contentResolver.getType(uri) == "application/zip") "$name.zip" else "$name.csv"
    }

    private fun copyToCache(ctx: Context, uri: Uri, audio: Boolean = false, m3u: Boolean = false): String? {
        val shown = displayName(ctx, uri).substringAfterLast('/')
        val safe = (if (audio) shown else withExtension(ctx, uri, shown, m3u))
            .replace(Regex("[^A-Za-z0-9._ ()-]"), "_").take(80)
        // A new folder each time, so Dart sees every arrival as a different file
        // while the name (the playlist name in Dart) stays the shared one.
        val root = File(ctx.cacheDir, if (audio) "incoming-audio" else "incoming").apply { mkdirs() }
        // An audio copy may still be playing: it lives a day.
        val old = System.currentTimeMillis() - (if (audio) 24 else 1) * 60 * 60 * 1000
        root.listFiles()?.forEach { if (it.lastModified() < old) it.deleteRecursively() }
        val dir = File(root, java.util.UUID.randomUUID().toString()).apply { mkdirs() }
        val out = File(dir, safe)
        return try {
            ctx.contentResolver.openInputStream(uri)?.use { input ->
                out.outputStream().use { o ->
                    val buf = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val n = input.read(buf)
                        if (n < 0) break
                        total += n
                        if (total > (if (audio) MAX_AUDIO_BYTES else if (m3u) MAX_M3U_BYTES else MAX_BYTES)) throw java.io.IOException("file too large")
                        o.write(buf, 0, n)
                    }
                }
            } ?: return null
            out.path
        } catch (e: Exception) {
            Log.w(TAG, "could not copy the incoming file", e)
            out.delete()
            null
        }
    }
}
