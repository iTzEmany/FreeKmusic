package com.codecore.player

import android.content.Context
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** `codecore/share`; also lets broadcast receivers (notification buttons) reach the Dart side. */
object ShareBridge {
    @Volatile
    var channel: MethodChannel? = null

    /** True while the activity is resumed (the lifecycle seen by Flutter is unreliable with a cached engine). */
    @Volatile
    var foreground: Boolean = false

    /**
     * Hands a notification button to Dart. [onDelivered] (clearing the notification) runs only
     * once Dart has answered: with no channel, or an engine that died, the button stays.
     */
    fun deliver(
        method: String,
        args: Any?,
        warn: (String) -> Unit = { Log.w("Codecore", it) },
        onDelivered: () -> Unit = {},
    ) {
        val ch = channel ?: return warn("$method not delivered: no Dart side")
        ch.invokeMethod(method, args, object : MethodChannel.Result {
            override fun success(result: Any?) = onDelivered()
            override fun error(code: String, message: String?, details: Any?) = warn("$method failed: $code $message")
            override fun notImplemented() = warn("$method not delivered: nobody listens")
        })
    }

    fun register(messenger: BinaryMessenger, ctx: Context) {
        val share = MethodChannel(messenger, "codecore/share")
        channel = share
        share.setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    ReceiveService.start(
                        ctx,
                        call.argument<String>("title") ?: "FreeKmusic",
                        call.argument<String>("text") ?: "",
                        call.argument<String>("disable") ?: "Stop",
                    )
                    result.success(null)
                }
                "stopService" -> {
                    ReceiveService.stop(ctx)
                    result.success(null)
                }
                "startMove" -> {
                    ReceiveService.startMove(
                        ctx,
                        call.argument<String>("title") ?: "FreeKmusic",
                        call.argument<String>("text") ?: "",
                        call.argument<String>("disable") ?: "Stop",
                    )
                    result.success(null)
                }
                "stopMove" -> {
                    ReceiveService.stopMove(ctx)
                    result.success(null)
                }
                "showOffer" -> {
                    val offerId = call.argument<String>("offerId")
                        ?: return@setMethodCallHandler result.error("bad_args", "showOffer: offerId missing", null)
                    ShareNotifications.showOffer(
                        ctx,
                        offerId,
                        call.argument<String>("title") ?: "",
                        call.argument<String>("body") ?: "",
                        call.argument<String>("accept") ?: "OK",
                        call.argument<String>("decline") ?: "No",
                    )
                    result.success(null)
                }
                "showJamRequests" -> {
                    ShareNotifications.showJamRequests(
                        ctx,
                        call.argument<String>("requestId"),
                        call.argument<String>("title") ?: "",
                        call.argument<String>("body") ?: "",
                        call.argument<String>("accept") ?: "OK",
                        call.argument<String>("decline") ?: "No",
                        call.argument<String>("open") ?: "OK",
                        call.argument<Number>("timeoutMs")?.toLong() ?: 300_000L,
                        call.argument<Boolean>("alert") ?: true,
                    )
                    result.success(null)
                }
                "clearJamRequests" -> {
                    ShareNotifications.clearJamRequests(ctx)
                    result.success(null)
                }
                "isForeground" -> result.success(ShareBridge.foreground)
                "deviceName" -> {
                    // The user-visible device name, falling back to the model.
                    val name = try {
                        android.provider.Settings.Global.getString(
                            ctx.contentResolver, "device_name")
                    } catch (e: Exception) {
                        null
                    }
                    result.success(if (name.isNullOrBlank()) android.os.Build.MODEL else name)
                }
                "deviceModel" -> result.success(android.os.Build.MODEL)
                "clearOffer" -> {
                    val offerId = call.argument<String>("offerId")
                        ?: return@setMethodCallHandler result.error("bad_args", "clearOffer: offerId missing", null)
                    ShareNotifications.clearOffer(ctx, offerId)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
