package com.codecore.player

import android.content.ContentValues
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * `codecore/backupstore` (Android 11+, D-883): the weekly backup zip in `Music/FreeKmusic/Backup`
 * through MediaStore. The Files collection with `application/zip` is not guaranteed to accept
 * the Music folder: any refusal answers `refused` and Dart falls back to Documents/FreeKmusic.
 * `publish({path,name})` copies the finished zip (pending entry, then IS_PENDING 0), `list()` names
 * this app's own `freekmusic-auto-*` entries there, `delete({name})` removes one.
 */
object BackupStoreBridge {
    private const val REL = "Music/FreeKmusic/Backup/"
    private const val PREFIX = "freekmusic-auto-"
    private val main = Handler(Looper.getMainLooper())

    fun register(messenger: BinaryMessenger, context: Context) {
        MethodChannel(messenger, "codecore/backupstore").setMethodCallHandler { call, result ->
            Thread {
                try {
                    val out: Any? = when (call.method) {
                        "publish" -> {
                            publish(context, File(call.argument<String>("path")!!), call.argument<String>("name")!!)
                            null
                        }
                        "list" -> list(context)
                        "delete" -> {
                            delete(context, call.argument<String>("name")!!)
                            null
                        }
                        else -> {
                            main.post { result.notImplemented() }
                            return@Thread
                        }
                    }
                    main.post { result.success(out) }
                } catch (e: Refused) {
                    main.post { result.error("refused", e.message, null) }
                } catch (e: Exception) {
                    main.post { result.error("backupstore", e.message, null) }
                }
            }.start()
        }
    }

    private class Refused(message: String?) : Exception(message)

    private fun files() = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)

    @Suppress("DEPRECATION")
    private fun withPending() = MediaStore.setIncludePending(files())

    private const val OWN = "${MediaStore.MediaColumns.RELATIVE_PATH} = ? AND ${MediaStore.MediaColumns.DISPLAY_NAME} LIKE ?"

    private fun publish(context: Context, src: File, name: String) {
        val resolver = context.contentResolver
        // A same-day rerun or a force-stop leftover (IS_PENDING 1) would make the new entry «(1)».
        delete(context, name)
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, name)
            put(MediaStore.MediaColumns.MIME_TYPE, "application/zip")
            put(MediaStore.MediaColumns.RELATIVE_PATH, REL)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val uri = try {
            resolver.insert(files(), values)
        } catch (e: Exception) {
            throw Refused(e.message)
        } ?: throw Refused("MediaStore refused the insert")
        try {
            val out = resolver.openOutputStream(uri) ?: throw IllegalStateException("openOutputStream returned null")
            out.use { o -> src.inputStream().use { it.copyTo(o) } }
            resolver.update(uri, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
    }

    private fun list(context: Context): List<String> =
        context.contentResolver.query(
            withPending(), arrayOf(MediaStore.MediaColumns.DISPLAY_NAME), OWN, arrayOf(REL, "$PREFIX%"), null,
        )?.use { c -> generateSequence { if (c.moveToNext()) c.getString(0) else null }.toList() } ?: emptyList()

    private fun delete(context: Context, name: String) {
        context.contentResolver.delete(withPending(), "${MediaStore.MediaColumns.RELATIVE_PATH} = ? AND ${MediaStore.MediaColumns.DISPLAY_NAME} = ?", arrayOf(REL, name))
    }
}
