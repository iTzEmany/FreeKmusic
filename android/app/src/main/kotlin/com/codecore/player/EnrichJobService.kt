package com.codecore.player

import android.app.ActivityManager
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import com.ryanheise.audioservice.AudioService
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngineCache

/**
 * Takes the library completion up again while the phone charges, with the app
 * closed: runs the app's `main()` without a window and tells Dart a job waits.
 *
 * Periodic on purpose: Android ends a run after about 10 minutes, and a job that
 * asks to be rescheduled gets a back-off that grows all night; a period brings it
 * back within 15 minutes each time. With nothing left to do it slows to 6 hours.
 */
class EnrichJobService : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        if (EnrichService.running) return false // the work is already going
        main.removeCallbacksAndMessages(null)
        if (FlutterEngineCache.getInstance().get(AudioServicePlugin.getFlutterEngineId()) == null) ownsEngine = true
        EngineBridges.ensure(AudioServicePlugin.getFlutterEngine(applicationContext))
        current = this to params
        BackgroundWorkBridge.send("jobStarted") // lost on a cold start: Dart asks `jobPending`
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        current = null
        BackgroundWorkBridge.send("jobStopped")
        releaseLater(applicationContext)
        return false // periodic: the next period brings it back, without back-off
    }

    companion object {
        private const val ID = 4301
        private const val SOON_MS = 15 * 60 * 1000L
        private const val IDLE_MS = 6 * 60 * 60 * 1000L
        private val main = Handler(Looper.getMainLooper())
        private var current: Pair<EnrichJobService, JobParameters>? = null
        /** The engine was created by a job and is still ours to release. */
        private var ownsEngine = false

        val pending get() = current != null

        fun schedule(ctx: Context) {
            // Scheduling again would stop a running job and restart its period.
            if (scheduler(ctx).getPendingJob(ID) == null) submit(ctx, SOON_MS)
        }

        fun cancel(ctx: Context) = scheduler(ctx).cancel(ID)

        fun done(ctx: Context, more: Boolean) {
            val (service, params) = current ?: return
            current = null
            service.jobFinished(params, false)
            val period = if (more) SOON_MS else IDLE_MS
            // Posted: after jobFinished has reached the system. A cancelled job stays cancelled.
            main.post {
                val job = scheduler(ctx).getPendingJob(ID)
                if (job != null && job.intervalMillis != period) submit(ctx, period)
                releaseLater(ctx)
            }
        }

        private fun scheduler(ctx: Context) = ctx.getSystemService(JobScheduler::class.java)

        private fun submit(ctx: Context, period: Long) {
            val job = JobInfo.Builder(ID, ComponentName(ctx, EnrichJobService::class.java))
                .setRequiresCharging(true)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                .setPeriodic(period)
                .setPersisted(true)
                .build()
            if (scheduler(ctx).schedule(job) != JobScheduler.RESULT_SUCCESS) {
                android.util.Log.w("Codecore", "charge job not scheduled")
            }
        }

        /** The delay lets Dart close what it has in hand. */
        private fun releaseLater(ctx: Context) {
            val app = ctx.applicationContext
            main.postDelayed({
                if (ownsEngine && current == null && !engineNeeded(app)) {
                    ownsEngine = false
                    AudioServicePlugin.disposeFlutterEngine() // keeps it if an activity is attached
                }
            }, 5000)
        }

        /** Playback, import, receive or completion: any of our foreground services, or a started player. */
        @Suppress("DEPRECATION") // getRunningServices still lists the caller's own services
        private fun engineNeeded(ctx: Context): Boolean = EnrichService.running ||
            ctx.getSystemService(ActivityManager::class.java).getRunningServices(Int.MAX_VALUE).any {
                it.service.packageName == ctx.packageName &&
                    (it.foreground || (it.started && it.service.className == AudioService::class.java.name))
            }
    }
}
