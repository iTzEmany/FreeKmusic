package com.codecore.player

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log

/**
 * Keeps the library completion going once the app has left the screen. Started by
 * Dart while the app may still start a foreground service; Dart gives the texts
 * and the progress and decides when to stop (battery, nothing left).
 */
class EnrichService : Service() {
    private var wake: PowerManager.WakeLock? = null
    private var wifi: TimedWifiLock? = null
    private val engine = AudioEngineHold(this)

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            val n = EnrichNotifications.progress(this, EnrichNotifications.last)
            if (Build.VERSION.SDK_INT >= 34) {
                startForeground(EnrichNotifications.ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            } else {
                startForeground(EnrichNotifications.ID, n)
            }
        } catch (e: IllegalStateException) { // ForegroundServiceStartNotAllowedException (31+)
            Log.w("Codecore", "completion service not allowed", e)
            wanted = false
            BackgroundWorkBridge.send("notStarted")
            stopSelf()
            return START_NOT_STICKY
        }
        // Stopped before this ran: startForeground had to be called first (Android 8+).
        if (!wanted) {
            stopSelf()
            return START_NOT_STICKY
        }
        instance = this
        EnrichNotifications.dropJob(this) // ours replaces the charge job's
        engine.take()
        keepAwake()
        // Not sticky: after a kill the charge job brings the work back.
        return START_NOT_STICKY
    }

    /** Each progress renews the locks: a run that hangs lets the phone sleep again. */
    private fun keepAwake() {
        val lock = wake ?: (getSystemService(POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "codecore:enrich")
            .apply { setReferenceCounted(false) }
            .also { wake = it }
        lock.acquire(TIMEOUT_MS)
        (wifi ?: TimedWifiLock(this, "codecore:enrich").also { wifi = it }).acquire()
    }

    private fun letSleep() {
        wake?.takeIf { it.isHeld }?.release()
        wifi?.release()
    }

    override fun onDestroy() {
        // After a [stop], a newer start may already be on its way: leave its state alone.
        if (instance === this) {
            instance = null
            wanted = false
        }
        letSleep()
        engine.drop()
        super.onDestroy()
    }

    companion object {
        private const val TIMEOUT_MS = 30 * 60 * 1000L

        @Volatile private var instance: EnrichService? = null
        @Volatile private var wanted = false

        /** Started or about to be. */
        val running get() = wanted

        /** False when the system refuses a start from the background. */
        fun start(ctx: Context, p: EnrichNotifications.Progress): Boolean {
            EnrichNotifications.last = p
            wanted = true
            if (instance != null) {
                show(ctx, p)
                return true
            }
            val i = Intent(ctx, EnrichService::class.java)
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i)
                else ctx.startService(i)
                true
            } catch (e: IllegalStateException) {
                Log.w("Codecore", "completion service not started", e)
                wanted = false
                false
            }
        }

        /** [awake] false: only waiting (for the network), the phone may sleep. */
        fun update(ctx: Context, text: String, done: Int, total: Int, awake: Boolean) {
            EnrichNotifications.last = EnrichNotifications.last.copy(text = text, done = done, total = total)
            if (instance == null) return
            show(ctx, EnrichNotifications.last)
            if (!awake) instance?.letSleep()
        }

        /** The charge job's notification, while no service has one. */
        fun notice(ctx: Context, p: EnrichNotifications.Progress) {
            if (instance != null || !EnrichJobService.pending) return
            ctx.getSystemService(NotificationManager::class.java)
                .notify(EnrichNotifications.JOB_ID, EnrichNotifications.progress(ctx, p, TIMEOUT_MS))
        }

        private fun show(ctx: Context, p: EnrichNotifications.Progress) {
            instance?.keepAwake()
            ctx.getSystemService(NotificationManager::class.java)
                .notify(EnrichNotifications.ID, EnrichNotifications.progress(ctx, p))
        }

        fun stop(ctx: Context) {
            wanted = false
            // Not yet in the foreground: onStartCommand stops it (stopping now would crash).
            if (instance == null) return
            instance = null
            ctx.stopService(Intent(ctx, EnrichService::class.java))
        }
    }
}

object EnrichNotifications {
    private const val CHANNEL = "enrich"
    const val ID = 4203
    /** Apart from [ID]: a service stopping removes its own id, late. */
    const val JOB_ID = 4204
    const val ACTION_PAUSE = "com.codecore.player.ENRICH_PAUSE"

    data class Progress(val title: String, val text: String, val done: Int, val total: Int, val pauseLabel: String?)

    @Volatile
    var last = Progress("FreeKmusic", "", 0, 0, null)

    fun dropJob(ctx: Context) = ctx.getSystemService(NotificationManager::class.java).cancel(JOB_ID)

    /** [timeoutMs]: gone by itself if the process dies with it on screen. */
    fun progress(ctx: Context, p: Progress, timeoutMs: Long = 0): Notification {
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            ctx.getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, ctx.getString(R.string.channel_enrich), NotificationManager.IMPORTANCE_LOW)
            )
            Notification.Builder(ctx, CHANNEL)
        } else {
            @Suppress("DEPRECATION") Notification.Builder(ctx)
        }
        val open = PendingIntent.getActivity(
            ctx, 4,
            Intent(ctx, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        b.setSmallIcon(R.drawable.ic_stat_codecore)
            .setContentTitle(p.title)
            .setContentText(p.text)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(open)
        if (timeoutMs > 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) b.setTimeoutAfter(timeoutMs)
        if (p.total > 0) b.setProgress(p.total, p.done, false) else b.setProgress(0, 0, true)
        if (p.pauseLabel != null) {
            val pause = PendingIntent.getBroadcast(
                ctx, 5, Intent(ctx, EnrichActionReceiver::class.java).setAction(ACTION_PAUSE),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            b.addAction(Notification.Action.Builder(
                android.graphics.drawable.Icon.createWithResource(ctx, R.drawable.ic_stat_codecore),
                p.pauseLabel, pause).build())
        }
        return b.build()
    }
}

/** «Pausa» on the notification; Dart stops the service. */
class EnrichActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == EnrichNotifications.ACTION_PAUSE) BackgroundWorkBridge.send("pause")
    }
}
