package com.zeb.player

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/**
 * Keeps ZEB Player alive while playing in the background (foreground service of
 * type mediaPlayback). Shows a "playing" notification with Play/Pause and Stop
 * buttons. The service has no idea what is actually playing - it only forwards
 * the button taps to Dart (through [onAction], wired up by MainActivity) and
 * lets the player screen decide what to do and report the real state back
 * through [setPlaying].
 */
class PlaybackService : Service() {
    companion object {
        private const val CH = "zeb_playback"
        const val ACTION_TOGGLE = "com.zeb.player.action.TOGGLE"
        const val ACTION_STOP = "com.zeb.player.action.STOP"

        /** Set by MainActivity while it is alive; forwards button taps to Dart. */
        var onAction: ((String) -> Unit)? = null

        /** Set by MainActivity so Dart can correct the notification's Play/Pause icon. */
        var instance: PlaybackService? = null
    }

    private var title = "ZEB Player"
    private var playing = true

    // Keeps the CPU awake while background play is running, so Battery saver / Doze
    // does not stop the music or video sound. Released when the service stops.
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        try {
            val pm = getSystemService(POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "zeb:playback").apply {
                setReferenceCounted(false)
                acquire(6 * 60 * 60 * 1000L) // safety limit: 6 hours
            }
        } catch (_: Throwable) {}
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        try { wakeLock?.let { if (it.isHeld) it.release() } } catch (_: Throwable) {}
        wakeLock = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_TOGGLE -> {
                playing = !playing
                onAction?.invoke("toggle")
                postNotification()
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                onAction?.invoke("stop")
                stopForeground(true)
                stopSelf()
                return START_NOT_STICKY
            }
        }
        title = intent?.getStringExtra("title") ?: title
        playing = true
        postNotification()
        return START_NOT_STICKY
    }

    /** Lets Dart correct the notification if play state changed for a reason
     * other than the notification's own button (engine switch, auto-pause, etc). */
    fun setPlaying(isPlaying: Boolean) {
        playing = isPlaying
        postNotification()
    }

    private fun postNotification() {
        val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(NotificationChannel(CH, "Playback", NotificationManager.IMPORTANCE_LOW))
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), flags)
        val toggle = PendingIntent.getService(
            this, 1, Intent(this, PlaybackService::class.java).setAction(ACTION_TOGGLE), flags)
        val stop = PendingIntent.getService(
            this, 2, Intent(this, PlaybackService::class.java).setAction(ACTION_STOP), flags)

        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CH) else Notification.Builder(this)
        val playIcon = if (playing) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
        val n = b.setContentTitle(title).setContentText(if (playing) "Playing in ZEB Player" else "Paused")
            .setSmallIcon(applicationInfo.icon)
            .setContentIntent(open)
            .setOngoing(playing)
            .addAction(playIcon, if (playing) "Pause" else "Play", toggle)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Stop", stop)
            .build()
        if (Build.VERSION.SDK_INT >= 29) startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        else startForeground(1, n)
    }
}
