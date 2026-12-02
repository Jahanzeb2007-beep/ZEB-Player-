package com.zeb.player

import android.content.Context
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.view.Surface
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.view.TextureRegistry

interface ZebNativePlayer {
    fun state(): Map<String, Any?>
    fun play()
    fun pause()
    fun seek(ms: Long)
    fun speed(s: Float)
    fun release()
    /** Extra clean loudness in dB (0 = none), added before a peak limiter. Engines without it ignore it. */
    fun loudness(db: Float) {}
    /** Player-internal volume 0..1 (mute, sleep fade). */
    fun volume(v: Float) {}
}

/**
 * Kotlin-side engines: Android system MediaPlayer and ZEB's own Media3+FFmpeg engine
 * ("zebff", see ZebFfPlayer.kt). zebff is offered only when its native library is really
 * part of this build.
 */
class NativeEngines(private val ctx: Context, private val flutter: FlutterEngine) {
    private var player: ZebNativePlayer? = null
    private var entry: TextureRegistry.SurfaceTextureEntry? = null
    private var surface: Surface? = null

    fun available(): List<String> {
        val l = mutableListOf("system")
        // Own Media3 + FFmpeg engine: only when its native library really loaded (16 KB aligned build).
        if (ZebFfPlayer.ffmpegLoaded()) l += "zebff"
        return l
    }

    fun create(engine: String, uri: String): Long {
        release()
        val e = flutter.renderer.createSurfaceTexture()
        entry = e
        val s = Surface(e.surfaceTexture())
        surface = s
        player = when (engine) {
            "zebff" -> ZebFfPlayer(ctx, uri, s, e)
            else -> SystemPlayer(ctx, uri, s, e)
        }
        return e.id()
    }

    fun state() = player?.state() ?: mapOf("ready" to false, "error" to true)
    fun play() = player?.play()
    fun pause() = player?.pause()
    fun seek(ms: Long) = player?.seek(ms)
    fun speed(s: Float) = player?.speed(s)
    fun loudness(db: Float) = player?.loudness(db)
    fun volume(v: Float) = player?.volume(v)

    fun release() {
        try { player?.release() } catch (e: Throwable) {}
        player = null
        surface?.release(); surface = null
        entry?.release(); entry = null
    }
}

class SystemPlayer(ctx: Context, uri: String, surface: Surface, entry: TextureRegistry.SurfaceTextureEntry) : ZebNativePlayer {
    private val mp = MediaPlayer()
    private val loud = ZebLoudness()
    @Volatile private var ready = false
    @Volatile private var error = false

    init {
        try {
            mp.setDataSource(ctx, Uri.parse(uri))
            mp.setSurface(surface)
            mp.setOnVideoSizeChangedListener { _, w, h -> if (w > 0 && h > 0) entry.surfaceTexture().setDefaultBufferSize(w, h) }
            mp.setOnPreparedListener { ready = true; it.start() }
            mp.setOnErrorListener { _, _, _ -> error = true; true }
            mp.prepareAsync()
        } catch (e: Exception) { error = true }
    }

    override fun state(): Map<String, Any?> {
        val p = if (ready && !error) mp else null
        val h = p?.videoHeight ?: 0
        return mapOf(
            "ready" to ready, "error" to error, "playing" to (p?.isPlaying ?: false),
            "position" to (p?.currentPosition ?: 0), "duration" to (p?.duration ?: 0),
            "aspect" to if (p != null && h > 0) p.videoWidth.toDouble() / h else 16.0 / 9)
    }
    override fun play() { if (ready) mp.start() }
    override fun pause() { if (ready) mp.pause() }
    override fun seek(ms: Long) { if (ready) mp.seekTo(ms.toInt()) }
    override fun speed(s: Float) {
        if (Build.VERSION.SDK_INT < 23 || !ready) return
        try {
            val was = mp.isPlaying
            mp.playbackParams = mp.playbackParams.setSpeed(s)
            if (!was) mp.pause()
        } catch (e: Exception) {}
    }
    override fun loudness(db: Float) {
        try { loud.attach(mp.audioSessionId); loud.setGainDb(db) } catch (e: Throwable) {}
    }
    override fun volume(v: Float) { try { val x = v.coerceIn(0f, 1f); mp.setVolume(x, x) } catch (e: Throwable) {} }
    override fun release() {
        try { loud.release() } catch (e: Throwable) {}
        try { mp.release() } catch (e: Exception) {}
    }
}
