package com.codecore.player

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel

/** `codecore/power`: whether a charger is plugged in, now and at each change. */
object PowerBridge {
    private var receiver: BroadcastReceiver? = null
    private var app: Context? = null

    fun register(messenger: BinaryMessenger, context: Context) {
        val ctx = context.applicationContext
        EventChannel(messenger, "codecore/power").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                unregister()
                val r = object : BroadcastReceiver() {
                    override fun onReceive(c: Context, intent: Intent) =
                        sink.success(intent.action == Intent.ACTION_POWER_CONNECTED)
                }
                ctx.registerReceiver(r, IntentFilter().apply {
                    addAction(Intent.ACTION_POWER_CONNECTED)
                    addAction(Intent.ACTION_POWER_DISCONNECTED)
                })
                receiver = r
                app = ctx
                val battery = ctx.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                sink.success((battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) != 0)
            }

            override fun onCancel(arguments: Any?) = unregister()
        })
    }

    fun unregister() {
        receiver?.let { app?.unregisterReceiver(it) }
        receiver = null
    }
}
