package com.codecore.player

import android.app.Activity
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

/**
 * The app's platform channels. A plugin, so they are registered once per engine and dropped only
 * when the engine is destroyed: the audio service keeps it alive after the activity is gone, and
 * notification buttons, network and route changes must still reach Dart. What needs an activity
 * gets it through [attach] and loses it through [detach]; no handler captures the activity.
 */
class EngineBridges : FlutterPlugin {
    var audio: AudioChannel? = null
        private set
    private var activity: Activity? = null
    private var keepOn = false // wanted by car mode: a new activity gets it again

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val messenger = binding.binaryMessenger
        val ctx = binding.applicationContext
        // yt-dlp lives in the `full` flavor only (see YtDlpChannel).
        YtDlpChannel(ctx).register(messenger)
        ImportBridge.register(messenger, ctx)
        BackgroundWorkBridge.register(messenger, ctx)
        MediaDeleteBridge.register(messenger, ctx)
        MediaPublishBridge.register(messenger, ctx)
        SaveFileBridge.register(messenger)
        StorageBridge.register(ctx, messenger)
        NetworkBridge.register(messenger, ctx)
        PowerBridge.register(messenger, ctx)
        VolumeBridge.register(messenger, ctx)
        NotifyBridge.register(messenger, ctx)
        LinkBridge.register(messenger, ctx)
        IconBridge.register(messenger, ctx)
        JamBeaconBridge.register(messenger, ctx)
        SeparationBridge.register(messenger)
        UpdateChannel.register(messenger, ctx)
        RestartChannel.register(messenger, ctx)
        IncomingBridge.register(messenger)
        ShareBridge.register(messenger, ctx)
        audio = AudioChannel(ctx, messenger)

        // Car mode: keep the screen on while it is open.
        MethodChannel(messenger, "codecore/screen").setMethodCallHandler { call, result ->
            if (call.method != "keepOn") return@setMethodCallHandler result.notImplemented()
            keepOn = call.arguments as? Boolean == true
            activity?.let(::applyKeepOn)
            result.success(null)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        // Nothing may keep pushing to the engine that is going away.
        NetworkBridge.unregister()
        PowerBridge.unregister()
        audio?.close()
        audio = null
        ShareBridge.channel = null
        ImportBridge.channel = null
        BackgroundWorkBridge.channel = null
        NotifyBridge.detach()
        IncomingBridge.detach()
        JamBeaconBridge.detach()
    }

    private fun applyKeepOn(a: Activity) {
        val window = a.window ?: return
        if (keepOn) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    companion object {
        /** Once per engine: the activity and the charge job both need the channels. */
        fun ensure(engine: FlutterEngine) {
            if (!engine.plugins.has(EngineBridges::class.java)) engine.plugins.add(EngineBridges())
        }
    }

    fun attach(a: Activity) {
        activity = a
        applyKeepOn(a)
        audio?.activity = a
        MediaDeleteBridge.attach(a)
        SaveFileBridge.attach(a)
        JamBeaconBridge.attach(a)
    }

    fun detach(a: Activity) {
        MediaDeleteBridge.detach(a)
        SaveFileBridge.detach(a)
        JamBeaconBridge.onActivityDestroyed(a)
        if (activity !== a) return
        // A recreated activity still gets the dialogs' answers.
        if (a.isFinishing) {
            audio?.answerPermissionRequests()
            CompanionResume.cancelPending()
        }
        audio?.activity = null
        activity = null
    }
}
