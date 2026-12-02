package com.zeb.player

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Handler
import android.os.Looper
import android.view.KeyEvent

/**
 * Platform MediaSession (API 21+) for lock-screen controls, Bluetooth AVRCP,
 * and single/double/triple-press earphone button detection.
 * Requires zero external AndroidX Media dependencies.
 */
class MusicSession(
    context: Context,
    private val onCommand: (action: String, seekPositionMs: Long?) -> Unit
) {
    private val session: MediaSession = MediaSession(context, "ZebMusicSession")
    private val handler = Handler(Looper.getMainLooper())
    private var tapCount = 0
    private val tapRunnable = Runnable {
        val count = tapCount
        tapCount = 0
        when (count) {
            1 -> MusicNative.emitMediaButton("single")
            2 -> MusicNative.emitMediaButton("double")
            else -> MusicNative.emitMediaButton("triple")
        }
    }

    val sessionToken: MediaSession.Token
        get() = session.sessionToken

    init {
        session.setCallback(object : MediaSession.Callback() {
            override fun onPlay() {
                onCommand("toggle", null)
            }

            override fun onPause() {
                onCommand("toggle", null)
            }

            override fun onSkipToNext() {
                onCommand("next", null)
            }

            override fun onSkipToPrevious() {
                onCommand("previous", null)
            }

            override fun onStop() {
                onCommand("stop", null)
            }

            override fun onSeekTo(pos: Long) {
                onCommand("seek", pos)
            }

            override fun onMediaButtonEvent(mediaButtonIntent: Intent): Boolean {
                val event: KeyEvent? = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
                    mediaButtonIntent.getParcelableExtra(Intent.EXTRA_KEY_EVENT, KeyEvent::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    mediaButtonIntent.getParcelableExtra(Intent.EXTRA_KEY_EVENT)
                }
                if (event != null && event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
                    when (event.keyCode) {
                        KeyEvent.KEYCODE_HEADSETHOOK,
                        KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE -> {
                            tapCount++
                            handler.removeCallbacks(tapRunnable)
                            handler.postDelayed(tapRunnable, 360L)
                            return true
                        }
                        KeyEvent.KEYCODE_MEDIA_NEXT -> {
                            onCommand("next", null)
                            return true
                        }
                        KeyEvent.KEYCODE_MEDIA_PREVIOUS -> {
                            onCommand("previous", null)
                            return true
                        }
                    }
                }
                return super.onMediaButtonEvent(mediaButtonIntent)
            }
        })
        session.isActive = true
    }

    fun updateMetadata(
        title: String,
        artist: String,
        album: String,
        durationMs: Long,
        artwork: Bitmap?
    ) {
        val builder = MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, title)
            .putString(MediaMetadata.METADATA_KEY_ARTIST, artist)
            .putString(MediaMetadata.METADATA_KEY_ALBUM, album)
            .putLong(MediaMetadata.METADATA_KEY_DURATION, durationMs)
        if (artwork != null) {
            builder.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, artwork)
        }
        session.setMetadata(builder.build())
    }

    fun updatePlaybackState(playing: Boolean, positionMs: Long) {
        val actions = PlaybackState.ACTION_PLAY or
            PlaybackState.ACTION_PAUSE or
            PlaybackState.ACTION_PLAY_PAUSE or
            PlaybackState.ACTION_SKIP_TO_NEXT or
            PlaybackState.ACTION_SKIP_TO_PREVIOUS or
            PlaybackState.ACTION_SEEK_TO or
            PlaybackState.ACTION_STOP

        val state = PlaybackState.Builder()
            .setActions(actions)
            .setState(
                if (playing) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                positionMs,
                1.0f
            )
            .build()
        session.setPlaybackState(state)
    }

    fun release() {
        handler.removeCallbacks(tapRunnable)
        session.isActive = false
        session.release()
    }
}
