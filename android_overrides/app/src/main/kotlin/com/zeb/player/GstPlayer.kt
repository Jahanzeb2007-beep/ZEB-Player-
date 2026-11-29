package com.zeb.player

import android.content.Context
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.view.Surface
import io.flutter.view.TextureRegistry
import java.io.File
import java.io.FileInputStream

/**
 * ZEB's GStreamer engine ("gstreamer").
 *
 * What it is for: GStreamer is a pipeline framework (playbin = demux -> decode -> convert ->
 * render) with a very wide set of sources. In ZEB Player it is the engine for
 *  - live and network streams (RTSP, RTP, UDP, SRT, RTMP, HLS, DASH, HTTP(S)),
 *  - odd files the other engines refuse (it has its own demuxers and the FFmpeg decoders),
 *  - a last independent fall-back, so one broken decoder library cannot end playback.
 * It works offline too: local files go through the same pipeline.
 *
 * It only appears in the engine list when the GStreamer module really is in this build and
 * its native libraries loaded ([present]); otherwise Auto never offers it.
 */
class GstPlayer(
    ctx: Context, uri: String, surface: Surface,
    private val entry: TextureRegistry.SurfaceTextureEntry,
) : ZebNativePlayer {
    private var handle = 0L
    private var pfd: ParcelFileDescriptor? = null
    @Volatile private var failed = false
    @Volatile private var aspect = 16.0 / 9

    init {
        try {
            if (!ZebGstNative.init(ctx)) throw IllegalStateException(ZebGstNative.why())
            val resolved = resolve(ctx, uri)
            handle = ZebGstNative.nativeCreate(resolved, surface, ZebGstNative.Listener { w, h ->
                if (w > 0 && h > 0) {
                    aspect = w.toDouble() / h
                    // The GL sink draws exactly into this size (see zebgst.c).
                    try { entry.surfaceTexture().setDefaultBufferSize(w, h) } catch (e: Throwable) {}
                }
            })
            if (handle == 0L) failed = true
        } catch (e: Throwable) {
            failed = true
        }
    }

    /** GStreamer reads URIs, not Android content:// handles: turn those into a file path. */
    private fun resolve(ctx: Context, uri: String): String {
        val u = Uri.parse(uri)
        return when (u.scheme?.lowercase()) {
            "content" -> {
                val p = ctx.contentResolver.openFileDescriptor(u, "r")
                    ?: throw IllegalStateException("cannot open $uri")
                pfd = p
                val proc = "/proc/self/fd/${p.fd}"
                // Re-opening through /proc gives GStreamer a normal seekable file.
                val reopen = try { FileInputStream(proc).use { true } } catch (e: Exception) { false }
                if (reopen) "file://$proc" else "fd://${p.fd}"
            }
            "file" -> Uri.fromFile(File(u.path ?: "")).toString()
            null, "" -> Uri.fromFile(File(uri)).toString()
            else -> uri                       // http(s), rtsp, rtmp, udp, srt ... as they are
        }
    }

    override fun state(): Map<String, Any?> {
        val h = handle
        val a = if (h != 0L && !failed) ZebGstNative.nativeState(h) else null
        if (a == null || a.size < 9) {
            return mapOf("ready" to false, "error" to true, "playing" to false,
                "position" to 0L, "duration" to 0L, "aspect" to aspect)
        }
        val err = failed || a[ZebGstNative.ERROR] != 0L
        return mapOf(
            "ready" to (a[ZebGstNative.READY] != 0L && !err),
            "error" to err,
            "playing" to (a[ZebGstNative.PLAYING] != 0L && !err),
            "position" to a[ZebGstNative.POSITION_MS].coerceAtLeast(0L),
            "duration" to a[ZebGstNative.DURATION_MS].coerceAtLeast(0L),
            "aspect" to aspect,
        )
    }

    override fun play() { val h = handle; if (h != 0L) ZebGstNative.nativePlay(h) }
    override fun pause() { val h = handle; if (h != 0L) ZebGstNative.nativePause(h) }
    override fun seek(ms: Long) { val h = handle; if (h != 0L) ZebGstNative.nativeSeek(h, ms) }
    override fun speed(s: Float) { val h = handle; if (h != 0L) ZebGstNative.nativeSetRate(h, s.toDouble()) }

    override fun release() {
        val h = handle
        handle = 0L
        if (h != 0L) try { ZebGstNative.nativeDestroy(h) } catch (e: Throwable) {}
        try { pfd?.close() } catch (e: Throwable) {}
        pfd = null
    }

    companion object {
        /** True when the GStreamer module is in this build and has not failed to load. */
        fun present(): Boolean = try { ZebGstNative.present() } catch (e: Throwable) { false }
    }
}
