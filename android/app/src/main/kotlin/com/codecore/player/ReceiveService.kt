package com.codecore.player

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.net.wifi.WifiManager
import android.os.IBinder

/**
 * Keeps the process alive while "receive from the local network" is on, so
 * the Dart side can keep announcing itself and accept offers. Stopped from the
 * setting or from the notification's own button.
 */
class ReceiveService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // While a move runs its text wins, whoever started the service last (R130).
        val m = moveStrings
        val title = m?.first ?: intent?.getStringExtra("title") ?: "FreeKmusic"
        val text = m?.second ?: intent?.getStringExtra("text") ?: ""
        val disable = m?.third ?: intent?.getStringExtra("disable") ?: "Stop"
        val n = ShareNotifications.serviceNotification(this, title, text, disable)
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(ShareNotifications.SERVICE_ID, n,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(ShareNotifications.SERVICE_ID, n)
        }
        // Not sticky: a restarted process would have no Dart side to serve.
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        endMove()
        receiving = false
        super.onDestroy()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        endMove()
        stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    companion object {
        // The service stays up while either a receive or a move holds it (R130).
        @Volatile private var receiving = false
        @Volatile private var moveStrings: Triple<String, String, String>? = null
        private var wifiLock: WifiManager.WifiLock? = null

        @Synchronized private fun endMove() {
            moveStrings = null
            wifiLock?.let { if (it.isHeld) it.release() }
            wifiLock = null
        }

        fun startMove(ctx: Context, title: String, text: String, disable: String) {
            synchronized(this) {
                moveStrings = Triple(title, text, disable)
                if (wifiLock == null) {
                    val wm = ctx.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
                    // FULL_HIGH_PERF is deprecated since API 29 but is the only mode that keeps Wi-Fi
                    // at full speed with the screen off on 8-12; ignored (still safe) on newer.
                    @Suppress("DEPRECATION")
                    wifiLock = wm.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "FreeKmusic:move")
                        .apply { setReferenceCounted(false); acquire() }
                }
            }
            launch(ctx, title, text, disable)
        }

        fun stopMove(ctx: Context) {
            endMove()
            if (!receiving) ctx.stopService(Intent(ctx, ReceiveService::class.java))
        }

        fun start(ctx: Context, title: String, text: String, disable: String) {
            receiving = true
            launch(ctx, title, text, disable)
        }

        fun stop(ctx: Context) {
            receiving = false
            if (moveStrings == null) ctx.stopService(Intent(ctx, ReceiveService::class.java))
        }

        private fun launch(ctx: Context, title: String, text: String, disable: String) {
            val i = Intent(ctx, ReceiveService::class.java)
                .putExtra("title", title).putExtra("text", text).putExtra("disable", disable)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i)
            else ctx.startService(i)
        }

    }
}
