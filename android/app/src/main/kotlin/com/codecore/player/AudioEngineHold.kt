package com.codecore.player

import android.app.Service
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.IBinder
import android.util.Log
import com.ryanheise.audioservice.AudioService

/**
 * Binds audio_service while one of our foreground services runs. Without it,
 * removing the app from the recents can destroy the audio service and with it
 * the shared Flutter engine: the Jam, import or transfer would stop, leaving
 * only the notification.
 */
class AudioEngineHold(private val service: Service) : ServiceConnection {
    private var bound = false

    fun take() {
        if (bound) return
        bound = service.bindService(Intent(service, AudioService::class.java), this, Context.BIND_AUTO_CREATE)
        if (!bound) Log.w("Codecore", "audio service not bound")
    }

    fun drop() {
        if (bound) service.unbindService(this)
        bound = false
    }

    override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {}
    override fun onServiceDisconnected(name: ComponentName?) {}
}
