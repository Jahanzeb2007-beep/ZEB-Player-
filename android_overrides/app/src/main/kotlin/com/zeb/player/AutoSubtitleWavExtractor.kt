package com.zeb.player

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.FileOutputStream
import java.io.IOException
import java.io.RandomAccessFile
import java.security.MessageDigest
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread
import kotlin.math.roundToInt

/**
 * Extracts the first audio track and writes mono 16 kHz PCM16 WAV.
 * Decoding and resampling are local; no network or FFmpeg process is used.
 */
class AutoSubtitleWavExtractor(
    private val context: Context,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "zeb/auto_subtitle")
    private val main = Handler(Looper.getMainLooper())
    // One flag per extractWav call, so a new call can never un-cancel an older one.
    @Volatile private var currentCancel: AtomicBoolean? = null
    @Volatile private var worker: Thread? = null

    init { channel.setMethodCallHandler(this) }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "extractWav" -> {
                val raw = call.argument<String>("uri")
                if (raw.isNullOrBlank()) {
                    result.error("invalid_uri", "Video URI is missing.", null)
                    return
                }
                // Live mode asks for one window; without these the whole track is read.
                val startUs = (call.argument<Number>("startMs")?.toLong() ?: 0L) * 1000L
                val maxBytes = (call.argument<Number>("durationMs")?.toLong() ?: 0L) * 32L
                stop()
                val cancelled = AtomicBoolean(false)
                currentCancel = cancelled
                val output = File(context.cacheDir, "zeb_asr_${System.currentTimeMillis()}.wav")
                worker = thread(name = "ZebSubtitleAudio", isDaemon = true) {
                    try {
                        extract(Uri.parse(raw), output, cancelled, startUs, maxBytes)
                        main.post {
                            if (cancelled.get()) { output.delete(); result.error("cancelled", "Subtitle generation cancelled.", null) }
                            else result.success(output.absolutePath)
                        }
                    } catch (t: Throwable) {
                        output.delete()
                        main.post {
                            if (cancelled.get()) result.error("cancelled", "Subtitle generation cancelled.", null)
                            else result.error("audio_extract_failed", t.message ?: "Could not decode audio.", null)
                        }
                    }
                }
            }
            "cancel" -> { stop(); result.success(true) }
            "installModels" -> {
                // The speech model lives INSIDE the app (assets/models). sherpa-onnx needs real files,
                // so they are copied once to private storage, in small pieces (never the whole 85 MB
                // in memory) and checked with SHA-256. No internet is used.
                val dirPath = call.argument<String>("dir")
                val files = call.argument<List<*>>("files")
                if (dirPath.isNullOrBlank() || files.isNullOrEmpty()) {
                    result.error("invalid_args", "Model folder is missing.", null)
                    return
                }
                thread(name = "ZebModelInstall", isDaemon = true) {
                    try {
                        installModels(File(dirPath), files)
                        main.post { result.success(true) }
                    } catch (e: ModelMissing) {
                        main.post { result.error("model_missing", e.message, null) }
                    } catch (t: Throwable) {
                        main.post { result.error("model_install_failed", t.message ?: "Could not copy the speech model.", null) }
                    }
                }
            }
            "capabilities" -> {
                // RAM and CPU facts let the speech engine pick a gentle mode on small phones.
                var totalMb = 0L
                var availMb = 0L
                var lowRam = false
                try {
                    val am = context.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
                    val mi = android.app.ActivityManager.MemoryInfo()
                    am.getMemoryInfo(mi)
                    totalMb = mi.totalMem / (1024L * 1024L)
                    availMb = mi.availMem / (1024L * 1024L)
                    lowRam = am.isLowRamDevice
                } catch (_: Throwable) {}
                result.success(mapOf<String, Any>(
                    "supported" to true,
                    "apiLevel" to Build.VERSION.SDK_INT,
                    "decoder" to "MediaCodec",
                    "extractor" to "MediaExtractor",
                    "output" to "mono_pcm16_16000hz",
                    "totalMemMb" to totalMb,
                    "availMemMb" to availMb,
                    "lowRam" to lowRam,
                    "abi" to (Build.SUPPORTED_ABIS.firstOrNull() ?: "unknown")
                ))
            }
            else -> result.notImplemented()
        }
    }

    private class ModelMissing(message: String) : Exception(message)

    private fun modelReady(target: File, marker: File, sha: String): Boolean = try {
        target.exists() && marker.exists() && marker.readText().trim() == "$sha:${target.length()}"
    } catch (_: Throwable) { false }

    private fun installModels(dir: File, files: List<*>) {
        if (!dir.exists() && !dir.mkdirs()) throw IOException("Cannot create the model folder.")
        // Half-finished copies or old downloads only waste space: remove them first.
        dir.listFiles()?.forEach { f ->
            val n = f.name
            if (n.endsWith(".part") || n.endsWith(".copy") || n.endsWith(".tmp")) f.delete()
        }
        val loader = io.flutter.FlutterInjector.instance().flutterLoader()
        for (item in files) {
            val m = item as? Map<*, *> ?: continue
            val name = m["name"] as? String ?: continue
            val sha = (m["sha256"] as? String ?: "").lowercase()
            val target = File(dir, name)
            val marker = File(dir, "$name.ok")
            if (modelReady(target, marker, sha)) continue

            val key = try { loader.getLookupKeyForAsset("assets/models/$name") }
                      catch (_: Throwable) { "flutter_assets/assets/models/$name" }
            val temp = File(dir, "$name.tmp")
            val md = MessageDigest.getInstance("SHA-256")
            var total = 0L
            try {
                context.assets.open(key).use { input ->
                    FileOutputStream(temp).use { out ->
                        val buf = ByteArray(256 * 1024)
                        while (true) {
                            val n = input.read(buf)
                            if (n < 0) break
                            out.write(buf, 0, n)
                            md.update(buf, 0, n)
                            total += n
                        }
                        out.flush()
                        try { out.fd.sync() } catch (_: Throwable) {}
                    }
                }
            } catch (e: FileNotFoundException) {
                temp.delete()
                throw ModelMissing("This build of ZEB Player does not contain the subtitle speech model ($name). Install the newest build from GitHub.")
            }
            val digest = md.digest().joinToString("") { "%02x".format(it) }
            if (digest != sha) {
                temp.delete()
                throw IOException("The speech model file $name inside the app is damaged. Please reinstall ZEB Player.")
            }
            marker.delete()
            target.delete()
            if (!temp.renameTo(target)) {
                temp.delete()
                throw IOException("Could not save the speech model. Free some phone storage and try again.")
            }
            marker.writeText("$sha:$total")
        }
    }

    private fun stop() {
        currentCancel?.set(true)
        try { worker?.interrupt() } catch (_: Throwable) {}
        worker = null
    }

    private fun extract(uri: Uri, target: File, cancelled: AtomicBoolean, startUs: Long, maxBytes: Long) {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        var wav: RandomAccessFile? = null
        try {
            extractor.setDataSource(context, uri, null)
            var audioTrack = -1
            var inputFormat: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                val mime = f.getString(MediaFormat.KEY_MIME) ?: continue
                if (mime.startsWith("audio/")) { audioTrack = i; inputFormat = f; break }
            }
            require(audioTrack >= 0 && inputFormat != null) { "No decodable audio track was found." }
            val mime = inputFormat!!.getString(MediaFormat.KEY_MIME)!!
            extractor.selectTrack(audioTrack)
            if (startUs > 0) extractor.seekTo(startUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            codec = MediaCodec.createDecoderByType(mime)
            codec!!.configure(inputFormat, null, null, 0)
            codec!!.start()

            wav = RandomAccessFile(target, "rw")
            writeWavHeader(wav!!, 0)
            val info = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false
            var sourceRate = inputFormat!!.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = inputFormat!!.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            var pcmEncoding = AudioFormat.ENCODING_PCM_16BIT
            val resampler = MonoResampler()
            var written = 0L

            while (!outputDone && !cancelled.get() && !Thread.currentThread().isInterrupted) {
                if (!inputDone) {
                    val inIndex = codec!!.dequeueInputBuffer(10_000)
                    if (inIndex >= 0) {
                        val buffer = codec!!.getInputBuffer(inIndex) ?: error("Audio decoder input buffer unavailable")
                        val size = extractor.readSampleData(buffer, 0)
                        val pts = extractor.sampleTime
                        if (size < 0) {
                            codec!!.queueInputBuffer(inIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            codec!!.queueInputBuffer(inIndex, 0, size, pts, 0)
                            extractor.advance()
                        }
                    }
                }
                val outIndex = codec!!.dequeueOutputBuffer(info, 10_000)
                when {
                    outIndex >= 0 -> {
                        if (info.size > 0 && info.presentationTimeUs >= startUs) {
                            val out = codec!!.getOutputBuffer(outIndex) ?: error("Audio decoder output buffer unavailable")
                            out.position(info.offset)
                            out.limit(info.offset + info.size)
                            val format = codec!!.outputFormat
                            if (format.containsKey(MediaFormat.KEY_SAMPLE_RATE)) sourceRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                            if (format.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                            if (Build.VERSION.SDK_INT >= 24 && format.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                                pcmEncoding = format.getInteger(MediaFormat.KEY_PCM_ENCODING)
                            }
                            val bytes = ByteArray(info.size)
                            out.get(bytes)
                            val mono = decodeMono(bytes, channels.coerceAtLeast(1), pcmEncoding)
                            val resampled = resampler.process(mono, sourceRate.coerceAtLeast(8000))
                            if (resampled.isNotEmpty()) {
                                val pcm = ByteArray(resampled.size * 2)
                                for (i in resampled.indices) {
                                    val v = (resampled[i].coerceIn(-1f, 1f) * 32767f).roundToInt()
                                    pcm[i * 2] = (v and 0xff).toByte()
                                    pcm[i * 2 + 1] = ((v shr 8) and 0xff).toByte()
                                }
                                val count = if (maxBytes > 0) minOf(pcm.size.toLong(), maxBytes - written).toInt() else pcm.size
                                wav!!.write(pcm, 0, count)
                                written += count
                                if (maxBytes > 0 && written >= maxBytes) outputDone = true
                            }
                        }
                        if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) outputDone = true
                        codec!!.releaseOutputBuffer(outIndex, false)
                    }
                    outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val f = codec!!.outputFormat
                        if (f.containsKey(MediaFormat.KEY_SAMPLE_RATE)) sourceRate = f.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        if (f.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) channels = f.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        if (Build.VERSION.SDK_INT >= 24 && f.containsKey(MediaFormat.KEY_PCM_ENCODING)) pcmEncoding = f.getInteger(MediaFormat.KEY_PCM_ENCODING)
                    }
                }
            }
            if (cancelled.get()) throw InterruptedException("Subtitle generation cancelled")
            require(written > 44 || maxBytes > 0) { "The selected audio track contained no usable audio." }
            writeWavHeader(wav!!, written)
            wav!!.fd.sync()
        } finally {
            try { codec?.stop() } catch (_: Throwable) {}
            try { codec?.release() } catch (_: Throwable) {}
            try { extractor.release() } catch (_: Throwable) {}
            try { wav?.close() } catch (_: Throwable) {}
        }
    }

    private fun decodeMono(bytes: ByteArray, channels: Int, encoding: Int): FloatArray {
        val bytesPerSample = if (encoding == AudioFormat.ENCODING_PCM_FLOAT) 4 else 2
        val frames = bytes.size / (bytesPerSample * channels)
        val out = FloatArray(frames)
        var p = 0
        for (i in 0 until frames) {
            var sum = 0.0
            for (c in 0 until channels) {
                val sample = if (encoding == AudioFormat.ENCODING_PCM_FLOAT) {
                    val bits = (bytes[p].toInt() and 255) or ((bytes[p + 1].toInt() and 255) shl 8) or
                        ((bytes[p + 2].toInt() and 255) shl 16) or (bytes[p + 3].toInt() shl 24)
                    java.lang.Float.intBitsToFloat(bits).toDouble()
                } else {
                    val v = ((bytes[p].toInt() and 255) or (bytes[p + 1].toInt() shl 8)).toShort()
                    v / 32768.0
                }
                // 5.1 / surround films: the voices are in the centre channel (order L, R, C, ...).
                // A plain average of all channels buries them under bass and effects.
                val weight = if (channels >= 3) {
                    when (c) { 0, 1 -> 0.3; 2 -> 0.6; else -> 0.0 }
                } else {
                    1.0 / channels
                }
                sum += sample * weight
                p += bytesPerSample
            }
            out[i] = sum.toFloat().coerceIn(-1f, 1f)
        }
        return out
    }

    private fun writeWavHeader(file: RandomAccessFile, dataBytes: Long) {
        file.seek(0)
        file.writeBytes("RIFF")
        writeLe32(file, (36L + dataBytes).coerceAtMost(0xffffffffL))
        file.writeBytes("WAVEfmt ")
        writeLe32(file, 16)
        writeLe16(file, 1)
        writeLe16(file, 1)
        writeLe32(file, 16000)
        writeLe32(file, 32000)
        writeLe16(file, 2)
        writeLe16(file, 16)
        file.writeBytes("data")
        writeLe32(file, dataBytes.coerceAtMost(0xffffffffL))
        file.seek(44L + dataBytes)
    }
    private fun writeLe16(f: RandomAccessFile, n: Int) { f.write(n and 255); f.write((n shr 8) and 255) }
    private fun writeLe32(f: RandomAccessFile, n: Long) {
        f.write((n and 255).toInt()); f.write(((n shr 8) and 255).toInt())
        f.write(((n shr 16) and 255).toInt()); f.write(((n shr 24) and 255).toInt())
    }

    fun release() { stop(); channel.setMethodCallHandler(null) }

    private class MonoResampler {
        private var previous: Float? = null
        private var sourceIndex = 0L
        private var nextOutput = 0.0
        fun process(input: FloatArray, rate: Int): FloatArray {
            val step = rate.toDouble() / 16000.0
            var out = FloatArray((input.size * 16000L / rate + 2).toInt().coerceAtLeast(16))
            var n = 0
            fun put(v: Float) {
                if (n == out.size) out = out.copyOf(out.size * 2)
                out[n++] = v
            }
            for (sample in input) {
                val prev = previous
                if (prev == null) {
                    put(sample)
                    nextOutput = step
                } else {
                    while (nextOutput <= sourceIndex.toDouble()) {
                        val leftIndex = sourceIndex - 1
                        if (nextOutput >= leftIndex.toDouble()) {
                            val fraction = (nextOutput - leftIndex).coerceIn(0.0, 1.0)
                            put((prev + (sample - prev) * fraction.toFloat()).coerceIn(-1f, 1f))
                        }
                        nextOutput += step
                    }
                }
                previous = sample
                sourceIndex++
            }
            return out.copyOf(n)
        }
    }
}
