package com.codecore.player

import android.Manifest
import android.app.Activity
import android.bluetooth.BluetoothA2dp
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * `codecore/audio`: output route, Bluetooth, resume and companion. Lives as long as the engine;
 * only the two system dialogs need [activity], and answer `no_activity` without one.
 */
class AudioChannel(private val ctx: Context, messenger: BinaryMessenger) {
    var activity: Activity? = null

    private val main = Handler(Looper.getMainLooper())
    private var deviceCallback: AudioDeviceCallback? = null
    private var btReceiver: BroadcastReceiver? = null
    private val btPermissionResults = mutableListOf<MethodChannel.Result>()

    // Where the sound goes (headphones or speaker): the equalizer keeps a
    // curve for each.
    private val audio = MethodChannel(messenger, "codecore/audio")

    init {
        audio.setMethodCallHandler { call, result ->
            when (call.method) {
                "outputRoute" -> result.success(currentOutputRoute())
                "bluetoothOutputs" -> bluetoothOutputs(result)
                "netPrefix" -> netPrefix(result)
                "bluetoothBonded" -> result.success(bluetoothBonded())
                "setResumeBlocked" -> {
                    ResumeReceiver.setBlocked(ctx, call.arguments<Boolean>() ?: false)
                    result.success(null)
                }
                "cancelResumeNotification" -> {
                    ResumeReceiver.cancelNotification(ctx)
                    result.success(null)
                }
                "bluetoothOutputActive" -> result.success(bluetoothOutputActive())
                "bluetoothPermission" -> result.success(hasBluetoothPermission())
                "requestBluetoothPermission" -> requestBluetoothPermission(result)
                "setResumeDevices" -> {
                    ResumeReceiver.configure(ctx, call.arguments<List<String>>() ?: emptyList())
                    result.success(null)
                }
                "companionSupported" -> result.success(CompanionResume.supported(ctx))
                "companionAssociations" -> result.success(CompanionResume.associations(ctx))
                "companionAssociate" -> associate(call.arguments<String>(), result)
                "companionDisassociate" -> call.arguments<String>()?.let { result.success(CompanionResume.disassociate(ctx, it)) }
                    ?: result.error("bad_args", "companionDisassociate: address missing", null)
                else -> result.notImplemented()
            }
        }
        registerBluetoothReceiver(audio)
        val audioManager = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val cb = object : AudioDeviceCallback() {
            override fun onAudioDevicesAdded(added: Array<out AudioDeviceInfo>) {
                pushRoute(audio)
                if (added.any { it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP }) {
                    audio.invokeMethod("bluetoothOutputSeen", null)
                }
            }
            override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) = pushRoute(audio)
        }
        deviceCallback = cb
        audioManager.registerAudioDeviceCallback(cb, main)

    }

    /** The engine goes away: stop listening, stop sending. */
    fun close() {
        deviceCallback?.let {
            (ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager).unregisterAudioDeviceCallback(it)
        }
        deviceCallback = null
        unregisterBluetoothReceiver()
        audio.setMethodCallHandler(null)
    }

    private fun associate(address: String?, result: MethodChannel.Result) {
        if (address == null) return result.error("bad_args", "companionAssociate: address missing", null)
        CompanionResume.associate(activity ?: return noActivity(result), address, result)
    }

    private fun noActivity(result: MethodChannel.Result) =
        result.error("no_activity", "the app is not on screen", null)

    companion object {
        const val BT_REQUEST = 4107
    }

    // Before Android 12 the legacy BLUETOOTH permission is install-time.
    private fun hasBluetoothPermission(): Boolean =
        Build.VERSION.SDK_INT < 31 ||
            ctx.checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) == PackageManager.PERMISSION_GRANTED

    private fun requestBluetoothPermission(result: MethodChannel.Result) {
        if (hasBluetoothPermission()) return result.success(true)
        val a = activity ?: return noActivity(result)
        val first = btPermissionResults.isEmpty()
        btPermissionResults.add(result)
        if (first) a.requestPermissions(arrayOf(Manifest.permission.BLUETOOTH_CONNECT), BT_REQUEST)
    }

    /** Every waiting request gets the same, current answer. */
    fun answerPermissionRequests() {
        val granted = hasBluetoothPermission()
        val waiting = btPermissionResults.toList()
        btPermissionResults.clear()
        waiting.forEach { it.success(granted) }
    }

    private fun bluetoothOutputActive(): Boolean = try {
        (ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager)
            .getDevices(AudioManager.GET_DEVICES_OUTPUTS)
            .any { it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP }
    } catch (e: Exception) {
        android.util.Log.w("Codecore", "bluetooth active check failed", e)
        false
    }

    private fun registerBluetoothReceiver(audio: MethodChannel) {
        unregisterBluetoothReceiver()
        val r = object : BroadcastReceiver() {
            override fun onReceive(c: Context?, i: Intent?) {
                audio.invokeMethod("bluetoothChanged", null)
                connectedEvent(i)?.let { audio.invokeMethod("bluetoothConnected", it) }
            }
        }
        btReceiver = r
        try {
            val f = IntentFilter(BluetoothA2dp.ACTION_CONNECTION_STATE_CHANGED)
            // EXPORTED: the broadcast comes from the Bluetooth process (uid 1002), which a
            // NOT_EXPORTED receiver never gets; it is a protected broadcast, so no spoofing.
            if (Build.VERSION.SDK_INT >= 33) ctx.registerReceiver(r, f, Context.RECEIVER_EXPORTED)
            else ctx.registerReceiver(r, f)
        } catch (e: Exception) {
            android.util.Log.w("Codecore", "bluetooth receiver failed", e)
            btReceiver = null
        }
    }

    /** `{address, name}` when [i] says an A2DP device just connected (name needs the permission). */
    private fun connectedEvent(i: Intent?): Map<String, String>? {
        if (i?.getIntExtra(BluetoothProfile.EXTRA_STATE, -1) != BluetoothProfile.STATE_CONNECTED) return null
        return try {
            val d = if (Build.VERSION.SDK_INT >= 33)
                i.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE, BluetoothDevice::class.java)
            else @Suppress("DEPRECATION") i.getParcelableExtra<BluetoothDevice>(BluetoothDevice.EXTRA_DEVICE)
            d ?: return null
            mapOf("address" to d.address, "name" to ((if (hasBluetoothPermission()) d.name else null) ?: d.address))
        } catch (e: Exception) {
            android.util.Log.w("Codecore", "bluetooth connected event failed", e)
            null
        }
    }

    private fun unregisterBluetoothReceiver() {
        btReceiver?.let {
            try { ctx.unregisterReceiver(it) } catch (e: Exception) {
                android.util.Log.w("Codecore", "bluetooth receiver gone", e)
            }
        }
        btReceiver = null
    }

    /**
     * `[{address, prefix}]` of the up, non-loopback IPv4 interfaces. NetworkInterface
     * (not ConnectivityManager's LinkProperties) because it also lists the hotspot's.
     */
    private fun netPrefix(result: MethodChannel.Result) {
        Thread {
            val out = try {
                java.util.Collections.list(java.net.NetworkInterface.getNetworkInterfaces())
                    .filter { it.isUp && !it.isLoopback }
                    .flatMap { it.interfaceAddresses }
                    .filter { it.address is java.net.Inet4Address }
                    .map { mapOf("address" to it.address.hostAddress, "prefix" to it.networkPrefixLength.toInt()) }
            } catch (e: Exception) {
                android.util.Log.w("Codecore", "net prefix failed", e)
                emptyList()
            }
            main.post { result.success(out) }
        }.start()
    }

    /** Paired audio devices, connected or not, in the shape of [bluetoothOutputs]; never throws. */
    private fun bluetoothBonded(): Map<String, Any?> {
        if (!hasBluetoothPermission()) return mapOf("permission" to false, "outputs" to emptyList<Any>(), "ok" to true)
        return try {
            val adapter = (ctx.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter
            val devices = adapter?.bondedDevices.orEmpty()
                .filter { it.bluetoothClass?.majorDeviceClass == android.bluetooth.BluetoothClass.Device.Major.AUDIO_VIDEO }
                .map { mapOf("name" to it.name, "address" to it.address, "deviceClass" to it.bluetoothClass?.deviceClass) }
            mapOf("permission" to true, "outputs" to devices, "ok" to true)
        } catch (e: Exception) {
            android.util.Log.w("Codecore", "bluetooth bonded failed", e)
            mapOf("permission" to hasBluetoothPermission(), "outputs" to emptyList<Any>(), "ok" to false)
        }
    }

    /** `{permission, outputs: [{name, address, deviceClass}]}`; never throws, answers once. */
    private fun bluetoothOutputs(result: MethodChannel.Result) {
        var answered = false
        // ok=false: the read failed (timeout, exception); an empty list with ok=true is real.
        fun reply(permission: Boolean, outputs: List<Map<String, Any?>>, ok: Boolean = true) {
            if (answered) return
            answered = true
            result.success(mapOf("permission" to permission, "outputs" to outputs, "ok" to ok))
        }
        if (!hasBluetoothPermission()) return reply(false, emptyList())
        try {
            val adapter = (ctx.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter
            // With Bluetooth off the proxy would only connect once it is turned on.
            if (adapter == null || !adapter.isEnabled) return reply(true, emptyList())
            var proxy: BluetoothProfile? = null
            fun close() {
                proxy?.let { adapter.closeProfileProxy(BluetoothProfile.A2DP, it) }
                proxy = null
            }
            val timeout = Runnable {
                // Bluetooth turned off meanwhile: the speaker really is gone.
                reply(hasBluetoothPermission(), emptyList(), !adapter.isEnabled)
                close()
            }
            val ok = adapter.getProfileProxy(ctx, object : BluetoothProfile.ServiceListener {
                override fun onServiceConnected(profile: Int, p: BluetoothProfile) {
                    main.removeCallbacks(timeout)
                    proxy = p
                    try {
                        reply(true, p.connectedDevices.map {
                            mapOf(
                                "name" to it.name,
                                "address" to it.address,
                                "deviceClass" to it.bluetoothClass?.deviceClass,
                            )
                        })
                    } catch (e: Exception) {
                        android.util.Log.w("Codecore", "bluetooth outputs failed", e)
                        reply(hasBluetoothPermission(), emptyList(), false)
                    } finally {
                        close()
                    }
                }
                override fun onServiceDisconnected(profile: Int) {}
            }, BluetoothProfile.A2DP)
            if (ok) main.postDelayed(timeout, 3000) else reply(true, emptyList(), false)
        } catch (e: Exception) {
            android.util.Log.w("Codecore", "bluetooth outputs failed", e)
            reply(hasBluetoothPermission(), emptyList(), false)
        }
    }

    private fun pushRoute(audio: MethodChannel) {
        audio.invokeMethod("outputRoute", currentOutputRoute())
    }

    /** `headphones` when wired, Bluetooth or USB headphones are connected, else `speaker`. */
    private fun currentOutputRoute(): String {
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val types = mutableSetOf(
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
            AudioDeviceInfo.TYPE_USB_HEADSET,
        )
        if (Build.VERSION.SDK_INT >= 31) types.add(AudioDeviceInfo.TYPE_BLE_HEADSET)
        val headphones = am.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any { it.type in types }
        return if (headphones) "headphones" else "speaker"
    }
}
