package com.zeb.player

import android.content.Context
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.FrameDropEffect
import androidx.media3.effect.Presentation
import androidx.media3.transformer.AudioEncoderSettings
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import java.io.File
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.abs

/**
 * Cuts clips out of a movie and writes them as 1080x1920 (9:16) H.264/AAC MP4.
 * Runs entirely on the phone with Media3 Transformer (MediaCodec): no internet,
 * no screen-capture permission, works from Android 5.
 *  - frame rate: 60 if the source is 50+ FPS, otherwise 30 (frames are only ever
 *    dropped, never invented, so a 24/25 FPS movie keeps its own rate)
 *  - loudness: measured first, then gain + soft limiter to land near -14 LUFS
 *  - the picture itself is not colour-graded: highlights and shadows stay as in the source
 */
@androidx.annotation.OptIn(markerClass = [UnstableApi::class])
class ClipExporter(private val ctx: Context) {
    class Job(val id: String) {
        @Volatile var state = "queued"
        @Volatile var progress = 0.0
        @Volatile var uri: String? = null
        @Volatile var msg: String? = null
    }

    private val jobs = ConcurrentHashMap<String, Job>()
    private val exec = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun start(src: Uri, startMs: Long, endMs: Long, name: String, fill: Boolean, tree: Uri): String {
        val job = Job(UUID.randomUUID().toString())
        jobs[job.id] = job
        exec.execute { run(job, src, startMs, endMs, name, fill, tree) }
        return job.id
    }

    fun status(id: String): Map<String, Any?> {
        val j = jobs[id] ?: return mapOf("state" to "error", "msg" to "unknown job")
        return mapOf("state" to j.state, "progress" to j.progress, "uri" to j.uri, "msg" to j.msg)
    }

    private fun sourceFps(src: Uri): Float = try {
        val ex = MediaExtractor()
        ex.setDataSource(ctx, src, null)
        var fps = 30f
        for (i in 0 until ex.trackCount) {
            val f = ex.getTrackFormat(i)
            if (f.getString(MediaFormat.KEY_MIME)?.startsWith("video/") == true && f.containsKey(MediaFormat.KEY_FRAME_RATE)) {
                fps = try { f.getInteger(MediaFormat.KEY_FRAME_RATE).toFloat() } catch (e: Exception) { f.getFloat(MediaFormat.KEY_FRAME_RATE) }
                break
            }
        }
        ex.release()
        fps
    } catch (e: Exception) { 30f }

    private fun run(job: Job, src: Uri, startMs: Long, endMs: Long, name: String, fill: Boolean, tree: Uri) {
        val tmp = File(ctx.cacheDir, "zeb_clip_${job.id}.mp4")
        try {
            job.state = "measuring"
            val fps = sourceFps(src)
            val target = if (fps >= 50f) 60 else 30
            val lufs = LoudnessMeter.measure(ctx, src, startMs, endMs)
            val gainDb = lufs?.let { (-14.0 - it).coerceIn(-24.0, 24.0) } ?: 0.0

            job.state = "encoding"
            if (tmp.exists()) tmp.delete()
            val done = CountDownLatch(1)
            val error = AtomicReference<Throwable?>(null)
            val holder = AtomicReference<Transformer?>(null)

            main.post {
                try {
                    val clip = MediaItem.ClippingConfiguration.Builder()
                        .setStartPositionMs(startMs).setEndPositionMs(endMs).build()
                    val item = MediaItem.Builder().setUri(src).setClippingConfiguration(clip).build()
                    val video = mutableListOf<Effect>()
                    if (fps > target + 1f) video.add(FrameDropEffect.createDefaultFrameDropEffect(target.toFloat()))
                    video.add(Presentation.createForWidthAndHeight(
                        1080, 1920, if (fill) Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP else Presentation.LAYOUT_SCALE_TO_FIT))
                    val audio = mutableListOf<AudioProcessor>()
                    if (abs(gainDb) > 0.2) audio.add(GainProcessor(gainDb))
                    val edited = EditedMediaItem.Builder(item).setEffects(Effects(audio, video)).build()
                    val enc = DefaultEncoderFactory.Builder(ctx)
                        .setRequestedVideoEncoderSettings(
                            VideoEncoderSettings.Builder().setBitrate(if (target == 60) 16_000_000 else 12_000_000).build())
                        .setRequestedAudioEncoderSettings(AudioEncoderSettings.Builder().setBitrate(192_000).build())
                        .setEnableFallback(true).build()
                    val t = Transformer.Builder(ctx)
                        .setVideoMimeType(MimeTypes.VIDEO_H264)
                        .setAudioMimeType(MimeTypes.AUDIO_AAC)
                        .setEncoderFactory(enc)
                        .addListener(object : Transformer.Listener {
                            override fun onCompleted(composition: Composition, exportResult: ExportResult) { done.countDown() }
                            override fun onError(composition: Composition, exportResult: ExportResult, exportException: ExportException) {
                                error.set(exportException); done.countDown()
                            }
                        }).build()
                    holder.set(t)
                    t.start(edited, tmp.absolutePath)
                } catch (e: Throwable) { error.set(e); done.countDown() }
            }

            var waited = 0
            while (!done.await(400, TimeUnit.MILLISECONDS)) {
                main.post {
                    try {
                        val t = holder.get()
                        if (t != null) {
                            val h = ProgressHolder()
                            if (t.getProgress(h) != Transformer.PROGRESS_STATE_NOT_STARTED) job.progress = h.progress / 100.0
                        }
                    } catch (e: Throwable) {}
                }
                if (++waited > 3000) { // about 20 minutes
                    main.post { try { holder.get()?.cancel() } catch (e: Throwable) {} }
                    throw IllegalStateException("Export took too long")
                }
            }
            error.get()?.let { throw it }

            job.state = "saving"
            val treeDoc = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
            val doc = DocumentsContract.createDocument(ctx.contentResolver, treeDoc, "video/mp4", "$name.mp4")
                ?: throw IllegalStateException("Cannot create file in the chosen folder")
            ctx.contentResolver.openOutputStream(doc)!!.use { out -> tmp.inputStream().use { it.copyTo(out) } }
            job.uri = doc.toString()
            job.progress = 1.0
            job.state = "done"
        } catch (e: Throwable) {
            job.state = "error"
            job.msg = e.message ?: e.javaClass.simpleName
        } finally {
            tmp.delete()
        }
    }
}
