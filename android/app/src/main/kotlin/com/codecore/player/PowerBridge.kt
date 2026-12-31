package com.codecore.player

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel

/**
 * `codecore/power`: whether a charger is plugged in, now and at each change.
 * `codecore/battery`: the same with the level, as `{level: 0..100, charging}`.
 */
object PowerBridge {
    private var receiver: BroadcastReceiver? = null
    private var battery: BroadcastReceiver? = null
    private var app: Context? = null

    fun register(messenger: BinaryMessenger, context: Context) {
        val ctx = context.applicationContext
        registerBattery(messenger, ctx)
        EventChannel(messenger, "codecore/power").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                unregisterPower()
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

            override fun onCancel(arguments: Any?) = unregisterPower()
        })
    }

    private fun registerBattery(messenger: BinaryMessenger, ctx: Context) {
        EventChannel(messenger, "codecore/battery").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                unregisterBattery()
                var last: Map<String, Any>? = null
                val r = object : BroadcastReceiver() {
                    override fun onReceive(c: Context, intent: Intent) {
                        val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
                        val now = mapOf<String, Any>(
                            "level" to intent.getIntExtra(BatteryManager.EXTRA_LEVEL, 0) * 100 / maxOf(scale, 1),
                            "charging" to (intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) != 0),
                        )
                        // The broadcast also comes for temperature and voltage.
                        if (now != last) sink.success(now)
                        last = now
                    }
                }
                // Sticky: the current state arrives at once.
                ctx.registerReceiver(r, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                battery = r
                app = ctx
            }

            override fun onCancel(arguments: Any?) = unregisterBattery()
        })
    }

    private fun unregisterBattery() {
        battery?.let { app?.unregisterReceiver(it) }
        battery = null
    }

    fun unregister() {
        unregisterPower()
        unregisterBattery()
    }

    private fun unregisterPower() {
        receiver?.let { app?.unregisterReceiver(it) }
        receiver = null
    }
}
