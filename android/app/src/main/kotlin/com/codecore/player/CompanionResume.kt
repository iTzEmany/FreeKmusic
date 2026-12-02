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
import android.media.AudioManager
import android.os.Build
import android.view.KeyEvent
import io.flutter.plugin.common.MethodChannel

/**
 * Android 12+: with a system association the device's presence starts the queue by itself,
 * without the notification (R-341). Below 31 every call says «not supported» and nothing throws.
 */
@Suppress("DEPRECATION")
object CompanionResume {
    private const val REQUEST = 4108
    private var pending: Pair<String, MethodChannel.Result>? = null

    fun supported(ctx: Context): Boolean = Build.VERSION.SDK_INT >= 31 &&
        ctx.packageManager.hasSystemFeature(PackageManager.FEATURE_COMPANION_DEVICE_SETUP)

    private fun cdm(ctx: Context) = ctx.getSystemService(Context.COMPANION_DEVICE_SERVICE) as CompanionDeviceManager

    fun associations(ctx: Context): List<String> =
        if (supported(ctx)) cdm(ctx).associations.map { it.uppercase() } else emptyList()

    fun handles(ctx: Context, address: String): Boolean = address.uppercase() in associations(ctx)

    /** The system's own dialog, shown over [activity]; answers true once the association exists. */
    @TargetApi(31)
    fun associate(activity: Activity, address: String, result: MethodChannel.Result) {
        if (!supported(activity) || pending != null) return result.success(false)
        val request = AssociationRequest.Builder()
            .addDeviceFilter(BluetoothDeviceFilter.Builder().setAddress(address).build())
            .setSingleDevice(true)
            .build()
        pending = address to result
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
    }

    @TargetApi(31)
    fun disassociate(ctx: Context, address: String): Boolean {
        if (!supported(ctx)) return false
        return try {
            cdm(ctx).stopObservingDevicePresence(address)
            cdm(ctx).disassociate(address)
            true
        } catch (e: Exception) {
            android.util.Log.w("Codecore", "companion disassociate failed", e)
            false
        }
    }

    /** True when [requestCode] was the association dialog. */
    @TargetApi(31)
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
    override fun onDeviceAppeared(address: String) {
        if (address.uppercase() !in ResumeReceiver.chosen(this) || !ResumeReceiver.queueSaved(this)) return
        if ((getSystemService(AUDIO_SERVICE) as AudioManager).isMusicActive) return
        MediaKeys.pressSurely(this, KeyEvent.KEYCODE_MEDIA_PLAY) {}
    }

    override fun onDeviceDisappeared(address: String) {}
}
