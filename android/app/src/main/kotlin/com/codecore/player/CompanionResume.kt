package com.codecore.player

import android.annotation.TargetApi
import android.app.Activity
import android.companion.AssociationRequest
import android.companion.BluetoothDeviceFilter
import android.companion.CompanionDeviceManager
import android.companion.CompanionDeviceService
import android.content.Context
import android.content.Intent
import android.content.IntentSender
import android.content.pm.PackageManager
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.KeyEvent
import io.flutter.plugin.common.MethodChannel

/**
 * Android 12+: with a system association the device's presence starts the queue by itself,
 * without the notification (R-341). Below 31 every call says «not supported» and nothing throws.
 */
object CompanionResume {
    private const val REQUEST = 4108
    private var pending: Pair<String, MethodChannel.Result>? = null

    fun supported(ctx: Context): Boolean = Build.VERSION.SDK_INT >= 31 &&
        ctx.packageManager.hasSystemFeature(PackageManager.FEATURE_COMPANION_DEVICE_SETUP)

    private fun cdm(ctx: Context) = ctx.getSystemService(Context.COMPANION_DEVICE_SERVICE) as CompanionDeviceManager

    @Suppress("DEPRECATION") // associations: List<String> until API 36's AssociationInfo
    fun associations(ctx: Context): List<String> =
        if (supported(ctx)) cdm(ctx).associations.map { it.uppercase() } else emptyList()

    /** The system's own dialog, shown over [activity]; answers true once the association exists. */
    @TargetApi(31)
    @Suppress("DEPRECATION") // associate(request, Callback, Handler) until API 33's Executor form
    fun associate(activity: Activity, address: String, result: MethodChannel.Result) {
        if (!supported(activity) || pending != null) return result.success(false)
        val request = AssociationRequest.Builder()
            .addDeviceFilter(BluetoothDeviceFilter.Builder().setAddress(address).build())
            .setSingleDevice(true)
            .build()
        pending = address to result
        try {
            cdm(activity).associate(request, object : CompanionDeviceManager.Callback() {
                override fun onDeviceFound(chooser: IntentSender) {
                    try {
                        activity.startIntentSenderForResult(chooser, REQUEST, null, 0, 0, 0)
                    } catch (e: Exception) {
                        android.util.Log.w("Codecore", "companion dialog failed", e)
                        finish(false)
                    }
                }
                override fun onFailure(error: CharSequence?) {
                    android.util.Log.w("Codecore", "companion association refused: $error")
                    finish(false)
                }
            }, null)
        } catch (e: Exception) {
            // Never leave `pending` set: every later associate would answer false.
            android.util.Log.w("Codecore", "companion associate failed", e)
            finish(false)
        }
    }

    /** The activity (and its engine) is going away: the dialog's answer has nowhere to go. */
    fun cancelPending() = finish(false)

    @TargetApi(31)
    @Suppress("DEPRECATION") // disassociate(String) until API 36's association id; stopObserving too
    fun disassociate(ctx: Context, address: String): Boolean {
        if (!supported(ctx)) return false
        try {
            cdm(ctx).stopObservingDevicePresence(address)
        } catch (e: Exception) {
            // Not observed (the start failed earlier): the association must still go.
            android.util.Log.w("Codecore", "companion stop observing failed", e)
        }
        return try {
            cdm(ctx).disassociate(address)
            true
        } catch (e: Exception) {
            android.util.Log.w("Codecore", "companion disassociate failed", e)
            false
        }
    }

    /** True when [requestCode] was the association dialog. */
    @TargetApi(31)
    @Suppress("DEPRECATION") // startObservingDevicePresence(String) until API 36
    fun onActivityResult(ctx: Context, requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQUEST) return false
        val ok = resultCode == Activity.RESULT_OK
        val address = pending?.first
        if (ok && address != null) {
            try { cdm(ctx).startObservingDevicePresence(address) } catch (e: Exception) {
                android.util.Log.w("Codecore", "companion presence not observed", e)
            }
        }
        finish(ok)
        return true
    }

    private fun finish(ok: Boolean) {
        pending?.second?.success(ok)
        pending = null
    }
}

/** The system tells us a chosen, associated device is near: start the saved queue (foreground exemption). */
@TargetApi(31)
class CompanionResumeService : CompanionDeviceService() {
    @Suppress("DEPRECATION") // onDeviceAppeared(String) until API 33's AssociationInfo
    override fun onDeviceAppeared(address: String) {
        if (address.uppercase() !in ResumeReceiver.chosen(this) || !ResumeReceiver.queueSaved(this)) return
        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
        val handler = Handler(Looper.getMainLooper())
        val end = SystemClock.uptimeMillis() + WAIT_MS
        // Presence comes before the A2DP route: play only once the output is Bluetooth. If it
        // never is, nothing starts and the receiver's notification (6 s) is what the user gets.
        handler.post(object : Runnable {
            override fun run() {
                if (ResumeReceiver.blocked(this@CompanionResumeService) || audio.isMusicActive) return
                if (audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any { it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP }) {
                    MediaKeys.pressSurely(this@CompanionResumeService, KeyEvent.KEYCODE_MEDIA_PLAY) {}
                } else if (SystemClock.uptimeMillis() < end) {
                    handler.postDelayed(this, 250)
                }
            }
        })
    }

    @Suppress("DEPRECATION")
    override fun onDeviceDisappeared(address: String) {}

    private companion object {
        const val WAIT_MS = 4000L // less than the receiver's notification delay
    }
}
