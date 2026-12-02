package com.zeb.player

import android.content.Context
import android.net.Uri
import android.view.Surface
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.Tracks
import androidx.media3.common.VideoSize
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlayer
import io.flutter.view.TextureRegistry

/**
 * ZEB's own "Media3 + FFmpeg" engine.
 *
 * Video: hardware MediaCodec (cool, low battery), with decoder fallback.
 * Audio: Android's decoder when it has one, otherwise OUR FFmpeg build
 *        (AC3, E-AC3, DTS, TrueHD ... see tool/build_ffmpeg_ext.sh, LGPL only).
 *
 * The engine only appears in the engine list when the FFmpeg library really
 * loaded ([ffmpegLoaded]); otherwise Auto simply never offers it.
 *
 * Silent-video guard: plain ExoPlayer happily plays a film with NO sound when it
 * cannot decode the audio track. Here that situation is reported as an error, so
 * the Auto engine moves on to the next engine instead of showing a mute film.
 */
@androidx.annotation.OptIn(markerClass = [UnstableApi::class])
class ZebFfPlayer(
    ctx: Context, uri: String, surface: Surface,
    private val entry: TextureRegistry.SurfaceTextureEntry,
) : ZebNativePlayer {
    private val player: ExoPlayer
    private val loud = ZebLoudness()
    @Volatile private var wantedGainDb = 0f
    @Volatile private var error = false
    @Volatile private var everReady = false
    @Volatile private var aspect = 16.0 / 9

    init {
        val factory = DefaultRenderersFactory(ctx)
            // ON = use FFmpeg only where the phone's own decoder has no support.
            .setExtensionRendererMode(DefaultRenderersFactory.EXTENSION_RENDERER_MODE_ON)
            .setEnableDecoderFallback(true)
        player = ExoPlayer.Builder(ctx, factory).build()
        player.addListener(object : Player.Listener {
            override fun onPlaybackStateChanged(state: Int) {
                if (state == Player.STATE_READY) everReady = true
            }

            override fun onPlayerError(e: PlaybackException) { error = true }

            // The audio session appears (or changes) after the audio track is prepared:
            // the loudness effect follows it.
            override fun onAudioSessionIdChanged(audioSessionId: Int) {
                try { loud.attach(audioSessionId); loud.setGainDb(wantedGainDb) } catch (_: Throwable) {}
            }

            override fun onVideoSizeChanged(size: VideoSize) {
                if (size.width > 0 && size.height > 0) {
                    aspect = size.width * size.pixelWidthHeightRatio.toDouble() / size.height
                    entry.surfaceTexture().setDefaultBufferSize(size.width, size.height)
                }
            }

            override fun onTracksChanged(tracks: Tracks) {
                val audio = tracks.groups.filter { it.type == C.TRACK_TYPE_AUDIO }
                // Audio exists but nothing can decode it: do not play a silent film.
                if (audio.isNotEmpty() && audio.none { it.isSupported }) error = true
            }
        })
        player.setVideoSurface(surface)
        player.setMediaItem(MediaItem.fromUri(Uri.parse(uri)))
        player.prepare()
        player.playWhenReady = true
    }

    override fun state(): Map<String, Any?> {
        val dur = player.duration
        return mapOf(
            "ready" to (everReady && !error),
            "error" to error,
            "playing" to (player.isPlaying && !error),
            "position" to player.currentPosition.coerceAtLeast(0L),
            "duration" to if (dur == C.TIME_UNSET || dur < 0) 0L else dur,
            "aspect" to aspect,
        )
    }

    override fun play() { player.play() }
    override fun pause() { player.pause() }
    override fun seek(ms: Long) { player.seekTo(ms) }
    override fun speed(s: Float) { player.setPlaybackSpeed(s) }
    override fun loudness(db: Float) {
        wantedGainDb = db
        try {
            val id = player.audioSessionId
            if (id > 0) loud.attach(id)
            loud.setGainDb(db)
        } catch (_: Throwable) {}
    }
    override fun volume(v: Float) { try { player.volume = v.coerceIn(0f, 1f) } catch (_: Throwable) {} }
    override fun release() {
        try { loud.release() } catch (e: Throwable) {}
        try { player.release() } catch (e: Throwable) {}
    }

    companion object {
        /** True only when the FFmpeg native library of this build loaded on this phone. */
        fun ffmpegLoaded(): Boolean = try {
            val c = Class.forName("androidx.media3.decoder.ffmpeg.FfmpegLibrary")
            (c.getMethod("isAvailable").invoke(null) as? Boolean) ?: false
        } catch (e: Throwable) { false }
    }
}
