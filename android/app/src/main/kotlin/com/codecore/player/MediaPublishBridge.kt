package com.codecore.player

import android.content.ContentResolver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

/**
 * `codecore/publish`: `publish({path})` copies a finished download from the
 * private work folder into `Music/FreeKmusic` through MediaStore (IS_PENDING
 * 1 -> 0, the app owns the entry and can rewrite its tags) and answers with
 * the final path, e.g. `/storage/emulated/0/Music/FreeKmusic/Song.m4a`.
 * `subdir` keeps the import's folder under `Music/FreeKmusic`. Called only on
 * Android 11+ (D-567); the work copy is deleted by the caller. `volume` (an SD
 * card, D-579) is the MediaStore volume name; absent = the primary one.
 */
object MediaPublishBridge {
    private const val DIR = "FreeKmusic"
    private val main = Handler(Looper.getMainLooper())

    /** An error with the code sent to Dart as is. */
    private class BridgeError(val code: String, message: String) : Exception(message)

    fun register(messenger: BinaryMessenger, context: Context) {
        MethodChannel(messenger, "codecore/publish").setMethodCallHandler { call, result ->
            if (call.method == "sdk") {
                result.success(Build.VERSION.SDK_INT)
                return@setMethodCallHandler
            }
            if (call.method != "publish" && call.method != "replace" && call.method != "publishAt") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            if (path == null) {
                result.error("args", "path missing", null)
                return@setMethodCallHandler
            }
            if (call.method == "replace") {
                val src = call.argument<String>("src")
                if (src == null) {
                    result.error("args", "src missing", null)
                    return@setMethodCallHandler
                }
                Thread {
                    try {
                        val done = replace(context, File(path), File(src), call.argument<String>("volume") ?: MediaStore.VOLUME_EXTERNAL_PRIMARY)
                        main.post { result.success(done) }
                    } catch (e: BridgeError) {
                        main.post { result.error(e.code, e.message, null) }
                    } catch (e: Exception) {
                        main.post { result.error("replace", e.message, null) }
                    }
                }.start()
                return@setMethodCallHandler
            }
            Thread {
                try {
                    val vol = call.argument<String>("volume") ?: MediaStore.VOLUME_EXTERNAL_PRIMARY
                    // publishAt: `rel` is the folder inside Music and `name` the file name, both exactly as given.
                    val out = if (call.method == "publishAt") {
                        val rel = call.argument<String>("rel") ?: ""
                        publishIn(context, File(path), cleanRel(rel), call.argument<String>("name") ?: File(path).name, vol)
                    } else {
                        val sub = cleanRel(call.argument<String>("subdir") ?: "")
                        publishIn(context, File(path), if (sub.isEmpty()) DIR else "$DIR/$sub", File(path).name, vol)
                    }
                    main.post { result.success(out) }
                } catch (e: BridgeError) {
                    main.post { result.error(e.code, e.message, null) }
                } catch (e: Exception) {
                    main.post { result.error("publish", e.message, null) }
                }
            }.start()
        }
    }

    // MediaStore only takes audio/* in Music: never the video/* some extensions map to.
    private fun audioMime(ext: String) = when (ext.lowercase()) {
        "mp3" -> "audio/mpeg"
        "flac" -> "audio/flac"
        "opus", "ogg" -> "audio/ogg"
        "webm" -> "audio/webm"
        else -> "audio/mp4"
    }

    /**
     * Rewrites the bytes of the app's own MediaStore entry at [path] with [src]
     * (same uri and path: FUSE refuses renames and side files in Music). False
     * when no entry of this app is there: the caller falls back to a rename.
     * `no_output` (no stream) or `io` (copy failed) mean the destination may be
     * damaged: the caller restores the original.
     */
    private fun replace(context: Context, path: File, src: File, volume: String): Boolean {
        val resolver = context.contentResolver
        val base = MediaStore.Audio.Media.getContentUri(volume)
        val id = resolver.query(base, arrayOf(MediaStore.MediaColumns._ID), "${MediaStore.MediaColumns.DATA} = ?", arrayOf(path.path), null)?.use {
            if (it.moveToFirst()) it.getLong(0) else null
        } ?: return false
        val uri = ContentUris.withAppendedId(base, id)
        try {
            val out = resolver.openOutputStream(uri, "wt") ?: throw BridgeError("no_output", "openOutputStream returned null")
            out.use { o -> src.inputStream().use { it.copyTo(o) } }
        } catch (e: SecurityException) {
            return false // not this app's entry
        } catch (e: IOException) {
            throw BridgeError("io", e.message ?: "copy failed")
        }
        return true
    }

    // A force-stop during publish leaves an IS_PENDING row: drop it, or the next publish becomes «(2)».
    @Suppress("DEPRECATION")
    private fun dropOrphans(resolver: ContentResolver, rel: String, name: String, volume: String) {
        val pending = MediaStore.setIncludePending(MediaStore.Audio.Media.getContentUri(volume))
        resolver.delete(
            pending,
            "${MediaStore.MediaColumns.RELATIVE_PATH} = ? AND ${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND ${MediaStore.MediaColumns.IS_PENDING} = 1",
            arrayOf(if (rel.isEmpty()) "${Environment.DIRECTORY_MUSIC}/" else "${Environment.DIRECTORY_MUSIC}/$rel/", name),
        )
    }

    private fun cleanRel(s: String) = s.split('/').filter { it.isNotEmpty() && it != "." && it != ".." }.joinToString("/")

    /** [rel] is the folder inside Music ("" = Music itself); a clash is renamed by MediaStore, the real path returned. */
    private fun publishIn(context: Context, src: File, rel: String, name: String, volume: String): String {
        val mime = audioMime(File(name).extension)
        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, name)
            put(MediaStore.Audio.Media.MIME_TYPE, mime)
            put(MediaStore.Audio.Media.RELATIVE_PATH, if (rel.isEmpty()) Environment.DIRECTORY_MUSIC else "${Environment.DIRECTORY_MUSIC}/$rel")
            put(MediaStore.Audio.Media.IS_PENDING, 1)
        }
        val resolver = context.contentResolver
        dropOrphans(resolver, rel, name, volume)
        val uri = resolver.insert(MediaStore.Audio.Media.getContentUri(volume), values)
            ?: throw IllegalStateException("MediaStore refused the insert")
        try {
            val out = resolver.openOutputStream(uri) ?: throw BridgeError("no_output", "openOutputStream returned null")
            out.use { o -> src.inputStream().use { it.copyTo(o) } }
            resolver.update(uri, ContentValues().apply { put(MediaStore.Audio.Media.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
        // MediaStore renames a clash («Song (1).m4a»): the real path is what it stored.
        resolver.query(uri, arrayOf(MediaStore.MediaColumns.DATA), null, null, null)?.use {
            if (it.moveToFirst()) return it.getString(0)
        }
        // No DATA column: the primary Music folder, or fail (a guessed SD path would be wrong).
        if (volume != MediaStore.VOLUME_EXTERNAL_PRIMARY) throw IllegalStateException("MediaStore gave no path")
        return File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC), "$rel/$name").path
    }
}
