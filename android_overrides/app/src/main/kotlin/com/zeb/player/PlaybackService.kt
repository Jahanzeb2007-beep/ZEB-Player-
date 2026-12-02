package com.zeb.player

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import java.io.File

/**
 * Backward-compatible PlaybackService replacement for ZEB Player.
 *
 * Video contract preserved 100%:
 * - PlaybackService.onAction: ((String) -> Unit)? receiving "toggle" and "stop"
 * - PlaybackService.instance?.setPlaying(Boolean)
 * - Intent extra "title"
 * - Partial wake lock with 6-hour safety limit
 *
 * Music extensions:
 * - Rich Notification.MediaStyle with Previous / Play-Pause / Next / Favorite / Stop
 * - Android MediaSession lock-screen & Bluetooth/headset controls via MusicSession
 */
class PlaybackService : Service() {

    companion object {
        const val CHANNEL_ID = "zeb_playback" // same id as before, so the user's notification settings stay
        const val NOTIFICATION_ID = 1
        const val ACTION_TOGGLE = "com.zeb.player.action.TOGGLE"
        const val ACTION_STOP = "com.zeb.player.action.STOP"
        const val ACTION_NEXT = "com.zeb.player.action.NEXT"
        const val ACTION_PREV = "com.zeb.player.action.PREV"
        const val ACTION_FAVORITE = "com.zeb.player.action.FAVORITE"

        @Volatile
        var instance: PlaybackService? = null

        @Volatile
        var onAction: ((String) -> Unit)? = null

        @Volatile
        var onMusicAction: ((String, Long?) -> Unit)? = null

        private const val WAKE_LOCK_TIMEOUT_MS = 6L * 60L * 60L * 1000L
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var musicSession: MusicSession? = null

    private var isMusicMode: Boolean = false
    private var currentTitle: String = "ZEB Player"
    private var currentArtist: String = ""
    private var currentAlbum: String = ""
    private var currentArtwork: Bitmap? = null
    private var currentDurationMs: Long = 0L
    private var currentPositionMs: Long = 0L
    private var isPlaying: Boolean = false
    private var isFavorite: Boolean = false
    private var compactNotification: Boolean = false

    override fun onCreate() {
        super.onCreate()
        instance = this
        ensureChannel()
        musicSession = MusicSession(this) { action, seekPosMs ->
            when (action) {
                "toggle" -> {
                    onAction?.invoke("toggle")
                    onMusicAction?.invoke("toggle", null)
                }
                "stop" -> {
                    onAction?.invoke("stop")
                    onMusicAction?.invoke("stop", null)
                }
                else -> onMusicAction?.invoke(action, seekPosMs)
            }
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        when (action) {
            ACTION_TOGGLE -> {
                // Same as the old service: flip the icon at once; Dart then reports the real state.
                isPlaying = !isPlaying
                onAction?.invoke("toggle")
                onMusicAction?.invoke("toggle", null)
                updateNotification()
                return START_NOT_STICKY
            }
            ACTION_NEXT -> {
                onMusicAction?.invoke("next", null)
                return START_NOT_STICKY
            }
            ACTION_PREV -> {
                onMusicAction?.invoke("previous", null)
                return START_NOT_STICKY
            }
            ACTION_FAVORITE -> {
                onMusicAction?.invoke("favorite", null)
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                onAction?.invoke("stop")
                onMusicAction?.invoke("stop", null)
                stopForegroundCompat()
                stopSelf()
                return START_NOT_STICKY
            }
        }

        val incomingTitle = intent?.getStringExtra("title")
        if (!incomingTitle.isNullOrBlank()) {
            currentTitle = incomingTitle
        }
        isMusicMode = intent?.getBooleanExtra("musicMode", isMusicMode) ?: isMusicMode

        isPlaying = true // a start command always means "playing now" (same as the old service)
        acquireWakeLock()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(NOTIFICATION_ID, buildNotification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIFICATION_ID, buildNotification())
        }
        return START_NOT_STICKY
    }

    /** Preserved main-app contract for video and basic callers. */
    fun setPlaying(playing: Boolean) {
        isPlaying = playing
        musicSession?.updatePlaybackState(playing, currentPositionMs)
        updateNotification()
    }

    /** Rich metadata setter called by MusicNative when playing music. */
    fun setMusicMetadata(
        title: String,
        artist: String,
        album: String,
        artworkPath: String,
        durationMs: Long,
        positionMs: Long,
        playing: Boolean,
        favorite: Boolean,
        compact: Boolean
    ) {
        isMusicMode = true
        currentTitle = title.ifBlank { "ZEB Music" }
        currentArtist = artist
        currentAlbum = album
        currentDurationMs = durationMs
        currentPositionMs = positionMs
        isPlaying = playing
        isFavorite = favorite
        compactNotification = compact

        currentArtwork = loadScaledBitmap(artworkPath)
        musicSession?.updateMetadata(
            title = currentTitle,
            artist = currentArtist,
            album = currentAlbum,
            durationMs = currentDurationMs,
            artwork = currentArtwork
        )
        musicSession?.updatePlaybackState(playing, positionMs)
        updateNotification()
    }

    private fun loadScaledBitmap(path: String): Bitmap? {
        if (path.isBlank()) return null
        return try {
            val f = File(path)
            if (!f.exists()) return null
            val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
            BitmapFactory.decodeFile(f.absolutePath, opts)
        } catch (_: Throwable) {
            null
        }
    }

    private fun updateNotification() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        nm.notify(NOTIFICATION_ID, buildNotification())
    }

    private fun buildNotification(): Notification {
        val togglePi = actionPendingIntent(ACTION_TOGGLE, 1)
        val stopPi = actionPendingIntent(ACTION_STOP, 2)
        val prevPi = actionPendingIntent(ACTION_PREV, 3)
        val nextPi = actionPendingIntent(ACTION_NEXT, 4)
        val favPi = actionPendingIntent(ACTION_FAVORITE, 5)

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentPi = PendingIntent.getActivity(
            this,
            0,
            launchIntent ?: Intent(),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        builder
            .setContentTitle(currentTitle)
            .setContentText(
                if (isMusicMode && currentArtist.isNotBlank()) currentArtist
                else if (isPlaying) "Playing in ZEB Player" else "Paused"
            )
            .setSmallIcon(applicationInfo.icon)
            .setContentIntent(contentPi)
            .setOngoing(isPlaying)
            .setOnlyAlertOnce(true)

        if (isMusicMode) {
            if (currentAlbum.isNotBlank()) {
                builder.setSubText(currentAlbum)
            }
            currentArtwork?.let { builder.setLargeIcon(it) }

            builder.addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_previous,
                    "Previous",
                    prevPi
                ).build()
            )
            builder.addAction(
                Notification.Action.Builder(
                    if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
                    if (isPlaying) "Pause" else "Play",
                    togglePi
                ).build()
            )
            builder.addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_next,
                    "Next",
                    nextPi
                ).build()
            )
            if (!compactNotification) {
                builder.addAction(
                    Notification.Action.Builder(
                        if (isFavorite) android.R.drawable.btn_star_big_on else android.R.drawable.btn_star_big_off,
                        "Favorite",
                        favPi
                    ).build()
                )
            }
            builder.addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_menu_close_clear_cancel,
                    "Stop",
                    stopPi
                ).build()
            )

            val style = Notification.MediaStyle()
            val token = musicSession?.sessionToken
            if (token != null) {
                style.setMediaSession(token)
            }
            style.setShowActionsInCompactView(0, 1, 2)
            builder.setStyle(style)
        } else {
            // Exact backward-compatible video mode: Play/Pause and Stop only
            builder.addAction(
                Notification.Action.Builder(
                    if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
                    if (isPlaying) "Pause" else "Play",
                    togglePi
                ).build()
            )
            builder.addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_menu_close_clear_cancel,
                    "Stop",
                    stopPi
                ).build()
            )
        }

        return builder.build()
    }

    private fun actionPendingIntent(action: String, reqCode: Int): PendingIntent {
        val intent = Intent(this, PlaybackService::class.java).apply { this.action = action }
        return PendingIntent.getService(
            this,
            reqCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            val existing = nm.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "ZEB Media Playback",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Audio and video background playback controls"
                    setShowBadge(false)
                }
                nm.createNotificationChannel(ch)
            }
        }
    }

    private fun acquireWakeLock() {
        try {
            if (wakeLock == null) {
                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ZEBPlayer:PlaybackWakeLock")
                wakeLock?.setReferenceCounted(false)
            }
            if (wakeLock?.isHeld == false) {
                wakeLock?.acquire(WAKE_LOCK_TIMEOUT_MS)
            }
        } catch (_: Throwable) {
        }
    }

    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Throwable) {
        }
        musicSession?.release()
        instance = null
        super.onDestroy()
    }
}
