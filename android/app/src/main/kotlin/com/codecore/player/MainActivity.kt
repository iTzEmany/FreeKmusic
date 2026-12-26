package com.codecore.player

import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

/** The single activity. The platform channels live with the engine, in [EngineBridges]. */
class MainActivity : AudioServiceActivity() {
    // A restored activity gets its old launch intent again: not a new file.
    private var restored = false

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        restored = savedInstanceState != null
        super.onCreate(savedInstanceState)
    }

    override fun onResume() {
        super.onResume()
        ShareBridge.foreground = true
        ShareBridge.channel?.invokeMethod("appResumed", null)
    }

    override fun onStop() {
        super.onStop()
        // Never while the user looks at the app, nor for a rotation or the like.
        if (!isChangingConfigurations) {
            IconBridge.apply(applicationContext)
            ShareBridge.channel?.invokeMethod("appPaused", null)
        }
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        NotifyBridge.handleIntent(intent)
        IncomingBridge.handleIntent(applicationContext, intent)
    }

    override fun onPause() {
        ShareBridge.foreground = false
        super.onPause()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The engine outlives the activity: its bridges are added once and go with it.
        if (!flutterEngine.plugins.has(EngineBridges::class.java)) flutterEngine.plugins.add(EngineBridges())
        bridges(flutterEngine)?.attach(this)
        NotifyBridge.handleIntent(intent)
        if (!restored) IncomingBridge.handleIntent(applicationContext, intent)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // Only what needs this activity: the engine may live on (a Jam, music in background).
        bridges(flutterEngine)?.detach(this)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun bridges(engine: FlutterEngine) = engine.plugins.get(EngineBridges::class.java) as EngineBridges?

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        if (MediaDeleteBridge.onActivityResult(requestCode, resultCode)) return
        if (SaveFileBridge.onActivityResult(applicationContext, requestCode, resultCode, data)) return
        if (CompanionResume.onActivityResult(this, requestCode, resultCode)) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray,
    ) {
        if (JamBeaconBridge.onRequestPermissionsResult(requestCode)) return
        if (requestCode == AudioChannel.BT_REQUEST) {
            flutterEngine?.let { bridges(it)?.audio?.answerPermissionRequests() }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }
}
