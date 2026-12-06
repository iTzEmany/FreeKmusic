package com.codecore.player

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.bluetooth.BluetoothDevice
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper

/**
 * Closed app: a chosen Bluetooth device connects → «<name> collegato» with a tap that opens the
 * app, which then plays (R-341). Never a bare play() here: Android 15 denies audio focus
 * without a foreground service. Enabled only while a device is chosen (R121).
 */
class ResumeReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action != BluetoothDevice.ACTION_ACL_CONNECTED) return
        val device = device(intent) ?: return
        // R121: anything not chosen is dropped before any work.
        if (device.address.uppercase() !in chosen(ctx)) return
        // The notification always comes (D-802); the companion path only makes it unneeded: if it
        // started the music, isMusicActive is true when the delay is over.
        val skip = if (blocked(ctx)) "Jam or remote session" else if (!queueSaved(ctx)) "no queue" else null
        android.util.Log.i("Codecore", "resume: chosen device connected, ${skip ?: "notification in ${DELAY_MS} ms"}")
        if (skip != null) return
        val app = ctx.applicationContext
        val pending = goAsync()
        // The output takes a moment to become Bluetooth; a live app may start meanwhile (R118).
        Handler(Looper.getMainLooper()).postDelayed({
            try {
                if (!(app.getSystemService(Context.AUDIO_SERVICE) as AudioManager).isMusicActive) {
                    post(app, name(app, device))
                }
            } catch (e: Exception) {
                android.util.Log.w("Codecore", "resume notification failed", e)
            } finally {
                pending.finish()
            }
        }, DELAY_MS)
    }

    private fun device(i: Intent): BluetoothDevice? =
        if (Build.VERSION.SDK_INT >= 33)
            i.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE, BluetoothDevice::class.java)
        else @Suppress("DEPRECATION") i.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)

    // The name needs BLUETOOTH_CONNECT from Android 12; the address is the fallback.
    private fun name(ctx: Context, d: BluetoothDevice): String = try {
        d.name
    } catch (e: SecurityException) {
        null
    } ?: d.address

    private fun post(ctx: Context, name: String) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        if (!nm.areNotificationsEnabled()) return
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, ctx.getString(R.string.resume_channel), NotificationManager.IMPORTANCE_DEFAULT)
            )
            android.app.Notification.Builder(ctx, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION") android.app.Notification.Builder(ctx)
        }
        val open = PendingIntent.getActivity(
            ctx, NOTIFICATION_ID,
            Intent(ctx, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(NotifyBridge.EXTRA_TARGET, "resume"),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        nm.notify(
            NOTIFICATION_ID,
            b.setSmallIcon(R.drawable.ic_stat_codecore)
                .setContentTitle(ctx.getString(R.string.resume_title, name))
                .setContentText(ctx.getString(R.string.resume_text))
                .setAutoCancel(true)
                .setContentIntent(open)
                .build(),
        )
    }

    companion object {
        private const val FILE = "resume"
        private const val KEY = "devices"
        private const val CHANNEL_ID = "resume"
        private const val NOTIFICATION_ID = 4202
        private const val DELAY_MS = 6000L
        private const val BLOCKED = "blocked"

        /** Dart: a Jam or remote session owns playback, so nothing may start or notify. */
        fun setBlocked(ctx: Context, on: Boolean) {
            ctx.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit().putBoolean(BLOCKED, on).apply()
        }

        fun cancelNotification(ctx: Context) =
            ctx.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)

        fun blocked(ctx: Context): Boolean =
            ctx.getSharedPreferences(FILE, Context.MODE_PRIVATE).getBoolean(BLOCKED, false)

        fun chosen(ctx: Context): Set<String> =
            ctx.getSharedPreferences(FILE, Context.MODE_PRIVATE).getStringSet(KEY, emptySet())!!

        /** Saves [addresses] and turns the manifest receiver on only when there are some (R121). */
        fun configure(ctx: Context, addresses: List<String>) {
            ctx.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit()
                .putStringSet(KEY, addresses.map { it.uppercase() }.toSet()).apply()
            ctx.packageManager.setComponentEnabledSetting(
                ComponentName(ctx, ResumeReceiver::class.java),
                if (addresses.isEmpty()) PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                else PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                PackageManager.DONT_KILL_APP,
            )
        }

        /**
         * Dart saves the queue in one JSON string, `flutter.playbackSession` (F-1301); an install from before
         * that only has the list `flutter.lastQueueIds` (prefix plus JSON), used while the session is absent.
         * shortcut: both are read as text, not decoded; upgrade if the plugin or the session format changes.
         */
        fun queueSaved(ctx: Context): Boolean {
            val p = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            return queueSavedFrom(p.getString("flutter.playbackSession", null), p.getString("flutter.lastQueueIds", null))
        }

        internal fun queueSavedFrom(session: String?, legacyIds: String?): Boolean {
            if (session != null) return Regex("\"ids\"\\s*:\\s*\\[\\s*[^\\]\\s]").containsMatchIn(session)
            val v = legacyIds ?: return false
            return v.trimEnd().let { it.isNotEmpty() && !it.endsWith("[]") }
        }
    }
}
