package com.codecore.player

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** `codecore/background`: the completion's foreground service and charge job; events go back to Dart. */
object BackgroundWorkBridge {
    @Volatile
    var channel: MethodChannel? = null

    fun send(event: String) {
        Handler(Looper.getMainLooper()).post {
            channel?.invokeMethod(event, null) ?: Log.w("Codecore", "$event not delivered: no Dart side")
        }
    }

    fun register(messenger: BinaryMessenger, ctx: Context) {
        val ch = MethodChannel(messenger, "codecore/background")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> result.success(EnrichService.start(ctx, EnrichNotifications.Progress(
                    call.argument<String>("title") ?: "FreeKmusic",
                    call.argument<String>("text") ?: "",
                    0, 0,
                    call.argument<String>("pause"),
                )))
                "update" -> {
                    EnrichService.update(ctx,
                        call.argument<String>("text") ?: "",
                        call.argument<Int>("done") ?: 0,
                        call.argument<Int>("total") ?: 0,
                        call.argument<Boolean>("awake") ?: true)
                    result.success(null)
                }
                "stop" -> {
                    EnrichService.stop(ctx)
                    result.success(null)
                }
                "notice" -> {
                    EnrichService.notice(ctx, EnrichNotifications.Progress(
                        call.argument<String>("title") ?: "FreeKmusic",
                        call.argument<String>("text") ?: "",
                        call.argument<Int>("done") ?: 0,
                        call.argument<Int>("total") ?: 0,
                        call.argument<String>("pause"),
                    ))
                    result.success(null)
                }
                "scheduleChargeJob" -> {
                    EnrichJobService.schedule(ctx)
                    result.success(null)
                }
                "cancelChargeJob" -> {
                    EnrichJobService.cancel(ctx)
                    result.success(null)
                }
                "jobPending" -> result.success(EnrichJobService.pending)
                "jobDone" -> {
                    EnrichJobService.done(ctx, call.argument<Boolean>("more") ?: false)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
