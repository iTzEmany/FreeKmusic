package com.codecore.player

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import com.ryanheise.audioservice.AudioServicePlugin

/**
 * Takes the library completion up again while the phone charges, with the app
 * closed: runs the app's `main()` without a window and tells Dart a job waits.
 * The engine stays cached afterwards: a media browser may have bound to it meanwhile.
 *
 * Periodic on purpose: Android ends a run after about 10 minutes, and a job that
 * asks to be rescheduled gets a back-off that grows all night; a period brings it
 * back within 15 minutes each time. With nothing left to do it slows to 6 hours.
 */
class EnrichJobService : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        if (EnrichService.running) return false // the work is already going
        EngineBridges.ensure(AudioServicePlugin.getFlutterEngine(applicationContext))
        current = this to params
        BackgroundWorkBridge.send("jobStarted") // lost on a cold start: Dart asks `jobPending`
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        current = null
        EnrichNotifications.dropJob(this)
        BackgroundWorkBridge.send("jobStopped")
        return false // periodic: the next period brings it back, without back-off
    }

    companion object {
        private const val ID = 4301
        private const val SOON_MS = 15 * 60 * 1000L
        private const val IDLE_MS = 6 * 60 * 60 * 1000L
        private const val SOON_FLEX_MS = 5 * 60 * 1000L
        private const val IDLE_FLEX_MS = 30 * 60 * 1000L
        private val main = Handler(Looper.getMainLooper())
        private var current: Pair<EnrichJobService, JobParameters>? = null

        val pending get() = current != null

        fun schedule(ctx: Context) {
            // Scheduling again would stop a running job and restart its period: only when none
            // runs, to bring the slow period back to the short one.
            val job = scheduler(ctx).getPendingJob(ID)
            if (job == null || (current == null && job.intervalMillis != SOON_MS)) submit(ctx, SOON_MS)
        }

        fun cancel(ctx: Context) {
            EnrichNotifications.dropJob(ctx)
            scheduler(ctx).cancel(ID)
        }

        fun done(ctx: Context, more: Boolean) {
            val (service, params) = current ?: return
            current = null
            EnrichNotifications.dropJob(ctx)
            service.jobFinished(params, false)
            val period = if (more) SOON_MS else IDLE_MS
            // Posted: after jobFinished has reached the system. A cancelled job stays cancelled.
            main.post {
                val job = scheduler(ctx).getPendingJob(ID)
                if (job != null && job.intervalMillis != period) submit(ctx, period)
            }
        }

        private fun scheduler(ctx: Context) = ctx.getSystemService(JobScheduler::class.java)

        private fun submit(ctx: Context, period: Long) {
            val job = JobInfo.Builder(ID, ComponentName(ctx, EnrichJobService::class.java))
                .setRequiresCharging(true)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                // With the default flex (the whole period) a new periodic job runs at once: every
                // resubmit would deliver it again. The flex puts the first run near the period's end.
                .setPeriodic(period, if (period == SOON_MS) SOON_FLEX_MS else IDLE_FLEX_MS)
                .setPersisted(true)
                .build()
            if (scheduler(ctx).schedule(job) != JobScheduler.RESULT_SUCCESS) {
                android.util.Log.w("Codecore", "charge job not scheduled")
            }
        }
    }
}
