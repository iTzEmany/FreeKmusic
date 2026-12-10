package com.codecore.player

import android.content.Context
import android.net.wifi.WifiManager
import android.os.Handler
import android.os.Looper

/** A high-perf Wi-Fi lock that drops itself after [TIMEOUT_MS], like the 6 h WakeLock (WifiLock has no timed acquire). */
class TimedWifiLock(ctx: Context, tag: String) {
    private val handler = Handler(Looper.getMainLooper())
    private val expire = Runnable { release() }

    // FULL_HIGH_PERF is deprecated since API 29 but is the only mode that keeps Wi-Fi at full speed
    // with the screen off on 8-12; ignored (still safe) on newer.
    @Suppress("DEPRECATION")
    private val lock: WifiManager.WifiLock =
        (ctx.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager)
            .createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, tag)
            .apply { setReferenceCounted(false) }

    fun acquire() {
        lock.acquire()
        handler.removeCallbacks(expire)
        handler.postDelayed(expire, TIMEOUT_MS)
    }

    fun release() {
        handler.removeCallbacks(expire)
        if (lock.isHeld) lock.release()
    }

    companion object {
        const val TIMEOUT_MS = 6 * 60 * 60 * 1000L
    }
}
