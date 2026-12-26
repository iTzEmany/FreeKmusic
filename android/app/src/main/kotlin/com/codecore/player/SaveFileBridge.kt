package com.codecore.player

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.FileInputStream

/**
 * `codecore/save`: `saveFile({path, name, mime})` lets the user pick a target
 * (system "create document" dialog) and streams the file there, so a big file
 * never goes through the channel nor the heap. Answers true when saved, false
 * when cancelled. One request at a time.
 */
object SaveFileBridge {
    private const val REQUEST_CODE = 6028
    private const val TAG = "SaveFileBridge"
    private val main by lazy { Handler(Looper.getMainLooper()) }
    private var activity: Activity? = null
    private var pending: MethodChannel.Result? = null
    private var pendingPath: String = ""

    fun attach(a: Activity) {
        activity = a
    }

    /** The picker's answer has nowhere to go: say so instead of leaving Dart waiting. */
    fun detach(a: Activity) {
        if (activity !== a) return
        activity = null
        // A recreated activity (rotation, reclaimed behind the dialog) still gets the result.
        if (pending != null && a.isFinishing) fail(IllegalStateException("the app was closed"))
    }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "codecore/save").setMethodCallHandler { call, result ->
            if (call.method != "saveFile") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            val name = call.argument<String>("name")
            if (path == null || name == null) {
                result.error("args", "path and name are required", null)
                return@setMethodCallHandler
            }
            val host = activity
            if (host == null) {
                result.error("no_activity", "the app is not on screen", null)
                return@setMethodCallHandler
            }
            if (pending != null) {
                result.error("busy", "A save request is already open", null)
                return@setMethodCallHandler
            }
            pending = result
            pendingPath = path
            try {
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = call.argument<String>("mime") ?: "application/octet-stream"
                    putExtra(Intent.EXTRA_TITLE, name)
                }
                @Suppress("DEPRECATION")
                host.startActivityForResult(intent, REQUEST_CODE)
            } catch (e: Exception) {
                Log.w(TAG, "launch failed", e)
                fail(e)
            }
        }
    }

    private fun fail(e: Exception) {
        val result = pending
        pending = null
        pendingPath = ""
        result?.error("failed", e.message, null)
    }

    /** Returns true when the result was ours. */
    fun onActivityResult(ctx: Context, requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val result = pending
        val path = pendingPath
        pending = null
        pendingPath = ""
        val uri = data?.data
        if (result == null) {
            // Nothing to copy, and the document may be one the user chose to overwrite: leave it.
            Log.w(TAG, "a picked document arrived with no request waiting")
            return true
        }
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(false)
            return true
        }
        // The copy blocks: off the main thread.
        Thread {
            try {
                // Input first: a missing source must not leave a 0-byte document or an open stream.
                FileInputStream(path).use { input ->
                    val out = ctx.contentResolver.openOutputStream(uri)
                    if (out == null) {
                        main.post { result.error("no_output", "openOutputStream returned null", null) }
                        return@Thread
                    }
                    out.use { input.copyTo(it, 1 shl 16) }
                }
                main.post { result.success(true) }
            } catch (e: Exception) {
                Log.w(TAG, "copy failed", e)
                // The user's chosen document may now be empty or partial: remove it.
                try { DocumentsContract.deleteDocument(ctx.contentResolver, uri) } catch (d: Exception) { Log.w(TAG, "empty document not removed", d) }
                main.post { result.error("failed", e.message, null) }
            }
        }.start()
        return true
    }
}
