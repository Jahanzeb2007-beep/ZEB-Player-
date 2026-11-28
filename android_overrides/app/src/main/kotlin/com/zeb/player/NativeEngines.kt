package com.zeb.player

import android.content.Context
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.system.Os
import android.system.OsConstants
import android.view.Surface
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.view.TextureRegistry
import java.lang.reflect.InvocationHandler
import java.lang.reflect.Proxy

interface ZebNativePlayer {
    fun state(): Map<String, Any?>
    fun play()
    fun pause()
    fun seek(ms: Long)
    fun speed(s: Float)
    fun release()
}

/**
 * Kotlin-side engines: Android MediaPlayer, IjkPlayer, Vitamio, ZEB's own Media3+FFmpeg
 * engine ("zebff", see ZebFfPlayer.kt). GStreamer is
 * reserved (see native/gstreamer/README.md) and reports "not available".
 * Ijk and Vitamio are reached by reflection, so the app compiles and runs even
 * when their libraries are not in the build; they simply report unavailable.
 */
class NativeEngines(private val ctx: Context, private val flutter: FlutterEngine) {
    private var player: ZebNativePlayer? = null
    private var entry: TextureRegistry.SurfaceTextureEntry? = null
    private var surface: Surface? = null

    private fun hasClass(n: String) = try { Class.forName(n, false, ctx.classLoader); true } catch (e: Throwable) { false }

    /** Prebuilt Ijk/Vitamio libraries are not 16 KB aligned, so skip them on 16 KB devices. */
    private fun pageSize4k() = try { Os.sysconf(OsConstants._SC_PAGESIZE) <= 4096L } catch (e: Throwable) { true }

    fun available(): List<String> {
        val l = mutableListOf("system")
        // Own Media3 + FFmpeg engine: only when its native library really loaded (16 KB aligned build).
        if (ZebFfPlayer.ffmpegLoaded()) l += "zebff"
        if (pageSize4k()) {
            if (hasClass(IJK)) l += "ijk"
            if (hasClass(VITAMIO)) l += "vitamio"
        }
        return l
    }

    fun create(engine: String, uri: String): Long {
        release()
        val e = flutter.renderer.createSurfaceTexture()
        entry = e
        val s = Surface(e.surfaceTexture())
        surface = s
        player = when (engine) {
            "ijk" -> ReflectivePlayer(ctx, IJK, false, uri, s, e)
            "vitamio" -> ReflectivePlayer(ctx, VITAMIO, true, uri, s, e)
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

    fun release() {
        try { player?.release() } catch (e: Throwable) {}
        player = null
        surface?.release(); surface = null
        entry?.release(); entry = null
    }

    companion object {
        const val IJK = "tv.danmaku.ijk.media.player.IjkMediaPlayer"
        const val VITAMIO = "io.vov.vitamio.MediaPlayer"
    }
}

class SystemPlayer(ctx: Context, uri: String, surface: Surface, entry: TextureRegistry.SurfaceTextureEntry) : ZebNativePlayer {
    private val mp = MediaPlayer()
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
    override fun release() { try { mp.release() } catch (e: Exception) {} }
}

/** Drives IjkPlayer or Vitamio through reflection (both expose a MediaPlayer-style API). */
class ReflectivePlayer(
    private val ctx: Context, className: String, vitamio: Boolean, uri: String,
    surface: Surface, entry: TextureRegistry.SurfaceTextureEntry,
) : ZebNativePlayer {
    private var mp: Any? = null
    @Volatile private var ready = false
    @Volatile private var error = false
    private var vw = 0
    private var vh = 0

    init {
        try {
            val cls = Class.forName(className)
            if (vitamio) {
                // Vitamio must unpack its decoder once before first use.
                try {
                    val v = Class.forName("io.vov.vitamio.Vitamio")
                    v.getMethod("initialize", Context::class.java).invoke(null, ctx)
                } catch (e: Throwable) {}
                mp = try { cls.getConstructor(Context::class.java).newInstance(ctx) } catch (e: NoSuchMethodException) { cls.getConstructor().newInstance() }
            } else {
                mp = cls.getConstructor().newInstance()
            }
            listener("setOnPreparedListener") { _, _ -> ready = true; call("start"); null }
            listener("setOnErrorListener") { _, _ -> error = true; true }
            listener("setOnVideoSizeChangedListener") { _, a ->
                val w = (a?.getOrNull(1) as? Number)?.toInt() ?: 0
                val h = (a?.getOrNull(2) as? Number)?.toInt() ?: 0
                if (w > 0 && h > 0) { vw = w; vh = h; entry.surfaceTexture().setDefaultBufferSize(w, h) }
                null
            }
            mp!!.javaClass.getMethod("setDataSource", Context::class.java, Uri::class.java).invoke(mp, ctx, Uri.parse(uri))
            call("setSurface", surface)
            call("prepareAsync")
        } catch (e: Throwable) { error = true }
    }

    private fun coerce(v: Any?, t: Class<*>): Any? = when {
        v is Number && (t == java.lang.Long.TYPE || t == java.lang.Long::class.java) -> v.toLong()
        v is Number && (t == Integer.TYPE || t == java.lang.Integer::class.java) -> v.toInt()
        v is Number && (t == java.lang.Float.TYPE || t == java.lang.Float::class.java) -> v.toFloat()
        else -> v
    }

    private fun call(name: String, vararg a: Any?): Any? {
        val o = mp ?: return null
        return try {
            val m = o.javaClass.methods.firstOrNull { it.name == name && it.parameterTypes.size == a.size } ?: return null
            val args = Array(a.size) { i -> coerce(a[i], m.parameterTypes[i]) }
            m.invoke(o, *args)
        } catch (e: Throwable) { null }
    }

    private fun listener(setter: String, handler: (String, Array<out Any?>?) -> Any?) {
        val o = mp ?: return
        val m = o.javaClass.methods.firstOrNull { it.name == setter && it.parameterTypes.size == 1 } ?: return
        val t = m.parameterTypes[0]
        val proxy = Proxy.newProxyInstance(t.classLoader, arrayOf(t), InvocationHandler { _, method, args ->
            when (method.name) {
                "hashCode" -> 0
                "equals" -> false
                "toString" -> "zeb-listener"
                else -> handler(method.name, args) ?: if (method.returnType == java.lang.Boolean.TYPE) true else null
            }
        })
        m.invoke(o, proxy)
    }

    private fun long(n: String) = (call(n) as? Number)?.toLong() ?: 0L

    override fun state(): Map<String, Any?> = mapOf(
        "ready" to ready, "error" to error,
        "playing" to (if (ready && !error) (call("isPlaying") as? Boolean ?: false) else false),
        "position" to (if (ready && !error) long("getCurrentPosition") else 0L),
        "duration" to (if (ready && !error) long("getDuration") else 0L),
        "aspect" to if (vh > 0) vw.toDouble() / vh else 16.0 / 9)

    override fun play() { if (ready) call("start") }
    override fun pause() { if (ready) call("pause") }
    override fun seek(ms: Long) { if (ready) call("seekTo", ms) }
    override fun speed(s: Float) { if (ready) { call("setSpeed", s); call("setPlaybackSpeed", s) } }
    override fun release() { call("release"); mp = null }
}
