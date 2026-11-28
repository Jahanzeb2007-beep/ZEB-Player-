package com.zeb.player

import android.content.Context
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.log10
import kotlin.math.pow
import kotlin.math.tan
import kotlin.math.tanh

/** Applies a fixed gain (dB) to 16-bit PCM with a soft limiter so peaks never clip. */
@androidx.annotation.OptIn(markerClass = [UnstableApi::class])
class GainProcessor(gainDb: Double) : BaseAudioProcessor() {
    private val gain = 10.0.pow(gainDb / 20.0).toFloat()

    override fun onConfigure(f: AudioProcessor.AudioFormat): AudioProcessor.AudioFormat {
        if (f.encoding != C.ENCODING_PCM_16BIT) throw AudioProcessor.UnhandledAudioFormatException(f)
        return f
    }

    override fun queueInput(input: ByteBuffer) {
        val out = replaceOutputBuffer(input.remaining()).order(ByteOrder.nativeOrder())
        input.order(ByteOrder.nativeOrder())
        while (input.remaining() >= 2) {
            out.putShort(limit(input.short * gain).toInt().toShort())
        }
        out.flip()
    }

    private fun limit(x: Float): Float {
        val t = 29000f
        val a = abs(x)
        if (a <= t) return x
        val y = t + (32767f - t) * tanh((a - t) / (32767f - t))
        return if (x < 0) -y else y
    }
}

/**
 * Measures integrated loudness (ITU-R BS.1770 style: K-weighting, 400 ms blocks,
 * absolute and relative gating) of the clip range, so the exporter can add the
 * gain needed to land near -14 LUFS. Returns null when the audio cannot be decoded.
 */
object LoudnessMeter {
    private class Biquad(val b0: Double, val b1: Double, val b2: Double, val a1: Double, val a2: Double) {
        var z1 = 0.0
        var z2 = 0.0
        fun p(x: Double): Double {
            val y = b0 * x + z1
            z1 = b1 * x - a1 * y + z2
            z2 = b2 * x - a2 * y
            return y
        }
    }

    private fun kWeighting(fs: Double): List<Biquad> {
        val f0 = 1681.974450955533; val g = 3.999843853973347; val q = 0.7071752369554196
        var k = tan(PI * f0 / fs)
        val vh = 10.0.pow(g / 20.0)
        val vb = vh.pow(0.4996667741545416)
        var a0 = 1.0 + k / q + k * k
        val shelf = Biquad(
            (vh + vb * k / q + k * k) / a0, 2.0 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0,
            2.0 * (k * k - 1.0) / a0, (1.0 - k / q + k * k) / a0)
        val f1 = 38.13547087602444; val q1 = 0.5003270373238773
        k = tan(PI * f1 / fs)
        a0 = 1.0 + k / q1 + k * k
        val hp = Biquad(1.0, -2.0, 1.0, 2.0 * (k * k - 1.0) / a0, (1.0 - k / q1 + k * k) / a0)
        return listOf(shelf, hp)
    }

    fun measure(ctx: Context, uri: Uri, startMs: Long, endMs: Long): Double? = try {
        run(ctx, uri, startMs, endMs)
    } catch (e: Throwable) { null }

    private fun run(ctx: Context, uri: Uri, startMs: Long, endMs: Long): Double? {
        val ex = MediaExtractor()
        ex.setDataSource(ctx, uri, null)
        var track = -1
        for (i in 0 until ex.trackCount) {
            if (ex.getTrackFormat(i).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true) { track = i; break }
        }
        if (track < 0) { ex.release(); return null }
        ex.selectTrack(track)
        val fmt = ex.getTrackFormat(track)
        ex.seekTo(startMs * 1000, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
        val codec = MediaCodec.createDecoderByType(fmt.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(fmt, null, null, 0)
        codec.start()

        var sr = fmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var ch = fmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        var pcm16 = true
        var filters = List(ch) { kWeighting(sr.toDouble()) }
        var hop = sr / 10
        var acc = 0.0
        var frames = 0
        val hops = ArrayList<Double>()
        val info = MediaCodec.BufferInfo()
        val endUs = endMs * 1000
        var inDone = false
        var outDone = false
        val deadline = SystemClock.elapsedRealtime() + 60_000

        try {
            while (!outDone && SystemClock.elapsedRealtime() < deadline) {
                if (!inDone) {
                    val i = codec.dequeueInputBuffer(10_000)
                    if (i >= 0) {
                        val buf = codec.getInputBuffer(i)!!
                        val n = ex.readSampleData(buf, 0)
                        val t = ex.sampleTime
                        if (n < 0 || t > endUs) {
                            codec.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM); inDone = true
                        } else { codec.queueInputBuffer(i, 0, n, t, 0); ex.advance() }
                    }
                }
                val o = codec.dequeueOutputBuffer(info, 10_000)
                if (o >= 0) {
                    if (info.size > 0 && pcm16) {
                        val ob = codec.getOutputBuffer(o)!!
                        ob.order(ByteOrder.nativeOrder()); ob.position(info.offset); ob.limit(info.offset + info.size)
                        val sb = ob.asShortBuffer()
                        while (sb.remaining() >= ch) {
                            for (c in 0 until ch) {
                                var y = sb.get() / 32768.0
                                for (f in filters[c]) y = f.p(y)
                                acc += y * y
                            }
                            if (++frames >= hop) { hops.add(acc / frames); acc = 0.0; frames = 0 }
                        }
                    }
                    codec.releaseOutputBuffer(o, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) outDone = true
                } else if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val of = codec.outputFormat
                    sr = of.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    ch = of.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    pcm16 = !(Build.VERSION.SDK_INT >= 24 && of.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                        of.getInteger(MediaFormat.KEY_PCM_ENCODING) != android.media.AudioFormat.ENCODING_PCM_16BIT)
                    filters = List(ch) { kWeighting(sr.toDouble()) }
                    hop = sr / 10
                    acc = 0.0; frames = 0
                }
            }
        } finally {
            try { codec.stop() } catch (e: Throwable) {}
            codec.release(); ex.release()
        }
        if (!pcm16 || hops.size < 4) return null

        // 400 ms blocks, 75 % overlap (4 hops of 100 ms)
        val blocks = ArrayList<Double>()
        for (i in 0..hops.size - 4) blocks.add((hops[i] + hops[i + 1] + hops[i + 2] + hops[i + 3]) / 4.0)
        fun lufs(z: Double) = -0.691 + 10.0 * log10(z)
        val aboveAbs = blocks.filter { it > 0 && lufs(it) > -70.0 }
        if (aboveAbs.isEmpty()) return null
        val rel = lufs(aboveAbs.average()) - 10.0
        val gated = aboveAbs.filter { lufs(it) > rel }
        if (gated.isEmpty()) return null
        return lufs(gated.average())
    }
}
