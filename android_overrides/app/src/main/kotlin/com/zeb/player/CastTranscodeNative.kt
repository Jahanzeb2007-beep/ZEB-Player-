// android_overrides/app/src/main/kotlin/com/zeb/player/CastTranscodeNative.kt
package com.zeb.player

import android.app.Activity
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaCodecList
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.max
import kotlin.math.min

class CastTranscodeNative(
    private val act: Activity,
    engine: FlutterEngine
) {
    private data class Job(
        val id: String,
        val cancelled: AtomicBoolean = AtomicBoolean(false)
    )

    private data class Sample(
        val track: Int,
        val bytes: ByteArray,
        val pts: Long,
        val flags: Int
    )

    private data class EncoderChoice(
        val name: String,
        val hardware: Boolean
    )

    private val main = Handler(Looper.getMainLooper())
    private val jobs = ConcurrentHashMap<String, Job>()
    private val methodChannel = MethodChannel(
        engine.dartExecutor.binaryMessenger,
        "zeb/cast_transcode"
    )
    private val eventChannel = EventChannel(
        engine.dartExecutor.binaryMessenger,
        "zeb/cast_transcode/events"
    )

    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    @Volatile
    private var disposed = false

    init {
        methodChannel.setMethodCallHandler(::onMethodCall)
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (disposed) {
            result.success(mapOf("ok" to false, "error" to "Transcoder is disposed"))
            return
        }

        when (call.method) {
            "transcode" -> startTranscode(call, result)
            "cancel" -> {
                val id = call.argument<String>("jobId")
                val job = id?.let { jobs[it] }
                if (job != null) job.cancelled.set(true)
                result.success(mapOf("ok" to (job != null)))
            }
            "capabilities" -> result.success(capabilities())
            else -> result.notImplemented()
        }
    }

    private fun startTranscode(call: MethodCall, result: MethodChannel.Result) {
        val src = call.argument<String>("src")?.trim().orEmpty()
        val dst = call.argument<String>("dst")?.trim().orEmpty()
        val maxHeight = (call.argument<Number>("maxHeight")?.toInt() ?: 1080)
            .coerceIn(144, 4320)
        val videoBitrate = (call.argument<Number>("videoBitrate")?.toInt() ?: 6_000_000)
            .coerceIn(250_000, 50_000_000)

        if (src.isEmpty() || dst.isEmpty()) {
            result.success(mapOf("ok" to false, "error" to "Source and destination are required"))
            return
        }
        if (!src.startsWith("content://") && !File(src).isAbsolute) {
            result.success(mapOf("ok" to false, "error" to "Source must be an absolute path or content URI"))
            return
        }
        if (!File(dst).isAbsolute) {
            result.success(mapOf("ok" to false, "error" to "Destination must be an absolute path"))
            return
        }

        val id = UUID.randomUUID().toString()
        val job = Job(id)
        jobs[id] = job
        emitProgress(id, 0.0)

        Thread({
            val temp = File("$dst.$id.tmp")
            var success = false
            var failure = "Transcode failed"
            try {
                checkCancelled(job)
                val output = transcodeFile(src, temp, maxHeight, videoBitrate, job)
                checkCancelled(job)
                if (!output) throw IOException("Unsupported source: no usable video track")

                val destination = File(dst)
                destination.parentFile?.let {
                    if (!it.exists() && !it.mkdirs()) {
                        throw IOException("Cannot create destination directory")
                    }
                }
                if (destination.exists() && !destination.delete()) {
                    throw IOException("Cannot replace destination file")
                }
                if (!temp.renameTo(destination)) {
                    throw IOException("Could not move completed file into place")
                }
                success = true
                emitProgress(id, 1.0)
            } catch (error: Throwable) {
                failure = when {
                    job.cancelled.get() -> "Cancelled"
                    error.message?.contains("ENOSPC", true) == true ||
                        error.message?.contains("no space", true) == true ->
                        "Not enough storage space"
                    error is IOException -> error.message ?: "File error"
                    error.message?.contains("encoder", true) == true ->
                        error.message ?: "No compatible H.264 encoder"
                    else -> error.message ?: "Transcode failed"
                }
            } finally {
                if (!success && temp.exists()) temp.delete()
                jobs.remove(id)
                val response = if (success) {
                    mapOf("ok" to true, "path" to dst)
                } else {
                    mapOf("ok" to false, "error" to failure)
                }
                main.post {
                    if (!disposed) result.success(response)
                }
            }
        }, "zeb-cast-transcode-$id").start()
    }

    private fun capabilities(): Map<String, Any> {
        val choice = chooseH264Encoder()
        val maxHeight = choice?.let {
            try {
                val codec = MediaCodec.createByCodecName(it.name)
                try {
                    codec.codecInfo
                        .getCapabilitiesForType(MediaFormat.MIMETYPE_VIDEO_AVC)
                        .videoCapabilities.supportedHeights.upper
                } finally {
                    codec.release()
                }
            } catch (_: Exception) {
                0
            }
        } ?: 0

        return mapOf(
            "ok" to true,
            "h264Encoder" to (choice != null),
            "hardware" to (choice?.hardware ?: false),
            "maxEncodeHeight" to maxHeight
        )
    }

    private fun chooseH264Encoder(): EncoderChoice? {
        val codecs = MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos
            .filter { info ->
                info.isEncoder && info.supportedTypes.any {
                    it.equals(MediaFormat.MIMETYPE_VIDEO_AVC, true)
                }
            }

        if (codecs.isEmpty()) return null
        val selected = codecs.firstOrNull { isHardware(it) } ?: codecs.first()
        return EncoderChoice(selected.name, isHardware(selected))
    }

    private fun isHardware(info: MediaCodecInfo): Boolean {
        return if (Build.VERSION.SDK_INT >= 29) {
            info.isHardwareAccelerated
        } else {
            !info.name.startsWith("OMX.google.", true) &&
                !info.name.startsWith("c2.android.", true)
        }
    }

    private fun transcodeFile(
        source: String,
        temp: File,
        maxHeight: Int,
        videoBitrate: Int,
        job: Job
    ): Boolean {
        val extractor = MediaExtractor()
        var muxer: MediaMuxer? = null
        val samples = ArrayList<Sample>()
        var rotation = 0

        try {
            setSource(extractor, source)

            var videoSourceTrack = -1
            var audioSourceTrack = -1
            var videoFormat: MediaFormat? = null
            var audioFormat: MediaFormat? = null

            for (index in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(index)
                val mime = format.getString(MediaFormat.KEY_MIME) ?: continue
                if (mime.startsWith("video/") && videoSourceTrack == -1) {
                    videoSourceTrack = index
                    videoFormat = format
                } else if (mime.startsWith("audio/") && audioSourceTrack == -1) {
                    audioSourceTrack = index
                    audioFormat = format
                }
            }

            if (videoSourceTrack == -1 || videoFormat == null) return false
            rotation = if (videoFormat.containsKey("rotation-degrees")) {
                videoFormat.getInteger("rotation-degrees")
            } else {
                0
            }
            val durationUs = videoFormat.getLongOrDefault(MediaFormat.KEY_DURATION, 0L)

            val choice = chooseH264Encoder()
                ?: throw IOException("No compatible H.264 encoder")

            lastVideoOutputFormat = null
            lastAudioOutputFormat = null

            samples.addAll(
                encodeVideo(
                    source,
                    videoSourceTrack,
                    videoFormat,
                    maxHeight,
                    videoBitrate,
                    durationUs,
                    choice,
                    job
                )
            )

            if (audioSourceTrack >= 0 && audioFormat != null) {
                val audioMime = audioFormat.getString(MediaFormat.KEY_MIME).orEmpty()
                if (audioMime.equals(MediaFormat.MIMETYPE_AUDIO_AAC, true)) {
                    samples.addAll(copyAudio(source, audioSourceTrack, job))
                } else {
                    samples.addAll(encodeAudio(source, audioSourceTrack, audioFormat, job))
                }
            }

            checkCancelled(job)
            if (samples.isEmpty()) throw IOException("No encoded media samples")

            muxer = MediaMuxer(
                temp.absolutePath,
                MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4
            )
            if (rotation != 0) muxer.setOrientationHint(rotation)

            val videoOut = lastVideoOutputFormat
                ?: throw IOException("H.264 encoder did not produce an output format")
            val videoTrack = muxer.addTrack(videoOut)
            val audioOut = lastAudioOutputFormat
            val audioTrack = if (audioOut != null) muxer.addTrack(audioOut) else -1

            muxer.start()
            val ordered = samples.sortedWith(
                compareBy<Sample> { it.pts }.thenBy { it.track }
            )
            val info = MediaCodec.BufferInfo()
            for (sample in ordered) {
                checkCancelled(job)
                val track = if (sample.track == 0) videoTrack else audioTrack
                if (track < 0) continue
                val buffer = ByteBuffer.wrap(sample.bytes)
                info.set(0, sample.bytes.size, sample.pts, sample.flags)
                muxer.writeSampleData(track, buffer, info)
            }
            return true
        } finally {
            try {
                muxer?.stop()
            } catch (_: Exception) {
            }
            try {
                muxer?.release()
            } catch (_: Exception) {
            }
            extractor.release()
        }
    }

    @Volatile
    private var lastVideoOutputFormat: MediaFormat? = null

    @Volatile
    private var lastAudioOutputFormat: MediaFormat? = null

    private fun encodeVideo(
        source: String,
        sourceTrack: Int,
        inputFormat: MediaFormat,
        maxHeight: Int,
        bitrate: Int,
        durationUs: Long,
        choice: EncoderChoice,
        job: Job
    ): List<Sample> {
        val width = inputFormat.getInteger(MediaFormat.KEY_WIDTH).coerceAtLeast(2)
        val height = inputFormat.getInteger(MediaFormat.KEY_HEIGHT).coerceAtLeast(2)
        val scale = min(1.0, maxHeight.toDouble() / height.toDouble())
        val outHeight = evenDimension((height * scale).toInt())
        val outWidth = evenDimension((width * scale).toInt())
        val frameRate = inputFormat.getIntegerOrDefault(MediaFormat.KEY_FRAME_RATE, 30)
            .coerceIn(1, 60)

        val encoderFormat = MediaFormat.createVideoFormat(
            MediaFormat.MIMETYPE_VIDEO_AVC,
            outWidth,
            outHeight
        ).apply {
            setInteger(
                MediaFormat.KEY_COLOR_FORMAT,
                MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface
            )
            setInteger(MediaFormat.KEY_BIT_RATE, bitrate)
            setInteger(MediaFormat.KEY_FRAME_RATE, frameRate)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 2)
        }

        var extractor: MediaExtractor? = null
        var decoder: MediaCodec? = null
        var encoder: MediaCodec? = null
        var inputSurface: android.view.Surface? = null
        val output = ArrayList<Sample>()
        var encoderEos = false
        var decoderEos = false
        var extractorEos = false
        var lastProgress = 0.0

        try {
            extractor = MediaExtractor()
            setSource(extractor, source)
            extractor.selectTrack(sourceTrack)

            encoder = MediaCodec.createByCodecName(choice.name)
            encoder.configure(encoderFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            inputSurface = encoder.createInputSurface()
            encoder.start()

            val mime = inputFormat.getString(MediaFormat.KEY_MIME)
                ?: throw IOException("Unsupported source video format")
            decoder = MediaCodec.createDecoderByType(mime)
            decoder.configure(inputFormat, inputSurface, null, 0)
            decoder.start()

            val decoderInfo = MediaCodec.BufferInfo()
            val encoderInfo = MediaCodec.BufferInfo()

            while (!encoderEos) {
                checkCancelled(job)

                if (!extractorEos) {
                    val inputIndex = decoder.dequeueInputBuffer(10_000)
                    if (inputIndex >= 0) {
                        val inputBuffer = decoder.getInputBuffer(inputIndex)
                            ?: throw IOException("Video decoder input unavailable")
                        inputBuffer.clear()
                        val size = extractor.readSampleData(inputBuffer, 0)
                        if (size < 0) {
                            decoder.queueInputBuffer(
                                inputIndex, 0, 0, 0L,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM
                            )
                            extractorEos = true
                        } else {
                            val pts = extractor.sampleTime.coerceAtLeast(0L)
                            decoder.queueInputBuffer(
                                inputIndex, 0, size, pts, extractor.sampleFlags
                            )
                            if (durationUs > 0L) {
                                val progress = (pts.toDouble() / durationUs)
                                    .coerceIn(0.0, 0.98)
                                if (progress > lastProgress) {
                                    lastProgress = progress
                                    emitProgress(job.id, progress)
                                }
                            }
                            extractor.advance()
                        }
                    }
                }

                if (!decoderEos) {
                    val outputIndex = decoder.dequeueOutputBuffer(decoderInfo, 10_000)
                    if (outputIndex >= 0) {
                        val render = decoderInfo.size > 0
                        decoder.releaseOutputBuffer(outputIndex, render)
                        if ((decoderInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            decoderEos = true
                            encoder.signalEndOfInputStream()
                        }
                    }
                }

                val encodedIndex = encoder.dequeueOutputBuffer(encoderInfo, 10_000)
                when {
                    encodedIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        lastVideoOutputFormat = encoder.outputFormat
                    }
                    encodedIndex >= 0 -> {
                        val buffer = encoder.getOutputBuffer(encodedIndex)
                        if (buffer != null && encoderInfo.size > 0 &&
                            (encoderInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0
                        ) {
                            val data = ByteArray(encoderInfo.size)
                            buffer.position(encoderInfo.offset)
                            buffer.limit(encoderInfo.offset + encoderInfo.size)
                            buffer.get(data)
                            output.add(
                                Sample(
                                    0,
                                    data,
                                    encoderInfo.presentationTimeUs,
                                    encoderInfo.flags and MediaCodec.BUFFER_FLAG_KEY_FRAME
                                )
                            )
                        }
                        if ((encoderInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            encoderEos = true
                        }
                        encoder.releaseOutputBuffer(encodedIndex, false)
                    }
                }
            }
        } finally {
            try {
                decoder?.stop()
            } catch (_: Exception) {
            }
            try {
                decoder?.release()
            } catch (_: Exception) {
            }
            try {
                encoder?.stop()
            } catch (_: Exception) {
            }
            try {
                encoder?.release()
            } catch (_: Exception) {
            }
            try {
                inputSurface?.release()
            } catch (_: Exception) {
            }
            extractor?.release()
        }

        if (lastVideoOutputFormat == null) {
            throw IOException("H.264 encoder did not produce an output format")
        }
        return output
    }

    private fun copyAudio(
        source: String,
        sourceTrack: Int,
        job: Job
    ): List<Sample> {
        val extractor = MediaExtractor()
        val output = ArrayList<Sample>()
        try {
            setSource(extractor, source)
            extractor.selectTrack(sourceTrack)
            lastAudioOutputFormat = extractor.getTrackFormat(sourceTrack)
            val buffer = ByteBuffer.allocate(1024 * 1024)
            while (true) {
                checkCancelled(job)
                buffer.clear()
                val size = extractor.readSampleData(buffer, 0)
                if (size < 0) break
                val bytes = ByteArray(size)
                buffer.position(0)
                buffer.get(bytes)
                output.add(
                    Sample(
                        1,
                        bytes,
                        extractor.sampleTime.coerceAtLeast(0L),
                        extractor.sampleFlags
                    )
                )
                extractor.advance()
            }
        } finally {
            extractor.release()
        }
        return output
    }

    private fun encodeAudio(
        source: String,
        sourceTrack: Int,
        inputFormat: MediaFormat,
        job: Job
    ): List<Sample> {
        val mime = inputFormat.getString(MediaFormat.KEY_MIME)
            ?: throw IOException("Unsupported source audio format")
        val outputFormat = MediaFormat.createAudioFormat(
            MediaFormat.MIMETYPE_AUDIO_AAC,
            44_100,
            2
        ).apply {
            setInteger(
                MediaFormat.KEY_AAC_PROFILE,
                MediaCodecInfo.CodecProfileLevel.AACObjectLC
            )
            setInteger(MediaFormat.KEY_BIT_RATE, 128_000)
            setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16_384)
        }

        var extractor: MediaExtractor? = null
        var decoder: MediaCodec? = null
        var encoder: MediaCodec? = null
        val output = ArrayList<Sample>()
        val pendingPcm = ArrayDeque<ByteArray>()
        var extractorEos = false
        var decoderEos = false
        var encoderInputEos = false
        var encoderEos = false
        var nextPtsUs = 0L

        try {
            extractor = MediaExtractor()
            setSource(extractor, source)
            extractor.selectTrack(sourceTrack)

            decoder = MediaCodec.createDecoderByType(mime)
            decoder.configure(inputFormat, null, null, 0)
            decoder.start()

            encoder = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
            encoder.configure(outputFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            encoder.start()

            val decoderInfo = MediaCodec.BufferInfo()
            val encoderInfo = MediaCodec.BufferInfo()

            while (!encoderEos) {
                checkCancelled(job)

                if (!extractorEos) {
                    val index = decoder.dequeueInputBuffer(10_000)
                    if (index >= 0) {
                        val buffer = decoder.getInputBuffer(index)
                            ?: throw IOException("Audio decoder input unavailable")
                        buffer.clear()
                        val size = extractor.readSampleData(buffer, 0)
                        if (size < 0) {
                            decoder.queueInputBuffer(
                                index, 0, 0, 0L,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM
                            )
                            extractorEos = true
                        } else {
                            decoder.queueInputBuffer(
                                index,
                                0,
                                size,
                                extractor.sampleTime.coerceAtLeast(0L),
                                extractor.sampleFlags
                            )
                            extractor.advance()
                        }
                    }
                }

                if (!decoderEos) {
                    val index = decoder.dequeueOutputBuffer(decoderInfo, 10_000)
                    if (index >= 0) {
                        val buffer = decoder.getOutputBuffer(index)
                        if (buffer != null && decoderInfo.size > 0) {
                            val data = ByteArray(decoderInfo.size)
                            buffer.position(decoderInfo.offset)
                            buffer.limit(decoderInfo.offset + decoderInfo.size)
                            buffer.get(data)
                            val pcm = convertPcmToStereo44100(
                                data,
                                inputFormat.getIntegerOrDefault(
                                    MediaFormat.KEY_SAMPLE_RATE,
                                    44_100
                                ),
                                inputFormat.getIntegerOrDefault(
                                    MediaFormat.KEY_CHANNEL_COUNT,
                                    2
                                )
                            )
                            if (pcm.isNotEmpty()) pendingPcm.addLast(pcm)
                        }
                        if ((decoderInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            decoderEos = true
                        }
                        decoder.releaseOutputBuffer(index, false)
                    }
                }

                if (pendingPcm.isNotEmpty()) {
                    val inputIndex = encoder.dequeueInputBuffer(0)
                    if (inputIndex >= 0) {
                        val buffer = encoder.getInputBuffer(inputIndex)
                            ?: throw IOException("AAC encoder input unavailable")
                        buffer.clear()
                        val pcm = pendingPcm.removeFirst()
                        val size = min(pcm.size, buffer.remaining())
                        buffer.put(pcm, 0, size)
                        val pts = nextPtsUs
                        nextPtsUs += size.toLong() * 1_000_000L / (44_100L * 2L * 2L)
                        encoder.queueInputBuffer(inputIndex, 0, size, pts, 0)
                    }
                } else if (decoderEos && !encoderInputEos) {
                    val inputIndex = encoder.dequeueInputBuffer(0)
                    if (inputIndex >= 0) {
                        encoder.queueInputBuffer(
                            inputIndex, 0, 0, nextPtsUs,
                            MediaCodec.BUFFER_FLAG_END_OF_STREAM
                        )
                        encoderInputEos = true
                    }
                }

                val encodedIndex = encoder.dequeueOutputBuffer(encoderInfo, 10_000)
                when {
                    encodedIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        lastAudioOutputFormat = encoder.outputFormat
                    }
                    encodedIndex >= 0 -> {
                        val buffer = encoder.getOutputBuffer(encodedIndex)
                        if (buffer != null && encoderInfo.size > 0 &&
                            (encoderInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0
                        ) {
                            val data = ByteArray(encoderInfo.size)
                            buffer.position(encoderInfo.offset)
                            buffer.limit(encoderInfo.offset + encoderInfo.size)
                            buffer.get(data)
                            output.add(
                                Sample(
                                    1,
                                    data,
                                    encoderInfo.presentationTimeUs,
                                    encoderInfo.flags
                                )
                            )
                        }
                        if ((encoderInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            encoderEos = true
                        }
                        encoder.releaseOutputBuffer(encodedIndex, false)
                    }
                }
            }
        } finally {
            try {
                decoder?.stop()
            } catch (_: Exception) {
            }
            try {
                decoder?.release()
            } catch (_: Exception) {
            }
            try {
                encoder?.stop()
            } catch (_: Exception) {
            }
            try {
                encoder?.release()
            } catch (_: Exception) {
            }
            extractor?.release()
        }

        if (lastAudioOutputFormat == null) {
            throw IOException("AAC encoder did not produce an output format")
        }
        return output
    }

    private fun convertPcmToStereo44100(
        input: ByteArray,
        sampleRate: Int,
        channels: Int
    ): ByteArray {
        // HDR and 10-bit video are decoded to the decoder's 8-bit surface output;
        // this path does not perform HDR tone mapping.
        if (input.isEmpty()) return input
        val safeChannels = channels.coerceIn(1, 8)
        val sourceRate = sampleRate.coerceIn(8_000, 192_000)
        val inputFrames = input.size / 2 / safeChannels
        if (inputFrames <= 0) return ByteArray(0)

        val source = ByteBuffer.wrap(input).order(ByteOrder.LITTLE_ENDIAN)
        val stereo = ShortArray(inputFrames * 2)
        for (frame in 0 until inputFrames) {
            val frameSamples = IntArray(safeChannels)
            for (channel in 0 until safeChannels) {
                frameSamples[channel] = source.short.toInt()
            }
            val left: Int
            val right: Int
            if (safeChannels == 1) {
                left = frameSamples[0]
                right = left
            } else if (safeChannels == 2) {
                left = frameSamples[0]
                right = frameSamples[1]
            } else {
                left = frameSamples[0]
                right = frameSamples[1]
            }
            stereo[frame * 2] = left.toShort()
            stereo[frame * 2 + 1] = right.toShort()
        }

        val outputFrames = max(
            1,
            (inputFrames.toLong() * 44_100L / sourceRate).toInt()
        )
        val result = ByteBuffer.allocate(outputFrames * 4).order(ByteOrder.LITTLE_ENDIAN)
        for (frame in 0 until outputFrames) {
            val sourceFrame = min(
                inputFrames - 1,
                frame.toLong().times(sourceRate).div(44_100L).toInt()
            )
            result.putShort(stereo[sourceFrame * 2])
            result.putShort(stereo[sourceFrame * 2 + 1])
        }
        return result.array()
    }

    private fun setSource(extractor: MediaExtractor, source: String) {
        if (source.startsWith("content://")) {
            extractor.setDataSource(act, Uri.parse(source), null)
        } else {
            extractor.setDataSource(source)
        }
    }

    private fun evenDimension(value: Int): Int {
        return value.coerceAtLeast(2) and -2
    }

    private fun MediaFormat.getIntegerOrDefault(key: String, fallback: Int): Int {
        return try {
            if (containsKey(key)) getInteger(key) else fallback
        } catch (_: Exception) {
            fallback
        }
    }

    private fun MediaFormat.getLongOrDefault(key: String, fallback: Long): Long {
        return try {
            if (containsKey(key)) getLong(key) else fallback
        } catch (_: Exception) {
            fallback
        }
    }

    private fun checkCancelled(job: Job) {
        if (job.cancelled.get() || disposed) throw IOException("Cancelled")
    }

    private fun emitProgress(jobId: String, progress: Double) {
        val safeProgress = progress.coerceIn(0.0, 1.0)
        main.post {
            if (!disposed) {
                eventSink?.success(mapOf("jobId" to jobId, "progress" to safeProgress))
            }
        }
    }

    fun dispose() {
        if (disposed) return
        disposed = true
        jobs.values.forEach { it.cancelled.set(true) }
        jobs.clear()
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        eventSink = null
    }
}
