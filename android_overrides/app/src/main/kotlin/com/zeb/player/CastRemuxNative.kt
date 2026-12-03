package com.zeb.player

import android.app.Activity
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.max

class CastRemuxNative(
    private val act: Activity,
    engine: FlutterEngine
) {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor: ExecutorService = Executors.newCachedThreadPool()
    private val jobs = ConcurrentHashMap<String, Job>()

    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    private val methodChannel: MethodChannel
    private val eventChannel: EventChannel

    private class Job {
        val cancelled = AtomicBoolean(false)
        val finished = AtomicBoolean(false)

        @Volatile
        var lastProgress = 0.0
    }

    private inner class ProgressTracker(
        private val jobId: String,
        private val job: Job,
        private val totalDurationUs: Long,
        private val totalBytes: Long
    ) {
        private var lastReported = 0.0
        private var lastReportedTime = 0L
        private var bytesProcessed = 0L
        private var base = 0.0
        private var span = 1.0

        /** A job with two passes (audio, then video) shows one bar: each pass gets its own slice. */
        fun startPhase(base: Double, span: Double) {
            this.base = base
            this.span = span
            bytesProcessed = 0L
        }

        fun update(
            timestampUs: Long = 0L,
            bytes: Long = 0L,
            force: Boolean = false
        ) {
            bytesProcessed += max(0L, bytes)

            val raw = if (totalDurationUs > 0L) {
                (timestampUs.toDouble() / totalDurationUs.toDouble())
                    .coerceIn(0.0, 1.0)
            } else if (totalBytes > 0L) {
                (bytesProcessed.toDouble() / totalBytes.toDouble())
                    .coerceIn(0.0, 1.0)
            } else {
                0.0
            }

            // Never goes backwards, never reaches 1.0 until the job really ends.
            val progress = max(job.lastProgress, (base + raw * span).coerceIn(0.0, 0.99))

            val now = System.currentTimeMillis()

            if (
                force ||
                progress - lastReported >= 0.02 ||
                now - lastReportedTime >= 500L
            ) {
                lastReported = progress
                lastReportedTime = now
                job.lastProgress = progress
                postProgress(jobId, progress)
            }
        }
    }

    init {
        methodChannel = MethodChannel(
            engine.dartExecutor.binaryMessenger,
            "zeb/cast_remux"
        )

        eventChannel = EventChannel(
            engine.dartExecutor.binaryMessenger,
            "zeb/cast_remux/events"
        )

        eventChannel.setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(
                    arguments: Any?,
                    events: EventChannel.EventSink?
                ) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            }
        )

        methodChannel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "remux", "audioToAac" -> {
                        val args = call.arguments as? Map<*, *>
                        val src = args?.get("src") as? String
                        val dst = args?.get("dst") as? String

                        if (src.isNullOrBlank() || dst.isNullOrBlank()) {
                            result.success(failure("missing src or dst"))
                        } else {
                            startJob(
                                src,
                                dst,
                                call.method == "audioToAac",
                                result
                            )
                        }
                    }

                    "cancel" -> {
                        val args = call.arguments as? Map<*, *>
                        val jobId = args?.get("jobId") as? String

                        if (jobId.isNullOrBlank()) {
                            result.success(failure("missing jobId"))
                        } else {
                            val job = jobs[jobId]
                            if (job != null) {
                                job.cancelled.set(true)
                            }

                            result.success(
                                if (job == null) {
                                    failure("job not found")
                                } else {
                                    mapOf(
                                        "ok" to true,
                                        "cancelled" to true
                                    )
                                }
                            )
                        }
                    }

                    else -> result.success(failure("unknown method"))
                }
            } catch (t: Throwable) {
                result.success(failure(messageOf(t)))
            }
        }
    }

    private fun startJob(
        src: String,
        dst: String,
        convertAudio: Boolean,
        result: MethodChannel.Result
    ) {
        val jobId = UUID.randomUUID().toString()
        val job = Job()
        jobs[jobId] = job

        postProgress(jobId, 0.0)

        try {
            executor.execute {
                var tempFile: File? = null

                try {
                    checkCancelled(job)

                    val destination = File(dst)
                    if (!destination.isAbsolute) {
                        throw IllegalArgumentException(
                            "destination must be an absolute path"
                        )
                    }

                    val parent = destination.parentFile
                        ?: throw IllegalArgumentException(
                            "invalid destination path"
                        )

                    if (!parent.exists() && !parent.mkdirs()) {
                        throw IllegalStateException(
                            "cannot create destination folder"
                        )
                    }

                    if (!parent.isDirectory) {
                        throw IllegalStateException(
                            "destination parent is not a folder"
                        )
                    }

                    tempFile = File(
                        parent,
                        destination.name + "." + jobId + ".tmp"
                    )

                    if (tempFile.exists() && !tempFile.delete()) {
                        throw IllegalStateException(
                            "cannot prepare temporary file"
                        )
                    }

                    if (convertAudio) {
                        performAudioToAac(
                            src,
                            tempFile.absolutePath,
                            jobId,
                            job
                        )
                    } else {
                        performRemux(
                            src,
                            tempFile.absolutePath,
                            jobId,
                            job
                        )
                    }

                    checkCancelled(job)

                    if (!tempFile.exists() || tempFile.length() <= 0L) {
                        throw IllegalStateException("output file is empty")
                    }

                    if (destination.exists() && !destination.delete()) {
                        throw IllegalStateException(
                            "cannot replace destination file"
                        )
                    }

                    if (!tempFile.renameTo(destination)) {
                        throw IllegalStateException(
                            "cannot finalize output file"
                        )
                    }

                    job.finished.set(true)
                    job.lastProgress = 1.0
                    postProgress(jobId, 1.0)

                    deliverResult(
                        result,
                        mapOf("ok" to true, "path" to dst)
                    )
                } catch (t: Throwable) {
                    try {
                        tempFile?.delete()
                    } catch (_: Throwable) {
                    }

                    deliverResult(
                        result,
                        failure(
                            if (job.cancelled.get()) {
                                "cancelled"
                            } else {
                                messageOf(t)
                            }
                        )
                    )
                } finally {
                    job.finished.set(true)
                    jobs.remove(jobId)
                }
            }
        } catch (t: Throwable) {
            jobs.remove(jobId)
            deliverResult(result, failure(messageOf(t)))
        }
    }

    private fun deliverResult(
        result: MethodChannel.Result,
        value: Map<String, Any>
    ) {
        mainHandler.post {
            try {
                result.success(value)
            } catch (_: Throwable) {
            }
        }
    }

    private fun postProgress(jobId: String, progress: Double) {
        val value = progress.coerceIn(0.0, 1.0)
        mainHandler.post {
            try {
                eventSink?.success(
                    mapOf(
                        "jobId" to jobId,
                        "progress" to value
                    )
                )
            } catch (_: Throwable) {
            }
        }
    }

    private fun failure(message: String): Map<String, Any> {
        return mapOf("ok" to false, "error" to message)
    }

    private fun messageOf(t: Throwable): String {
        return t.message?.trim()?.takeIf { it.isNotEmpty() }
            ?: "media processing failed"
    }

    private fun checkCancelled(job: Job) {
        if (job.cancelled.get() || Thread.currentThread().isInterrupted) {
            throw InterruptedException("cancelled")
        }
    }

    private fun createExtractor(src: String): MediaExtractor {
        val extractor = MediaExtractor()

        try {
            if (src.startsWith("content://", ignoreCase = true)) {
                extractor.setDataSource(
                    act.applicationContext,
                    Uri.parse(src),
                    null
                )
            } else {
                val file = File(src)
                if (!file.exists()) {
                    throw IllegalArgumentException(
                        "source file does not exist"
                    )
                }
                if (!file.isFile || !file.canRead()) {
                    throw IllegalArgumentException(
                        "source file cannot be read"
                    )
                }
                extractor.setDataSource(file.absolutePath)
            }

            return extractor
        } catch (t: Throwable) {
            try {
                extractor.release()
            } catch (_: Throwable) {
            }
            throw t
        }
    }

    private fun sourceSize(src: String): Long {
        return try {
            if (src.startsWith("content://", ignoreCase = true)) {
                act.contentResolver
                    .openAssetFileDescriptor(Uri.parse(src), "r")
                    ?.use { it.length }
                    ?.takeIf { it > 0L } ?: 0L
            } else {
                File(src).length()
            }
        } catch (_: Throwable) {
            0L
        }
    }

    private fun formatDuration(format: MediaFormat): Long {
        return try {
            if (format.containsKey(MediaFormat.KEY_DURATION)) {
                format.getLong(MediaFormat.KEY_DURATION)
            } else {
                0L
            }
        } catch (_: Throwable) {
            0L
        }
    }

    private fun trackDuration(extractor: MediaExtractor): Long {
        var duration = 0L
        for (i in 0 until extractor.trackCount) {
            try {
                duration = max(
                    duration,
                    formatDuration(extractor.getTrackFormat(i))
                )
            } catch (_: Throwable) {
            }
        }
        return duration
    }

    private fun findTracks(
        extractor: MediaExtractor
    ): Pair<Int, List<Int>> {
        var videoTrack = -1
        val audioTracks = ArrayList<Int>()

        for (i in 0 until extractor.trackCount) {
            val mime = extractor.getTrackFormat(i)
                .getString(MediaFormat.KEY_MIME) ?: continue

            when {
                mime.startsWith("video/") && videoTrack == -1 ->
                    videoTrack = i
                mime.startsWith("audio/") ->
                    audioTracks.add(i)
            }
        }

        return Pair(videoTrack, audioTracks)
    }

    private fun validateVideoMime(mime: String) {
        val supported = when (mime.lowercase()) {
            "video/avc" -> true
            "video/hevc" -> Build.VERSION.SDK_INT >= 24
            else -> false
        }

        if (!supported) {
            throw IllegalArgumentException(
                "video codec $mime not supported in MP4"
            )
        }
    }

    private fun validateAudioMime(mime: String) {
        val supported = when (mime.lowercase()) {
            "audio/mp4a-latm",
            "audio/mpeg",
            "audio/3gpp",
            "audio/amr-wb" -> true
            else -> false
        }

        if (!supported) {
            throw IllegalArgumentException(
                "audio codec $mime not supported in MP4, use audioToAac"
            )
        }
    }

    private fun initialBufferSize(format: MediaFormat): Int {
        val requested = try {
            if (format.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
                format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE)
            } else {
                2 * 1024 * 1024
            }
        } catch (_: Throwable) {
            2 * 1024 * 1024
        }

        return max(2 * 1024 * 1024, requested)
    }

    private fun growBuffer(
        current: ByteBuffer,
        required: Int
    ): ByteBuffer {
        if (required <= current.capacity()) return current

        var capacity = current.capacity()
        while (capacity < required) {
            if (capacity > Int.MAX_VALUE / 2) {
                capacity = required
                break
            }
            capacity *= 2
        }

        return ByteBuffer.allocateDirect(capacity)
            .order(ByteOrder.nativeOrder())
    }

    private fun performRemux(
        src: String,
        dst: String,
        jobId: String,
        job: Job
    ) {
        var extractor: MediaExtractor? = null
        var muxer: MediaMuxer? = null
        var muxerStarted = false

        try {
            checkCancelled(job)
            extractor = createExtractor(src)

            if (extractor.trackCount <= 0) {
                throw IllegalArgumentException(
                    "source contains no media tracks"
                )
            }

            val (videoTrack, audioTracks) = findTracks(extractor)

            if (videoTrack == -1 && audioTracks.isEmpty()) {
                throw IllegalArgumentException(
                    "source contains no supported audio or video tracks"
                )
            }

            if (videoTrack >= 0) {
                val mime = extractor.getTrackFormat(videoTrack)
                    .getString(MediaFormat.KEY_MIME) ?: "unknown"
                validateVideoMime(mime)
            }

            for (track in audioTracks) {
                val mime = extractor.getTrackFormat(track)
                    .getString(MediaFormat.KEY_MIME) ?: "unknown"
                validateAudioMime(mime)
            }

            val tracker = ProgressTracker(
                jobId,
                job,
                trackDuration(extractor),
                sourceSize(src)
            )

            muxer = MediaMuxer(
                dst,
                MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4
            )

            val trackMap = HashMap<Int, Int>()

            if (videoTrack >= 0) {
                val format = extractor.getTrackFormat(videoTrack)
                if (format.containsKey(MediaFormat.KEY_ROTATION)) {
                    muxer.setOrientationHint(
                        format.getInteger(MediaFormat.KEY_ROTATION)
                    )
                }
                trackMap[videoTrack] = muxer.addTrack(format)
            }

            for (track in audioTracks) {
                trackMap[track] = muxer.addTrack(
                    extractor.getTrackFormat(track)
                )
            }

            muxer.start()
            muxerStarted = true

            for (track in trackMap.keys) {
                extractor.selectTrack(track)
            }

            var buffer = ByteBuffer.allocateDirect(
                initialBufferSize(
                    extractor.getTrackFormat(trackMap.keys.first())
                )
            ).order(ByteOrder.nativeOrder())

            val info = MediaCodec.BufferInfo()

            while (true) {
                checkCancelled(job)

                val sampleTrack = extractor.sampleTrackIndex
                if (sampleTrack < 0) break

                val outputTrack = trackMap[sampleTrack]
                if (outputTrack == null) {
                    extractor.advance()
                    continue
                }

                buffer.clear()
                var sampleSize = extractor.readSampleData(buffer, 0)
                if (sampleSize < 0) break

                if (sampleSize > buffer.capacity()) {
                    buffer = growBuffer(buffer, sampleSize)
                    buffer.clear()
                    sampleSize = extractor.readSampleData(buffer, 0)
                    if (sampleSize < 0) break
                }

                info.offset = 0
                info.size = sampleSize
                info.presentationTimeUs =
                    extractor.sampleTime.coerceAtLeast(0L)
                info.flags = extractor.sampleFlags

                buffer.position(0)
                buffer.limit(sampleSize)

                muxer.writeSampleData(outputTrack, buffer, info)
                tracker.update(info.presentationTimeUs, sampleSize.toLong())
                extractor.advance()
            }

            checkCancelled(job)
            tracker.update(trackDuration(extractor), force = true)
        } finally {
            if (muxerStarted) {
                try {
                    muxer?.stop()
                } catch (_: Throwable) {
                }
            }
            try {
                muxer?.release()
            } catch (_: Throwable) {
            }
            try {
                extractor?.release()
            } catch (_: Throwable) {
            }
        }
    }

    private fun performAudioToAac(
        src: String,
        dst: String,
        jobId: String,
        job: Job
    ) {
        var audioExtractor: MediaExtractor? = null
        var videoExtractor: MediaExtractor? = null
        var decoder: MediaCodec? = null
        var encoder: MediaCodec? = null
        var muxer: MediaMuxer? = null
        var muxerStarted = false

        try {
            checkCancelled(job)
            audioExtractor = createExtractor(src)

            if (audioExtractor.trackCount <= 0) {
                throw IllegalArgumentException(
                    "source contains no media tracks"
                )
            }

            val (videoTrack, audioTracks) = findTracks(audioExtractor)
            if (audioTracks.isEmpty()) {
                throw IllegalArgumentException("source contains no audio track")
            }

            val audioTrack = audioTracks.first()
            val audioFormat = audioExtractor.getTrackFormat(audioTrack)
            val audioMime = audioFormat.getString(MediaFormat.KEY_MIME)
                ?: throw IllegalArgumentException("unknown audio codec")

            val sourceRate = try {
                audioFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            } catch (_: Throwable) {
                48000
            }.coerceIn(8000, 192000)

            val sourceChannels = try {
                audioFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            } catch (_: Throwable) {
                2
            }.coerceIn(1, 32)

            if (sourceRate > 96000) {
                throw IllegalArgumentException(
                    "audio sample rate $sourceRate Hz is not supported by the AAC encoder"
                )
            }

            val duration = trackDuration(audioExtractor)
            val tracker = ProgressTracker(
                jobId,
                job,
                duration,
                sourceSize(src)
            )
            if (videoTrack >= 0) tracker.startPhase(0.0, 0.5)

            var videoOutputTrack = -1
            if (videoTrack >= 0) {
                val videoFormat = audioExtractor.getTrackFormat(videoTrack)
                val videoMime = videoFormat.getString(MediaFormat.KEY_MIME)
                    ?: "unknown"
                validateVideoMime(videoMime)

                videoExtractor = createExtractor(src)
                videoExtractor.selectTrack(videoTrack)

                muxer = MediaMuxer(
                    dst,
                    MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4
                )

                if (videoFormat.containsKey(MediaFormat.KEY_ROTATION)) {
                    muxer.setOrientationHint(
                        videoFormat.getInteger(MediaFormat.KEY_ROTATION)
                    )
                }

                videoOutputTrack = muxer.addTrack(videoFormat)
            } else {
                muxer = MediaMuxer(
                    dst,
                    MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4
                )
            }

            audioExtractor.selectTrack(audioTrack)

            try {
                decoder = MediaCodec.createDecoderByType(audioMime)
            } catch (t: Throwable) {
                throw IllegalArgumentException(
                    "no decoder available for audio codec $audioMime",
                    t
                )
            }

            val decoderInstance = decoder
                ?: throw IllegalStateException("audio decoder unavailable")

            decoderInstance.configure(audioFormat, null, null, 0)
            decoderInstance.start()

            val encoderFormat = MediaFormat.createAudioFormat(
                "audio/mp4a-latm",
                sourceRate,
                2
            ).apply {
                setInteger(MediaFormat.KEY_AAC_PROFILE, 2)
                setInteger(MediaFormat.KEY_BIT_RATE, 128000)
                setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 262144)
            }

            encoder = MediaCodec.createEncoderByType("audio/mp4a-latm")
            val encoderInstance = encoder
                ?: throw IllegalStateException("AAC encoder unavailable")

            encoderInstance.configure(
                encoderFormat,
                null,
                null,
                MediaCodec.CONFIGURE_FLAG_ENCODE
            )
            encoderInstance.start()

            val decoderInfo = MediaCodec.BufferInfo()
            val encoderInfo = MediaCodec.BufferInfo()

            var decoderInputEnded = false
            var decoderOutputEnded = false
            var encoderInputEnded = false
            var encoderOutputEnded = false
            var audioOutputTrack = -1

            var outputChannels = sourceChannels
            var pcmEncoding = AudioFormat.ENCODING_PCM_16BIT

            fun startMuxerIfReady() {
                if (!muxerStarted && audioOutputTrack >= 0) {
                    muxer!!.start()
                    muxerStarted = true
                }
            }

            fun drainEncoder() {
                var attempts = 0
                while (attempts < 100) {
                    checkCancelled(job)
                    val outputIndex = encoderInstance.dequeueOutputBuffer(
                        encoderInfo,
                        10000L
                    )

                    when {
                        outputIndex == MediaCodec.INFO_TRY_AGAIN_LATER -> return

                        outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                            if (audioOutputTrack >= 0) {
                                throw IllegalStateException(
                                    "AAC encoder changed output format unexpectedly"
                                )
                            }
                            audioOutputTrack = muxer!!.addTrack(
                                encoderInstance.outputFormat
                            )
                            startMuxerIfReady()
                        }

                        outputIndex >= 0 -> {
                            val outputBuffer =
                                encoderInstance.getOutputBuffer(outputIndex)

                            if (
                                encoderInfo.flags and
                                MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                            ) {
                                encoderInfo.size = 0
                            }

                            if (encoderInfo.size > 0 && outputBuffer != null) {
                                if (!muxerStarted) {
                                    throw IllegalStateException(
                                        "AAC output format unavailable"
                                    )
                                }

                                outputBuffer.position(encoderInfo.offset)
                                outputBuffer.limit(
                                    encoderInfo.offset + encoderInfo.size
                                )
                                muxer!!.writeSampleData(
                                    audioOutputTrack,
                                    outputBuffer,
                                    encoderInfo
                                )
                                tracker.update(
                                    encoderInfo.presentationTimeUs,
                                    encoderInfo.size.toLong()
                                )
                            }

                            val eos =
                                encoderInfo.flags and
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0

                            encoderInstance.releaseOutputBuffer(outputIndex, false)

                            if (eos) {
                                encoderOutputEnded = true
                                return
                            }
                        }
                    }
                    attempts++
                }
            }

            fun queueEncoderPcm(
                pcm: ByteBuffer,
                presentationTimeUs: Long
            ) {
                var pts = presentationTimeUs
                while (pcm.hasRemaining()) {
                    checkCancelled(job)
                    val inputIndex =
                        encoderInstance.dequeueInputBuffer(10000L)

                    if (inputIndex < 0) {
                        drainEncoder()
                        continue
                    }

                    val inputBuffer =
                        encoderInstance.getInputBuffer(inputIndex)
                            ?: throw IllegalStateException(
                                "AAC encoder input buffer unavailable"
                            )

                    // Whole stereo frames only (4 bytes each); a large decoded block is sent in pieces.
                    val room = inputBuffer.capacity() - (inputBuffer.capacity() % 4)
                    if (room <= 0) {
                        throw IllegalStateException(
                            "AAC encoder input buffer too small"
                        )
                    }

                    val n = minOf(pcm.remaining(), room)
                    val oldLimit = pcm.limit()
                    pcm.limit(pcm.position() + n)
                    inputBuffer.clear()
                    inputBuffer.put(pcm)
                    pcm.limit(oldLimit)

                    encoderInstance.queueInputBuffer(
                        inputIndex,
                        0,
                        n,
                        pts.coerceAtLeast(0L),
                        0
                    )
                    pts += (n / 4).toLong() * 1_000_000L / sourceRate
                }
            }

            fun decodePcm(
                buffer: ByteBuffer,
                info: MediaCodec.BufferInfo
            ) {
                if (info.size <= 0) return

                val sampleBytes = when (pcmEncoding) {
                    AudioFormat.ENCODING_PCM_8BIT -> 1
                    AudioFormat.ENCODING_PCM_FLOAT -> 4
                    AudioFormat.ENCODING_PCM_24BIT_PACKED -> 3
                    AudioFormat.ENCODING_PCM_32BIT -> 4
                    else -> 2
                }

                val channels = max(1, outputChannels)
                val frameBytes = sampleBytes * channels
                val usableBytes = info.size - (info.size % frameBytes)
                if (usableBytes <= 0) return

                buffer.position(info.offset)
                buffer.limit(info.offset + usableBytes)

                val pcm = ByteArray(usableBytes)
                buffer.get(pcm)

                val sampleCount = usableBytes / sampleBytes
                val frames = sampleCount / channels
                if (frames <= 0) return

                val samples = FloatArray(sampleCount)
                val inputView = ByteBuffer.wrap(pcm)
                    .order(ByteOrder.nativeOrder())

                for (i in 0 until sampleCount) {
                    samples[i] = when (pcmEncoding) {
                        AudioFormat.ENCODING_PCM_8BIT ->
                            ((inputView.get().toInt() and 0xff) - 128) / 128.0f

                        AudioFormat.ENCODING_PCM_FLOAT ->
                            inputView.float.coerceIn(-1.0f, 1.0f)

                        AudioFormat.ENCODING_PCM_24BIT_PACKED -> {
                            val b0 = inputView.get().toInt() and 0xff
                            val b1 = inputView.get().toInt() and 0xff
                            val b2 = inputView.get().toInt()
                            val value = b0 or (b1 shl 8) or (b2 shl 16)
                            val signed = if (value and 0x800000 != 0) {
                                value or -0x1000000
                            } else {
                                value
                            }
                            signed / 8388608.0f
                        }

                        AudioFormat.ENCODING_PCM_32BIT ->
                            inputView.int / 2147483648.0f

                        else -> inputView.short / 32768.0f
                    }
                }

                val output = ByteBuffer.allocate(frames * 4)
                    .order(ByteOrder.nativeOrder())

                for (frame in 0 until frames) {
                    val base = frame * channels
                    var leftSum = 0.0f
                    var rightSum = 0.0f
                    var leftCount = 0
                    var rightCount = 0

                    if (channels == 1) {
                        leftSum = samples[base]
                        rightSum = samples[base]
                        leftCount = 1
                        rightCount = 1
                    } else {
                        for (channel in 0 until channels) {
                            val sample = samples[base + channel]
                            if (channel % 2 == 0) {
                                leftSum += sample
                                leftCount++
                            } else {
                                rightSum += sample
                                rightCount++
                            }
                        }
                    }

                    val left = (leftSum / max(1, leftCount))
                        .coerceIn(-1.0f, 1.0f)
                    val right = (rightSum / max(1, rightCount))
                        .coerceIn(-1.0f, 1.0f)

                    output.putShort((left * 32767.0f).toInt().coerceIn(
                        -32768,
                        32767
                    ).toShort())

                    output.putShort((right * 32767.0f).toInt().coerceIn(
                        -32768,
                        32767
                    ).toShort())
                }

                output.flip()
                queueEncoderPcm(output, info.presentationTimeUs)
            }

            while (!decoderOutputEnded) {
                checkCancelled(job)

                if (!decoderInputEnded) {
                    val inputIndex =
                        decoderInstance.dequeueInputBuffer(10000L)

                    if (inputIndex >= 0) {
                        val inputBuffer =
                            decoderInstance.getInputBuffer(inputIndex)
                                ?: throw IllegalStateException(
                                    "audio decoder input buffer unavailable"
                                )

                        inputBuffer.clear()
                        val sampleSize =
                            audioExtractor.readSampleData(inputBuffer, 0)

                        if (sampleSize < 0) {
                            decoderInstance.queueInputBuffer(
                                inputIndex,
                                0,
                                0,
                                0L,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM
                            )
                            decoderInputEnded = true
                        } else {
                            val sampleTime = audioExtractor.sampleTime
                                .coerceAtLeast(0L)

                            decoderInstance.queueInputBuffer(
                                inputIndex,
                                0,
                                sampleSize,
                                sampleTime,
                                audioExtractor.sampleFlags
                            )

                            tracker.update(sampleTime, sampleSize.toLong())
                            audioExtractor.advance()
                        }
                    }
                }

                val outputIndex =
                    decoderInstance.dequeueOutputBuffer(decoderInfo, 10000L)

                when {
                    outputIndex == MediaCodec.INFO_TRY_AGAIN_LATER -> Unit

                    outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val changedFormat = decoderInstance.outputFormat

                        outputChannels = try {
                            changedFormat.getInteger(
                                MediaFormat.KEY_CHANNEL_COUNT
                            )
                        } catch (_: Throwable) {
                            sourceChannels
                        }

                        pcmEncoding = try {
                            changedFormat.getInteger(
                                MediaFormat.KEY_PCM_ENCODING
                            )
                        } catch (_: Throwable) {
                            AudioFormat.ENCODING_PCM_16BIT
                        }

                        val outputRate = try {
                            changedFormat.getInteger(
                                MediaFormat.KEY_SAMPLE_RATE
                            )
                        } catch (_: Throwable) {
                            sourceRate
                        }

                        if (outputRate != sourceRate) {
                            throw IllegalArgumentException(
                                "audio decoder changed sample rate; resampling is unavailable"
                            )
                        }

                        if (
                            pcmEncoding != AudioFormat.ENCODING_PCM_16BIT &&
                            pcmEncoding != AudioFormat.ENCODING_PCM_8BIT &&
                            pcmEncoding != AudioFormat.ENCODING_PCM_FLOAT &&
                            pcmEncoding != AudioFormat.ENCODING_PCM_24BIT_PACKED &&
                            pcmEncoding != AudioFormat.ENCODING_PCM_32BIT
                        ) {
                            throw IllegalArgumentException(
                                "unsupported decoded PCM format"
                            )
                        }
                    }

                    outputIndex >= 0 -> {
                        val outputBuffer =
                            decoderInstance.getOutputBuffer(outputIndex)

                        val eos =
                            decoderInfo.flags and
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0

                        if (decoderInfo.size > 0 && outputBuffer != null) {
                            decodePcm(outputBuffer, decoderInfo)
                        }

                        decoderInstance.releaseOutputBuffer(outputIndex, false)

                        if (eos) decoderOutputEnded = true
                    }
                }

                drainEncoder()
            }

            while (!encoderInputEnded) {
                checkCancelled(job)
                val inputIndex =
                    encoderInstance.dequeueInputBuffer(10000L)

                if (inputIndex >= 0) {
                    encoderInstance.queueInputBuffer(
                        inputIndex,
                        0,
                        0,
                        0L,
                        MediaCodec.BUFFER_FLAG_END_OF_STREAM
                    )
                    encoderInputEnded = true
                } else {
                    drainEncoder()
                }
            }

            while (!encoderOutputEnded) {
                checkCancelled(job)
                drainEncoder()
                if (!encoderOutputEnded) Thread.sleep(5L)
            }

            if (!muxerStarted) {
                throw IllegalStateException("AAC encoder produced no output")
            }

            if (videoExtractor != null && videoOutputTrack >= 0) {
                tracker.startPhase(0.5, 0.5)
                copyVideoSamples(
                    videoExtractor,
                    videoTrack,
                    muxer!!,
                    videoOutputTrack,
                    job,
                    tracker
                )
            }

            checkCancelled(job)
            tracker.update(duration, force = true)
        } finally {
            try {
                decoder?.stop()
            } catch (_: Throwable) {
            }
            try {
                decoder?.release()
            } catch (_: Throwable) {
            }
            try {
                encoder?.stop()
            } catch (_: Throwable) {
            }
            try {
                encoder?.release()
            } catch (_: Throwable) {
            }
            if (muxerStarted) {
                try {
                    muxer?.stop()
                } catch (_: Throwable) {
                }
            }
            try {
                muxer?.release()
            } catch (_: Throwable) {
            }
            try {
                audioExtractor?.release()
            } catch (_: Throwable) {
            }
            try {
                videoExtractor?.release()
            } catch (_: Throwable) {
            }
        }
    }

    private fun copyVideoSamples(
        extractor: MediaExtractor,
        inputTrack: Int,
        muxer: MediaMuxer,
        outputTrack: Int,
        job: Job,
        tracker: ProgressTracker
    ) {
        extractor.seekTo(
            0L,
            MediaExtractor.SEEK_TO_CLOSEST_SYNC
        )

        var buffer = ByteBuffer.allocateDirect(
            initialBufferSize(extractor.getTrackFormat(inputTrack))
        ).order(ByteOrder.nativeOrder())

        val info = MediaCodec.BufferInfo()

        while (true) {
            checkCancelled(job)

            val sampleTrack = extractor.sampleTrackIndex
            if (sampleTrack < 0) break

            if (sampleTrack != inputTrack) {
                extractor.advance()
                continue
            }

            buffer.clear()
            var sampleSize = extractor.readSampleData(buffer, 0)
            if (sampleSize < 0) break

            if (sampleSize > buffer.capacity()) {
                buffer = growBuffer(buffer, sampleSize)
                buffer.clear()
                sampleSize = extractor.readSampleData(buffer, 0)
                if (sampleSize < 0) break
            }

            info.offset = 0
            info.size = sampleSize
            info.presentationTimeUs =
                extractor.sampleTime.coerceAtLeast(0L)
            info.flags = extractor.sampleFlags

            buffer.position(0)
            buffer.limit(sampleSize)

            muxer.writeSampleData(outputTrack, buffer, info)
            tracker.update(info.presentationTimeUs, sampleSize.toLong())
            extractor.advance()
        }
    }

    fun dispose() {
        for (job in jobs.values) {
            job.cancelled.set(true)
        }

        executor.shutdownNow()

        mainHandler.post {
            eventSink = null
        }

        try {
            methodChannel.setMethodCallHandler(null)
        } catch (_: Throwable) {
        }

        try {
            eventChannel.setStreamHandler(null)
        } catch (_: Throwable) {
        }
    }
}
