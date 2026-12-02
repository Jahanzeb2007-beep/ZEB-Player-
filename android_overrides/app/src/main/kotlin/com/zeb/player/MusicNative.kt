package com.zeb.player

import android.app.Activity
import android.app.AlarmManager
import android.app.PendingIntent
import android.app.RecoverableSecurityException
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.BroadcastReceiver
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.IntentSender
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.database.ContentObserver
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.media.audiofx.AudioEffect
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.LoudnessEnhancer
import android.media.audiofx.Virtualizer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import android.provider.OpenableColumns
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.nio.ByteOrder
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * Native Kotlin bridge for MethodChannel("zeb/music") & EventChannel("zeb/music/events").
 * Register in MainActivity.configureFlutterEngine with:
 *   MusicNative.register(flutterEngine, this)
 * And forward onActivityResult to:
 *   MusicNative.onActivityResult(requestCode, resultCode, data)
 */
class MusicNative(private val activity: Activity) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL_NAME = "zeb/music"
        const val EVENTS_NAME = "zeb/music/events"
        private const val REQ_SCOPED_WRITE = 9401
        private const val REQ_SCOPED_DELETE = 9402
        private const val REQ_PICK_TEXT = 9403
        private const val REQ_SAVE_TEXT = 9404
        private const val MAX_TEXT_BYTES = 2 * 1024 * 1024

        @Volatile
        private var eventSink: EventChannel.EventSink? = null
        private val mainHandler = Handler(Looper.getMainLooper())
        private var pendingPermissionResult: MethodChannel.Result? = null
        private var pendingPermissionCode: Int = 0
        private var pendingTextResult: MethodChannel.Result? = null
        private var pendingSaveText: String = ""
        private var activeInstance: MusicNative? = null

        fun register(flutterEngine: FlutterEngine, activity: Activity) {
            activeInstance?.stopRouteMonitoring()
            val handler = MusicNative(activity)
            activeInstance = handler
            handler.startRouteMonitoring()
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
                .setMethodCallHandler(handler)
            EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENTS_NAME)
                .setStreamHandler(object : EventChannel.StreamHandler {
                    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                        eventSink = events
                    }
                    override fun onCancel(arguments: Any?) {
                        eventSink = null
                    }
                })

            PlaybackService.onMusicAction = { action, posMs ->
                emitEvent(
                    hashMapOf(
                        "event" to "serviceAction",
                        "action" to action,
                        "positionMs" to posMs
                    )
                )
            }
        }

        /** Backward compatible: MainActivity may still call the 2-argument form. */
        fun onActivityResult(requestCode: Int, resultCode: Int): Boolean =
            onActivityResult(requestCode, resultCode, null)

        fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
            if (requestCode == REQ_SCOPED_WRITE || requestCode == REQ_SCOPED_DELETE) {
                val res = pendingPermissionResult
                pendingPermissionResult = null
                res?.success(resultCode == Activity.RESULT_OK)
                return true
            }
            if (requestCode == REQ_PICK_TEXT || requestCode == REQ_SAVE_TEXT) {
                val res = pendingTextResult
                pendingTextResult = null
                val inst = activeInstance
                if (res == null || inst == null) return true
                if (resultCode != Activity.RESULT_OK || data?.data == null) {
                    res.success(hashMapOf("ok" to false, "cancelled" to true))
                    return true
                }
                val uri = data.data!!
                if (requestCode == REQ_PICK_TEXT) {
                    inst.worker.execute {
                        val out = inst.readTextFromUri(uri)
                        mainHandler.post { res.success(out) }
                    }
                } else {
                    val text = pendingSaveText
                    pendingSaveText = ""
                    inst.worker.execute {
                        val out = inst.writeTextToUri(uri, text)
                        mainHandler.post { res.success(out) }
                    }
                }
                return true
            }
            return false
        }

        fun emitMediaButton(action: String) {
            emitEvent(hashMapOf("event" to "mediaButton", "action" to action))
        }

        fun emitEvent(map: Map<String, Any?>) {
            mainHandler.post {
                try {
                    eventSink?.success(map)
                } catch (_: Throwable) {
                }
            }
        }
    }

    private val worker = Executors.newSingleThreadExecutor()
    private val cancelRgFlag = AtomicBoolean(false)

    private var eqSessionId: Int = -1
    private var platformEq: Equalizer? = null
    private var platformBass: BassBoost? = null
    private var platformVirt: Virtualizer? = null
    private var platformLoudness: LoudnessEnhancer? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "queryMediaStoreAudio" -> worker.execute {
                    val list = queryMediaStoreAudioInternal()
                    mainHandler.post { result.success(list) }
                }
                "getAlbumArtBytes" -> worker.execute {
                    val uri = call.argument<String>("uri") ?: ""
                    val path = call.argument<String>("path") ?: ""
                    val maxSize = call.argument<Int>("maxSize") ?: 256
                    val bytes = extractArtworkBytes(uri, path, maxSize)
                    mainHandler.post { result.success(bytes) }
                }
                "requestWritePermission" -> {
                    val uris = call.argument<List<String>>("uris") ?: emptyList()
                    requestScopedPermission(uris, isDelete = false, result = result)
                }
                "requestDeletePermission" -> {
                    val uris = call.argument<List<String>>("uris") ?: emptyList()
                    requestScopedPermission(uris, isDelete = true, result = result)
                }
                "replaceFileFromTemp" -> worker.execute {
                    val tempPath = call.argument<String>("tempPath") ?: ""
                    val targetPath = call.argument<String>("targetPath") ?: ""
                    val targetUri = call.argument<String>("targetUri") ?: ""
                    val ok = replaceFromTempInternal(tempPath, targetPath, targetUri)
                    mainHandler.post { result.success(ok) }
                }
                "moveOrRenameFile" -> worker.execute {
                    val srcPath = call.argument<String>("sourcePath") ?: ""
                    val destPath = call.argument<String>("destPath") ?: ""
                    val map = moveFileInternal(srcPath, destPath)
                    mainHandler.post { result.success(map) }
                }
                "renameFolder" -> worker.execute {
                    val folderPath = call.argument<String>("folderPath") ?: ""
                    val newName = call.argument<String>("newName") ?: ""
                    val map = renameFolderInternal(folderPath, newName)
                    mainHandler.post { result.success(map) }
                }
                "computeReplayGain" -> worker.execute {
                    val path = call.argument<String>("path") ?: ""
                    val uri = call.argument<String>("uri") ?: ""
                    val rg = computeReplayGainInternal(path, uri)
                    mainHandler.post { result.success(rg) }
                }
                "cancelReplayGain" -> {
                    cancelRgFlag.set(true)
                    result.success(true)
                }
                "extractWaveformPeaks" -> worker.execute {
                    val path = call.argument<String>("path") ?: ""
                    val uri = call.argument<String>("uri") ?: ""
                    val bars = call.argument<Int>("bars") ?: 96
                    val peaks = extractWaveformInternal(path, uri, bars)
                    mainHandler.post { result.success(peaks) }
                }
                "getAudioOutputRoute" -> result.success(detectAudioRoute())
                "getMusicVolume" -> result.success(currentVolumeMap())
                "openSystemEqualizer" -> {
                    val sid = call.argument<Int>("sessionId") ?: 0
                    result.success(openSystemEqualizerInternal(sid))
                }
                "pickTextFile" -> {
                    val types = call.argument<List<String>>("mimeTypes") ?: listOf("*/*")
                    startTextPicker(types, result)
                }
                "saveTextFile" -> {
                    val name = call.argument<String>("fileName") ?: "playlist.m3u8"
                    val text = call.argument<String>("text") ?: ""
                    val mime = call.argument<String>("mimeType") ?: "audio/x-mpegurl"
                    startTextSaver(name, text, mime, result)
                }
                "updateWidgetArtwork" -> worker.execute {
                    val art = call.argument<String>("artworkPath") ?: ""
                    saveWidgetArtwork(art)
                    mainHandler.post { result.success(true) }
                }
                "checkPlatformAudioEffectSupport" -> result.success(checkPlatformEffectsAvailable())
                "applyPlatformAudioEffects" -> {
                    val sid = call.argument<Int>("sessionId") ?: 0
                    val bands = call.argument<List<Double>>("bands") ?: emptyList()
                    val bass = call.argument<Int>("bass") ?: 0
                    val virt = call.argument<Int>("virtualizer") ?: 0
                    val boost = call.argument<Int>("boost") ?: 100
                    result.success(applyPlatformEffects(sid, bands, bass, virt, boost))
                }
                "updatePlaybackMetadata" -> {
                    val title = call.argument<String>("title") ?: "ZEB Music"
                    val artist = call.argument<String>("artist") ?: ""
                    val album = call.argument<String>("album") ?: ""
                    val art = call.argument<String>("artworkPath") ?: ""
                    val durationMs = (call.argument<Number>("durationMs") ?: 0).toLong()
                    val positionMs = (call.argument<Number>("positionMs") ?: 0).toLong()
                    val playing = call.argument<Boolean>("playing") ?: false
                    val isFav = call.argument<Boolean>("isFavorite") ?: false
                    val compact = call.argument<Boolean>("notifCompact") ?: false
                    ensurePlaybackServiceRunning(title)
                    PlaybackService.instance?.setMusicMetadata(
                        title, artist, album, art, durationMs, positionMs, playing, isFav, compact
                    )
                    result.success(true)
                }
                "createPinnedShortcut" -> {
                    val id = call.argument<String>("id") ?: "zeb_music"
                    val label = call.argument<String>("label") ?: "ZEB Music"
                    result.success(createShortcutInternal(id, label))
                }
                "updateWidgetState" -> {
                    val title = call.argument<String>("title") ?: "ZEB Music"
                    val artist = call.argument<String>("artist") ?: ""
                    val playing = call.argument<Boolean>("playing") ?: false
                    val isFav = call.argument<Boolean>("isFavorite") ?: false
                    val bgColor = call.argument<Int>("bgColor") ?: 0xFF0F172A.toInt()
                    val alpha = call.argument<Int>("alpha") ?: 235
                    val art = call.argument<String>("artworkPath")
                    if (art != null) {
                        worker.execute {
                            saveWidgetArtwork(art)
                            mainHandler.post {
                                updateWidgets(title, artist, playing, isFav, bgColor, alpha)
                                result.success(true)
                            }
                        }
                    } else {
                        updateWidgets(title, artist, playing, isFav, bgColor, alpha)
                        result.success(true)
                    }
                }
                "scheduleWakeAlarm" -> {
                    val epochMs = (call.argument<Number>("epochMs") ?: 0).toLong()
                    val queueId = call.argument<String>("queueId") ?: "default"
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    result.success(scheduleWakeAlarmInternal(epochMs, queueId, enabled))
                }
                "syncAutoLibrarySnapshot" -> worker.execute {
                    val json = call.argument<String>("json") ?: "{}"
                    try {
                        File(activity.filesDir, "zeb_auto_snapshot.json").writeText(json)
                        mainHandler.post { result.success(true) }
                    } catch (_: Throwable) {
                        mainHandler.post { result.success(false) }
                    }
                }
                "analyzeAudioDna" -> worker.execute {
                    val path = call.argument<String>("path") ?: ""
                    val uri = call.argument<String>("uri") ?: ""
                    val dna = analyzeAudioDnaInternal(path, uri)
                    mainHandler.post { result.success(dna) }
                }
                "verifyAudioSpectrum" -> worker.execute {
                    val path = call.argument<String>("path") ?: ""
                    val uri = call.argument<String>("uri") ?: ""
                    val spec = verifyAudioSpectrumInternal(path, uri)
                    mainHandler.post { result.success(spec) }
                }
                "getHardwareTierProfile" -> {
                    result.success(ZebHyperNative.detectHardwareTier(activity))
                }
                "configureHyperCore" -> {
                    val sr = call.argument<Int>("sampleRateHz") ?: 48000
                    val contour = call.argument<Int>("contourPercent") ?: 45
                    val volIdx = call.argument<Int>("volumeLevelIndex") ?: 6
                    val sub = call.argument<Int>("subHarmonicPercent") ?: 35
                    val vocal = call.argument<Int>("vocalPocketPercent") ?: 25
                    val limiter = call.argument<Boolean>("softKneeLimiter") ?: true
                    result.success(
                        ZebHyperNative.configureHyperCore(sr, contour, volIdx, sub, vocal, limiter)
                    )
                }
                "runHyperCoreBenchmark" -> worker.execute {
                    val sr = call.argument<Int>("sampleRateHz") ?: 48000
                    val frames = call.argument<Int>("frames") ?: 16384
                    val bench = ZebHyperNative.runBenchmark(sr, frames)
                    mainHandler.post { result.success(bench) }
                }
                else -> result.notImplemented()
            }
        } catch (t: Throwable) {
            result.error("ZEB_MUSIC_ERR", t.message, null)
        }
    }

    private fun queryMediaStoreAudioInternal(): List<Map<String, Any?>> {
        val out = mutableListOf<Map<String, Any?>>()
        val projection = mutableListOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.YEAR,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.DATE_MODIFIED,
            MediaStore.Audio.Media.DISPLAY_NAME
        )
        @Suppress("DEPRECATION")
        projection.add(MediaStore.Audio.Media.DATA)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            projection.add(MediaStore.Audio.Media.BITRATE)
            projection.add(MediaStore.Audio.Media.GENRE)
            projection.add(MediaStore.Audio.Media.ALBUM_ARTIST)
            projection.add(MediaStore.Audio.Media.COMPOSER)
            projection.add(MediaStore.Audio.Media.CD_TRACK_NUMBER)
        }

        val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0 OR ${MediaStore.Audio.Media.DURATION} > 0"
        val cursor = activity.contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projection.toTypedArray(),
            selection,
            null,
            "${MediaStore.Audio.Media.TITLE} ASC"
        ) ?: return out

        cursor.use { c ->
            val idIdx = c.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleIdx = c.getColumnIndex(MediaStore.Audio.Media.TITLE)
            val artistIdx = c.getColumnIndex(MediaStore.Audio.Media.ARTIST)
            val albumIdx = c.getColumnIndex(MediaStore.Audio.Media.ALBUM)
            val trackIdx = c.getColumnIndex(MediaStore.Audio.Media.TRACK)
            val yearIdx = c.getColumnIndex(MediaStore.Audio.Media.YEAR)
            val durIdx = c.getColumnIndex(MediaStore.Audio.Media.DURATION)
            val sizeIdx = c.getColumnIndex(MediaStore.Audio.Media.SIZE)
            val addedIdx = c.getColumnIndex(MediaStore.Audio.Media.DATE_ADDED)
            val modIdx = c.getColumnIndex(MediaStore.Audio.Media.DATE_MODIFIED)
            val nameIdx = c.getColumnIndex(MediaStore.Audio.Media.DISPLAY_NAME)
            @Suppress("DEPRECATION")
            val dataIdx = c.getColumnIndex(MediaStore.Audio.Media.DATA)
            val bitrateIdx = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R)
                c.getColumnIndex(MediaStore.Audio.Media.BITRATE) else -1
            val genreIdx = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R)
                c.getColumnIndex(MediaStore.Audio.Media.GENRE) else -1
            val albArtIdx = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R)
                c.getColumnIndex(MediaStore.Audio.Media.ALBUM_ARTIST) else -1
            val compIdx = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R)
                c.getColumnIndex(MediaStore.Audio.Media.COMPOSER) else -1

            while (c.moveToNext()) {
                val id = c.getLong(idIdx)
                val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
                val rawTrack = if (trackIdx >= 0) c.getInt(trackIdx) else 0
                val discNo = if (rawTrack >= 1000) rawTrack / 1000 else 1
                val trackNo = if (rawTrack >= 1000) rawTrack % 1000 else rawTrack
                val bitrateBps = if (bitrateIdx >= 0) c.getInt(bitrateIdx) else 0

                out.add(
                    hashMapOf(
                        "uri" to uri.toString(),
                        "path" to if (dataIdx >= 0) (c.getString(dataIdx) ?: "") else "",
                        "fileName" to if (nameIdx >= 0) (c.getString(nameIdx) ?: "") else "",
                        "title" to if (titleIdx >= 0) (c.getString(titleIdx) ?: "") else "",
                        "artist" to if (artistIdx >= 0) (c.getString(artistIdx) ?: "") else "",
                        "album" to if (albumIdx >= 0) (c.getString(albumIdx) ?: "") else "",
                        "albumArtist" to if (albArtIdx >= 0) (c.getString(albArtIdx) ?: "") else "",
                        "genre" to if (genreIdx >= 0) (c.getString(genreIdx) ?: "") else "",
                        "composer" to if (compIdx >= 0) (c.getString(compIdx) ?: "") else "",
                        "trackNo" to trackNo,
                        "discNo" to discNo,
                        "year" to if (yearIdx >= 0) c.getInt(yearIdx) else 0,
                        "durationMs" to if (durIdx >= 0) c.getLong(durIdx) else 0L,
                        "size" to if (sizeIdx >= 0) c.getLong(sizeIdx) else 0L,
                        "bitrateKbps" to (bitrateBps / 1000),
                        "addedAtMs" to (if (addedIdx >= 0) c.getLong(addedIdx) * 1000L else 0L),
                        "modifiedAtMs" to (if (modIdx >= 0) c.getLong(modIdx) * 1000L else 0L)
                    )
                )
            }
        }
        return out
    }

    private fun extractArtworkBytes(uriStr: String, path: String, maxSize: Int): ByteArray? {
        val mmr = MediaMetadataRetriever()
        return try {
            if (path.isNotBlank() && File(path).exists()) {
                mmr.setDataSource(path)
            } else if (uriStr.isNotBlank()) {
                mmr.setDataSource(activity, Uri.parse(uriStr))
            } else {
                return null
            }
            val raw = mmr.embeddedPicture ?: return null
            val decoded = BitmapFactory.decodeByteArray(raw, 0, raw.size) ?: return raw
            val scale = minOf(maxSize.toFloat() / decoded.width, maxSize.toFloat() / decoded.height, 1.0f)
            val w = max(1, (decoded.width * scale).toInt())
            val h = max(1, (decoded.height * scale).toInt())
            val scaled = if (scale < 1.0f) Bitmap.createScaledBitmap(decoded, w, h, true) else decoded
            val baos = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.JPEG, 82, baos)
            baos.toByteArray()
        } catch (_: Throwable) {
            null
        } finally {
            try { mmr.release() } catch (_: Throwable) {}
        }
    }

    private fun requestScopedPermission(
        uriStrings: List<String>,
        isDelete: Boolean,
        result: MethodChannel.Result
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success(true)
            return
        }
        val uris = uriStrings.mapNotNull { runCatching { Uri.parse(it) }.getOrNull() }
        if (uris.isEmpty()) {
            result.success(true)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                val pi = if (isDelete) {
                    MediaStore.createDeleteRequest(activity.contentResolver, uris)
                } else {
                    MediaStore.createWriteRequest(activity.contentResolver, uris)
                }
                pendingPermissionResult = result
                pendingPermissionCode = if (isDelete) REQ_SCOPED_DELETE else REQ_SCOPED_WRITE
                activity.startIntentSenderForResult(
                    pi.intentSender,
                    pendingPermissionCode,
                    null,
                    0,
                    0,
                    0
                )
            } catch (_: Throwable) {
                pendingPermissionResult = null
                result.success(false)
            }
        } else {
            // Android 10 (API 29)
            try {
                if (isDelete) {
                    activity.contentResolver.delete(uris.first(), null, null)
                }
                result.success(true)
            } catch (sec: SecurityException) {
                if (sec is RecoverableSecurityException) {
                    try {
                        pendingPermissionResult = result
                        val sender: IntentSender = sec.userAction.actionIntent.intentSender
                        activity.startIntentSenderForResult(
                            sender,
                            if (isDelete) REQ_SCOPED_DELETE else REQ_SCOPED_WRITE,
                            null,
                            0,
                            0,
                            0
                        )
                    } catch (_: Throwable) {
                        pendingPermissionResult = null
                        result.success(false)
                    }
                } else {
                    result.success(false)
                }
            }
        }
    }

    private fun replaceFromTempInternal(tempPath: String, targetPath: String, targetUri: String): Boolean {
        val tempFile = File(tempPath)
        if (!tempFile.exists() || tempFile.length() == 0L) return false

        // Prefer ContentResolver stream on Android 10+ so MediaStore stays consistent
        if (targetUri.startsWith("content://")) {
            try {
                activity.contentResolver.openOutputStream(Uri.parse(targetUri), "wt")?.use { out ->
                    FileInputStream(tempFile).use { inp -> inp.copyTo(out) }
                }
                return true
            } catch (_: Throwable) {
            }
        }

        if (targetPath.isNotBlank()) {
            return try {
                val target = File(targetPath)
                FileInputStream(tempFile).use { inp ->
                    FileOutputStream(target, false).use { out -> inp.copyTo(out) }
                }
                true
            } catch (_: Throwable) {
                false
            }
        }
        return false
    }

    private fun moveFileInternal(srcPath: String, destPath: String): Map<String, Any?> {
        return try {
            val src = File(srcPath)
            val dest = File(destPath)
            dest.parentFile?.mkdirs()
            if (!src.exists()) {
                return hashMapOf("ok" to false, "error" to "Source file missing")
            }
            src.copyTo(dest, overwrite = false)
            if (dest.length() == src.length()) {
                src.delete()
                hashMapOf("ok" to true, "newPath" to dest.absolutePath, "newUri" to dest.toURI().toString())
            } else {
                dest.delete()
                hashMapOf("ok" to false, "error" to "Copy verification failed")
            }
        } catch (t: Throwable) {
            hashMapOf("ok" to false, "error" to (t.message ?: "Move failed"))
        }
    }

    private fun renameFolderInternal(folderPath: String, newName: String): Map<String, Any?> {
        return try {
            val dir = File(folderPath)
            if (!dir.exists() || !dir.isDirectory) {
                return hashMapOf("ok" to false, "error" to "Folder not found")
            }
            val dest = File(dir.parentFile, newName)
            val ok = dir.renameTo(dest)
            hashMapOf("ok" to ok, "newPath" to dest.absolutePath)
        } catch (t: Throwable) {
            hashMapOf("ok" to false, "error" to (t.message ?: "Rename failed"))
        }
    }

    /**
     * Cancellable PCM RMS loudness estimator using platform MediaExtractor + MediaCodec.
     * Normalizes against -18 dBFS reference (honest RMS estimate, documented in MUSIC_NOT_IMPLEMENTED.md).
     */
    private fun computeReplayGainInternal(path: String, uriStr: String): Map<String, Any?> {
        cancelRgFlag.set(false)
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        return try {
            if (path.isNotBlank() && File(path).exists()) {
                extractor.setDataSource(path)
            } else if (uriStr.isNotBlank()) {
                extractor.setDataSource(activity, Uri.parse(uriStr), null)
            } else {
                return hashMapOf("ok" to false)
            }

            var audioTrack = -1
            var format: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                val mime = f.getString(MediaFormat.KEY_MIME) ?: ""
                if (mime.startsWith("audio/")) {
                    audioTrack = i
                    format = f
                    break
                }
            }
            if (audioTrack < 0 || format == null) return hashMapOf("ok" to false)

            extractor.selectTrack(audioTrack)
            val mime = format.getString(MediaFormat.KEY_MIME)!!
            codec = MediaCodec.createDecoderByType(mime)
            codec.configure(format, null, null, 0)
            codec.start()

            var sumSquares = 0.0
            var sampleCount = 0L
            var maxPeak = 0.0
            var sawEos = false
            val info = MediaCodec.BufferInfo()

            while (!sawEos && !cancelRgFlag.get()) {
                val inIdx = codec.dequeueInputBuffer(5000L)
                if (inIdx >= 0) {
                    val inBuf = codec.getInputBuffer(inIdx)!!
                    val read = extractor.readSampleData(inBuf, 0)
                    if (read < 0) {
                        codec.queueInputBuffer(inIdx, 0, 0, 0L, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        sawEos = true
                    } else {
                        codec.queueInputBuffer(inIdx, 0, read, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
                val outIdx = codec.dequeueOutputBuffer(info, 5000L)
                if (outIdx >= 0) {
                    val outBuf = codec.getOutputBuffer(outIdx)
                    if (outBuf != null && info.size > 0) {
                        outBuf.position(info.offset)
                        outBuf.limit(info.offset + info.size)
                        val shorts = outBuf.order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
                        while (shorts.hasRemaining()) {
                            val norm = shorts.get() / 32768.0
                            val a = abs(norm)
                            if (a > maxPeak) maxPeak = a
                            sumSquares += norm * norm
                            sampleCount++
                        }
                    }
                    codec.releaseOutputBuffer(outIdx, false)
                    if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) break
                }
            }

            if (cancelRgFlag.get() || sampleCount == 0L) return hashMapOf("ok" to false)
            val rms = sqrt(sumSquares / sampleCount.toDouble()).coerceAtLeast(1e-6)
            val rmsDb = 20.0 * log10(rms)
            val trackGainDb = (-18.0 - rmsDb).coerceIn(-18.0, 18.0)
            hashMapOf(
                "ok" to true,
                "trackGainDb" to trackGainDb,
                "trackPeak" to maxPeak.coerceIn(0.01, 1.5)
            )
        } catch (_: Throwable) {
            hashMapOf("ok" to false)
        } finally {
            try { codec?.stop(); codec?.release() } catch (_: Throwable) {}
            try { extractor.release() } catch (_: Throwable) {}
        }
    }

    private fun extractWaveformInternal(path: String, uriStr: String, bars: Int): List<Double> {
        val out = MutableList(bars) { 0.18 }
        val extractor = MediaExtractor()
        return try {
            if (path.isNotBlank() && File(path).exists()) {
                extractor.setDataSource(path)
            } else if (uriStr.isNotBlank()) {
                extractor.setDataSource(activity, Uri.parse(uriStr), null)
            } else {
                return emptyList()
            }
            var audioTrack = -1
            var durationUs = 0L
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                val mime = f.getString(MediaFormat.KEY_MIME) ?: ""
                if (mime.startsWith("audio/")) {
                    audioTrack = i
                    durationUs = if (f.containsKey(MediaFormat.KEY_DURATION)) f.getLong(MediaFormat.KEY_DURATION) else 0L
                    break
                }
            }
            if (audioTrack < 0 || durationUs <= 0L) return out
            extractor.selectTrack(audioTrack)
            val stepUs = max(1L, durationUs / bars)
            val buf = java.nio.ByteBuffer.allocate(2048)
            for (b in 0 until bars) {
                extractor.seekTo(b * stepUs, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
                buf.clear()
                val n = extractor.readSampleData(buf, 0)
                if (n > 0) {
                    var sum = 0
                    for (k in 0 until minOf(n, 256)) {
                        sum += abs(buf.get(k).toInt())
                    }
                    out[b] = ((sum / max(1, minOf(n, 256))) / 128.0).coerceIn(0.08, 1.0)
                }
            }
            out
        } catch (_: Throwable) {
            emptyList()
        } finally {
            try { extractor.release() } catch (_: Throwable) {}
        }
    }

    // ------------------------------------------------------------------
    // Headphone / Bluetooth route monitoring (auto-pause on unplug)
    // ------------------------------------------------------------------
    private var routeCallback: AudioDeviceCallback? = null
    private var noisyReceiver: BroadcastReceiver? = null
    private var lastRouteKey: String = ""

    // MediaStore change observer (drives automatic library re-scan in Dart).
    private var mediaObserver: ContentObserver? = null
    private val mediaChangedRunnable = Runnable {
        emitEvent(hashMapOf("event" to "mediaStoreChanged"))
    }

    // Phone volume watcher: only REPORTS the level to Dart, which may show a gentle guide.
    // It never changes the volume.
    private var volumeObserver: ContentObserver? = null

    private fun currentVolumeMap(): HashMap<String, Any> {
        val am = activity.applicationContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val max = am?.getStreamMaxVolume(AudioManager.STREAM_MUSIC) ?: 15
        val cur = am?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: 0
        return hashMapOf("index" to cur, "max" to max)
    }

    private fun startVolumeObserver() {
        if (volumeObserver != null) return
        val obs = object : ContentObserver(mainHandler) {
            override fun onChange(selfChange: Boolean) {
                val m = currentVolumeMap()
                emitEvent(hashMapOf("event" to "volumeChanged", "index" to m["index"], "max" to m["max"]))
            }
        }
        try {
            activity.contentResolver.registerContentObserver(Settings.System.CONTENT_URI, true, obs)
            volumeObserver = obs
        } catch (_: Throwable) {
            volumeObserver = null
        }
    }

    private fun stopVolumeObserver() {
        val obs = volumeObserver ?: return
        try {
            activity.contentResolver.unregisterContentObserver(obs)
        } catch (_: Throwable) {
        }
        volumeObserver = null
    }

    private fun startMediaObserver() {
        if (mediaObserver != null) return
        val obs = object : ContentObserver(mainHandler) {
            override fun onChange(selfChange: Boolean) {
                // Debounce bursts (a download/scan fires many notifications).
                mainHandler.removeCallbacks(mediaChangedRunnable)
                mainHandler.postDelayed(mediaChangedRunnable, 2500L)
            }
        }
        try {
            activity.contentResolver.registerContentObserver(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, true, obs
            )
            mediaObserver = obs
        } catch (_: Throwable) {
            mediaObserver = null
        }
    }

    private fun stopMediaObserver() {
        mainHandler.removeCallbacks(mediaChangedRunnable)
        val obs = mediaObserver
        if (obs != null) {
            try {
                activity.contentResolver.unregisterContentObserver(obs)
            } catch (_: Throwable) {
            }
        }
        mediaObserver = null
    }

    fun startRouteMonitoring() {
        startMediaObserver()
        startVolumeObserver()
        val ctx = activity.applicationContext
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        lastRouteKey = (detectAudioRoute()["deviceKey"] as? String) ?: "speaker"

        // 1) The instant wired/Bluetooth output is lost, Android broadcasts this.
        if (noisyReceiver == null) {
            noisyReceiver = object : BroadcastReceiver() {
                override fun onReceive(c: Context?, intent: Intent?) {
                    if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
                        emitEvent(hashMapOf("event" to "audioBecomingNoisy"))
                    }
                }
            }
            try {
                val r = noisyReceiver
                if (r != null) {
                    ctx.registerReceiver(r, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY))
                }
            } catch (_: Throwable) {
                noisyReceiver = null
            }
        }

        // 2) Device connect / disconnect (also drives per-device EQ profiles).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && routeCallback == null) {
            val cb = object : AudioDeviceCallback() {
                override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>?) {
                    publishRouteIfChanged()
                }

                override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>?) {
                    publishRouteIfChanged()
                }
            }
            try {
                am.registerAudioDeviceCallback(cb, mainHandler)
                routeCallback = cb
            } catch (_: Throwable) {
                routeCallback = null
            }
        }
    }

    fun stopRouteMonitoring() {
        stopMediaObserver()
        stopVolumeObserver()
        val ctx = activity.applicationContext
        try {
            val r = noisyReceiver
            if (r != null) ctx.unregisterReceiver(r)
        } catch (_: Throwable) {
        }
        noisyReceiver = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val am = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                val cb = routeCallback
                if (cb != null) am?.unregisterAudioDeviceCallback(cb)
            } catch (_: Throwable) {
            }
        }
        routeCallback = null
    }

    private fun publishRouteIfChanged() {
        val route = detectAudioRoute()
        val key = (route["deviceKey"] as? String) ?: "speaker"
        if (key == lastRouteKey) return
        lastRouteKey = key
        val type = (route["routeType"] as? String) ?: "speaker"
        emitEvent(
            hashMapOf(
                "event" to "audioRouteChanged",
                "routeType" to type,
                "deviceKey" to key,
                "deviceLabel" to (route["deviceLabel"] as? String ?: "Phone Speaker"),
                "connected" to (type != "speaker")
            )
        )
    }

    // ------------------------------------------------------------------
    // System equalizer
    // ------------------------------------------------------------------
    private fun openSystemEqualizerInternal(sessionId: Int): Boolean {
        return try {
            val intent = Intent(AudioEffect.ACTION_DISPLAY_AUDIO_EFFECT_CONTROL_PANEL).apply {
                putExtra(AudioEffect.EXTRA_PACKAGE_NAME, activity.packageName)
                putExtra(AudioEffect.EXTRA_AUDIO_SESSION, if (sessionId > 0) sessionId else 0)
                putExtra(AudioEffect.EXTRA_CONTENT_TYPE, AudioEffect.CONTENT_TYPE_MUSIC)
            }
            if (intent.resolveActivity(activity.packageManager) != null) {
                activity.startActivityForResult(intent, 9405)
                true
            } else {
                false
            }
        } catch (_: Throwable) {
            false
        }
    }

    // ------------------------------------------------------------------
    // Playlist file import / export through the system file picker (SAF)
    // ------------------------------------------------------------------
    private fun startTextPicker(types: List<String>, result: MethodChannel.Result) {
        if (pendingTextResult != null) {
            result.success(hashMapOf("ok" to false, "error" to "Another file request is open"))
            return
        }
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                // Playlist files have inconsistent MIME types across file managers,
                // so ask for everything and filter by extension in Dart.
                type = "*/*"
                if (types.size > 1 || types.firstOrNull() != "*/*") {
                    putExtra(Intent.EXTRA_MIME_TYPES, (types + "application/octet-stream" + "text/plain").toTypedArray())
                }
            }
            pendingTextResult = result
            activity.startActivityForResult(intent, REQ_PICK_TEXT)
        } catch (t: Throwable) {
            pendingTextResult = null
            result.success(hashMapOf("ok" to false, "error" to (t.message ?: "Picker failed")))
        }
    }

    private fun startTextSaver(fileName: String, text: String, mime: String, result: MethodChannel.Result) {
        if (pendingTextResult != null) {
            result.success(hashMapOf("ok" to false, "error" to "Another file request is open"))
            return
        }
        try {
            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = mime
                putExtra(Intent.EXTRA_TITLE, fileName)
            }
            pendingSaveText = text
            pendingTextResult = result
            activity.startActivityForResult(intent, REQ_SAVE_TEXT)
        } catch (t: Throwable) {
            pendingTextResult = null
            pendingSaveText = ""
            result.success(hashMapOf("ok" to false, "error" to (t.message ?: "Save dialog failed")))
        }
    }

    private fun displayNameOf(uri: Uri): String {
        return try {
            activity.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { c -> if (c.moveToFirst()) c.getString(0) else null }
                ?: (uri.lastPathSegment ?: "file")
        } catch (_: Throwable) {
            uri.lastPathSegment ?: "file"
        }
    }

    private fun readTextFromUri(uri: Uri): Map<String, Any?> {
        return try {
            val name = displayNameOf(uri)
            val bytes = activity.contentResolver.openInputStream(uri)?.use { ins ->
                val bos = ByteArrayOutputStream()
                val buf = ByteArray(16 * 1024)
                while (true) {
                    val n = ins.read(buf)
                    if (n <= 0) break
                    bos.write(buf, 0, n)
                    if (bos.size() > MAX_TEXT_BYTES) {
                        return hashMapOf("ok" to false, "error" to "File is larger than 2 MB")
                    }
                }
                bos.toByteArray()
            } ?: return hashMapOf("ok" to false, "error" to "Could not open file")
            // UTF-8 (with BOM stripped). Old playlists in Latin-1 still decode without crashing.
            var text = String(bytes, Charsets.UTF_8)
            if (text.startsWith("\uFEFF")) text = text.substring(1)
            hashMapOf("ok" to true, "name" to name, "text" to text)
        } catch (t: Throwable) {
            hashMapOf("ok" to false, "error" to (t.message ?: "Read failed"))
        }
    }

    private fun writeTextToUri(uri: Uri, text: String): Map<String, Any?> {
        return try {
            activity.contentResolver.openOutputStream(uri, "wt")?.use { os ->
                os.write(text.toByteArray(Charsets.UTF_8))
                os.flush()
            } ?: return hashMapOf("ok" to false, "error" to "Could not open destination")
            hashMapOf("ok" to true, "name" to displayNameOf(uri))
        } catch (t: Throwable) {
            hashMapOf("ok" to false, "error" to (t.message ?: "Write failed"))
        }
    }

    private fun detectAudioRoute(): Map<String, Any?> {
        val am = activity.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            ?: return hashMapOf("routeType" to "speaker", "deviceKey" to "speaker", "deviceLabel" to "Phone Speaker")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val devices = am.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
            for (d in devices) {
                if (d.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP || d.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO) {
                    val label = d.productName?.toString()?.takeIf { it.isNotBlank() } ?: "Bluetooth Audio"
                    val addr = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) d.address else label
                    return hashMapOf(
                        "routeType" to "bluetooth",
                        "deviceKey" to "bt_${addr.ifBlank { label }}",
                        "deviceLabel" to label
                    )
                }
            }
            for (d in devices) {
                if (d.type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                    d.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES ||
                    d.type == AudioDeviceInfo.TYPE_USB_HEADSET
                ) {
                    return hashMapOf(
                        "routeType" to "wiredHeadset",
                        "deviceKey" to "wired_headset",
                        "deviceLabel" to (d.productName?.toString()?.takeIf { it.isNotBlank() } ?: "Wired Headphones")
                    )
                }
            }
        }
        return hashMapOf(
            "routeType" to "speaker",
            "deviceKey" to "speaker",
            "deviceLabel" to "Phone Speaker"
        )
    }

    private fun checkPlatformEffectsAvailable(): Boolean {
        return try {
            val testEq = Equalizer(0, 0)
            val ok = testEq.numberOfBands > 0
            testEq.release()
            ok
        } catch (_: Throwable) {
            false
        }
    }

    private fun applyPlatformEffects(
        sessionId: Int,
        bands: List<Double>,
        bass: Int,
        virt: Int,
        boost: Int
    ): Boolean {
        if (sessionId <= 0) return false
        return try {
            if (eqSessionId != sessionId) {
                platformEq?.release()
                platformBass?.release()
                platformVirt?.release()
                platformLoudness?.release()
                eqSessionId = sessionId
                platformEq = Equalizer(0, sessionId).apply { enabled = true }
                platformBass = BassBoost(0, sessionId).apply { enabled = true }
                platformVirt = Virtualizer(0, sessionId).apply { enabled = true }
                platformLoudness = LoudnessEnhancer(sessionId).apply { enabled = true }
            }
            platformEq?.let { eq ->
                val n = minOf(eq.numberOfBands.toInt(), bands.size)
                val range = eq.bandLevelRange
                for (i in 0 until n) {
                    val millibels = (bands[i] * 100.0).toInt().coerceIn(range[0].toInt(), range[1].toInt())
                    eq.setBandLevel(i.toShort(), millibels.toShort())
                }
            }
            platformBass?.setStrength((bass * 10).coerceIn(0, 1000).toShort())
            platformVirt?.setStrength((virt * 10).coerceIn(0, 1000).toShort())
            val gainMb = ((boost - 100) * 15).coerceIn(0, 1500)
            platformLoudness?.setTargetGain(gainMb)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun ensurePlaybackServiceRunning(title: String) {
        if (PlaybackService.instance != null) return
        val intent = Intent(activity, PlaybackService::class.java).apply {
            putExtra("title", title)
            putExtra("musicMode", true)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            activity.startForegroundService(intent)
        } else {
            activity.startService(intent)
        }
    }

    private fun createShortcutInternal(id: String, label: String): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val sm = activity.getSystemService(ShortcutManager::class.java) ?: return false
            if (!sm.isRequestPinShortcutSupported) return false
            val launch = activity.packageManager.getLaunchIntentForPackage(activity.packageName)
                ?: return false
            val info = ShortcutInfo.Builder(activity, id)
                .setShortLabel(label)
                .setIcon(Icon.createWithResource(activity, android.R.drawable.ic_media_play))
                .setIntent(launch)
                .build()
            return sm.requestPinShortcut(info, null)
        }
        return false
    }

    private fun updateWidgets(
        title: String,
        artist: String,
        playing: Boolean,
        isFav: Boolean,
        bgColor: Int,
        alpha: Int
    ) {
        val prefs = activity.getSharedPreferences("zeb_music_widget", Context.MODE_PRIVATE)
        prefs.edit()
            .putString("title", title)
            .putString("artist", artist)
            .putBoolean("playing", playing)
            .putBoolean("isFavorite", isFav)
            .putInt("bgColor", bgColor)
            .putInt("alpha", alpha)
            .apply()

        MusicWidgetBase.refreshAll(activity)
    }

    /** Stores a small (<=256px) copy of the current artwork for the widgets. */
    private fun saveWidgetArtwork(artworkPath: String) {
        val prefs = activity.getSharedPreferences("zeb_music_widget", Context.MODE_PRIVATE)
        val target = File(activity.filesDir, "zeb_widget_art.png")
        try {
            if (artworkPath.isBlank() || !File(artworkPath).exists()) {
                target.delete()
                prefs.edit().putBoolean("hasArt", false).putString("artSrc", "").apply()
                return
            }
            if (prefs.getString("artSrc", "") == artworkPath && target.exists()) return
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(artworkPath, bounds)
            var sample = 1
            while (bounds.outWidth / sample > 512 || bounds.outHeight / sample > 512) sample *= 2
            val opts = BitmapFactory.Options().apply { inSampleSize = sample }
            val bmp = BitmapFactory.decodeFile(artworkPath, opts)
            if (bmp == null) {
                prefs.edit().putBoolean("hasArt", false).apply()
                return
            }
            FileOutputStream(target).use { bmp.compress(Bitmap.CompressFormat.PNG, 90, it) }
            bmp.recycle()
            prefs.edit().putBoolean("hasArt", true).putString("artSrc", artworkPath).apply()
        } catch (_: Throwable) {
            prefs.edit().putBoolean("hasArt", false).apply()
        }
    }

    private fun scheduleWakeAlarmInternal(epochMs: Long, queueId: String, enabled: Boolean): Boolean {
        val am = activity.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        val intent = Intent(activity, PlaybackService::class.java).apply {
            putExtra("title", "Wake to Music")
            putExtra("musicMode", true)
            putExtra("wakeQueueId", queueId)
        }
        val pi = PendingIntent.getService(
            activity,
            9455,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        if (!enabled) {
            am.cancel(pi)
            return true
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
            return false
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epochMs, pi)
        } else {
            am.setExact(AlarmManager.RTC_WAKEUP, epochMs, pi)
        }
        return true
    }

    /**
     * Decodes a window of PCM samples via MediaExtractor + MediaCodec and computes:
     * - Crest factor DR (20 * log10(peak / rms))
     * - Frame-onset RMS energy autocorrelation BPM estimate (70..175 BPM)
     * - Goertzel bass (80Hz) vs brightness (6kHz) vs mid (1kHz) energy balance -> moodLabel
     */
    private fun analyzeAudioDnaInternal(path: String, uriStr: String): Map<String, Any?> {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        return try {
            if (path.isNotBlank() && File(path).exists()) {
                extractor.setDataSource(path)
            } else if (uriStr.isNotBlank()) {
                extractor.setDataSource(activity, Uri.parse(uriStr), null)
            } else {
                return hashMapOf("ok" to false)
            }

            var audioTrack = -1
            var format: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                val mime = f.getString(MediaFormat.KEY_MIME) ?: ""
                if (mime.startsWith("audio/")) {
                    audioTrack = i
                    format = f
                    break
                }
            }
            if (audioTrack < 0 || format == null) return hashMapOf("ok" to false)

            extractor.selectTrack(audioTrack)
            val mime = format.getString(MediaFormat.KEY_MIME) ?: return hashMapOf("ok" to false)
            val durationUs = if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) else 0L
            if (durationUs > 20_000_000L) {
                // Seek ~25% into track to avoid silent intro bias
                extractor.seekTo(durationUs / 4, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
            }

            var sampleRate = if (format.containsKey(MediaFormat.KEY_SAMPLE_RATE)) format.getInteger(MediaFormat.KEY_SAMPLE_RATE) else 44100
            var channels = if (format.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) format.getInteger(MediaFormat.KEY_CHANNEL_COUNT) else 2

            codec = MediaCodec.createDecoderByType(mime)
            codec.configure(format, null, null, 0)
            codec.start()

            // Collect mono samples (~10 seconds cap to keep analysis sub-second on mobile)
            val maxSamples = sampleRate * 10
            val mono = DoubleArray(maxSamples)
            var collected = 0
            var maxPeak = 0.0
            var sumSq = 0.0
            var sawEos = false
            val info = MediaCodec.BufferInfo()
            var chAccum = 0.0
            var chPos = 0

            while (!sawEos && collected < maxSamples) {
                val inIdx = codec.dequeueInputBuffer(5000L)
                if (inIdx >= 0) {
                    val inBuf = codec.getInputBuffer(inIdx)!!
                    val read = extractor.readSampleData(inBuf, 0)
                    if (read < 0) {
                        codec.queueInputBuffer(inIdx, 0, 0, 0L, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        sawEos = true
                    } else {
                        codec.queueInputBuffer(inIdx, 0, read, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
                val outIdx = codec.dequeueOutputBuffer(info, 5000L)
                if (outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val outFmt = codec.outputFormat
                    if (outFmt.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                        sampleRate = outFmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    }
                    if (outFmt.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                        channels = outFmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    }
                } else if (outIdx >= 0) {
                    val outBuf = codec.getOutputBuffer(outIdx)
                    if (outBuf != null && info.size > 0) {
                        outBuf.position(info.offset)
                        outBuf.limit(info.offset + info.size)
                        val shorts = outBuf.order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
                        val chCount = max(1, channels)
                        while (shorts.hasRemaining() && collected < maxSamples) {
                            val s = shorts.get() / 32768.0
                            val a = abs(s)
                            if (a > maxPeak) maxPeak = a
                            chAccum += s
                            chPos++
                            if (chPos >= chCount) {
                                val m = chAccum / chCount
                                mono[collected++] = m
                                sumSq += m * m
                                chAccum = 0.0
                                chPos = 0
                            }
                        }
                    }
                    codec.releaseOutputBuffer(outIdx, false)
                    if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) break
                }
            }

            if (collected < 2048) return hashMapOf("ok" to false)

            val rms = sqrt(sumSq / collected.toDouble()).coerceAtLeast(1e-6)
            val drDb = (20.0 * log10(maxPeak.coerceAtLeast(rms) / rms)).coerceIn(1.0, 26.0)
            val energyPct = ((rms / 0.35) * 100.0).roundToInt().coerceIn(8, 100)

            // Spectral energy via Goertzel DFT on mid chunk
            val blockLen = minOf(4096, collected)
            val startIdx = (collected - blockLen) / 2
            val pLow = goertzelPower(mono, startIdx, blockLen, 85.0, sampleRate)
            val pMid = goertzelPower(mono, startIdx, blockLen, 1000.0, sampleRate)
            val pHigh = goertzelPower(mono, startIdx, blockLen, 6000.0, sampleRate)
            val totalSpec = (pLow + pMid + pHigh).coerceAtLeast(1e-9)
            val bassPct = ((pLow / totalSpec) * 140.0).roundToInt().coerceIn(5, 100)
            val brightPct = ((pHigh / totalSpec) * 220.0).roundToInt().coerceIn(5, 100)

            // Frame energy onset autocorrelation BPM estimate (40ms frames = 25 Hz rate)
            val hop = max(1, sampleRate / 25)
            val frameCount = collected / hop
            var estBpm = 112
            if (frameCount > 40) {
                val env = DoubleArray(frameCount)
                for (f in 0 until frameCount) {
                    var e = 0.0
                    val base = f * hop
                    for (k in 0 until hop) {
                        val v = mono[base + k]
                        e += v * v
                    }
                    env[f] = sqrt(e / hop)
                }
                val onset = DoubleArray(frameCount)
                for (f in 1 until frameCount) {
                    onset[f] = max(0.0, env[f] - env[f - 1])
                }
                val minLag = max(4, (25.0 * 60.0 / 172.0).roundToInt())
                val maxLag = minOf(frameCount / 2, (25.0 * 60.0 / 70.0).roundToInt())
                var bestLag = minLag
                var bestCorr = -1.0
                for (lag in minLag..maxLag) {
                    var corr = 0.0
                    for (i in 0 until (frameCount - lag)) {
                        corr += onset[i] * onset[i + lag]
                    }
                    if (corr > bestCorr) {
                        bestCorr = corr
                        bestLag = lag
                    }
                }
                estBpm = ((25.0 * 60.0) / bestLag.toDouble()).roundToInt().coerceIn(68, 176)
            }

            val moodLabel = when {
                energyPct >= 72 && estBpm >= 122 -> "High-Energy Club"
                bassPct >= 62 && energyPct >= 50 -> "Deep Bass Groove"
                drDb >= 13.0 && energyPct < 52 -> "Dynamic Acoustic / Audiophile"
                brightPct >= 55 && energyPct >= 55 -> "Crisp Bright Drive"
                energyPct < 38 -> "Chill Late-Night"
                else -> "Balanced Flow"
            }

            hashMapOf(
                "ok" to true,
                "estimatedBpm" to estBpm,
                "dynamicRangeDb" to ((drDb * 10.0).roundToInt() / 10.0),
                "energyPercent" to energyPct,
                "bassWeightPercent" to bassPct,
                "brightnessPercent" to brightPct,
                "moodLabel" to moodLabel
            )
        } catch (_: Throwable) {
            hashMapOf("ok" to false)
        } finally {
            try { codec?.stop(); codec?.release() } catch (_: Throwable) {}
            try { extractor.release() } catch (_: Throwable) {}
        }
    }

    /**
     * Spectral Cutoff Heuristic using Goertzel single-frequency DFT bins at 1 kHz, 16 kHz, 19 kHz.
     * Helps detect upsampled MP3->FLAC transcodes that exhibit a brick-wall shelf below 16–19 kHz.
     */
    private fun verifyAudioSpectrumInternal(path: String, uriStr: String): Map<String, Any?> {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        return try {
            if (path.isNotBlank() && File(path).exists()) {
                extractor.setDataSource(path)
            } else if (uriStr.isNotBlank()) {
                extractor.setDataSource(activity, Uri.parse(uriStr), null)
            } else {
                return hashMapOf("ok" to false)
            }

            var audioTrack = -1
            var format: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                val mime = f.getString(MediaFormat.KEY_MIME) ?: ""
                if (mime.startsWith("audio/")) {
                    audioTrack = i
                    format = f
                    break
                }
            }
            if (audioTrack < 0 || format == null) return hashMapOf("ok" to false)

            extractor.selectTrack(audioTrack)
            val mime = format.getString(MediaFormat.KEY_MIME) ?: return hashMapOf("ok" to false)
            val durationUs = if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) else 0L
            if (durationUs > 15_000_000L) {
                extractor.seekTo(durationUs / 3, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
            }
            var sampleRate = if (format.containsKey(MediaFormat.KEY_SAMPLE_RATE)) format.getInteger(MediaFormat.KEY_SAMPLE_RATE) else 44100
            var channels = if (format.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) format.getInteger(MediaFormat.KEY_CHANNEL_COUNT) else 2

            codec = MediaCodec.createDecoderByType(mime)
            codec.configure(format, null, null, 0)
            codec.start()

            val targetSamples = 32768
            val mono = DoubleArray(targetSamples)
            var collected = 0
            var sawEos = false
            val info = MediaCodec.BufferInfo()
            var chAccum = 0.0
            var chPos = 0

            while (!sawEos && collected < targetSamples) {
                val inIdx = codec.dequeueInputBuffer(5000L)
                if (inIdx >= 0) {
                    val inBuf = codec.getInputBuffer(inIdx)!!
                    val read = extractor.readSampleData(inBuf, 0)
                    if (read < 0) {
                        codec.queueInputBuffer(inIdx, 0, 0, 0L, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        sawEos = true
                    } else {
                        codec.queueInputBuffer(inIdx, 0, read, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
                val outIdx = codec.dequeueOutputBuffer(info, 5000L)
                if (outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val outFmt = codec.outputFormat
                    if (outFmt.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                        sampleRate = outFmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    }
                    if (outFmt.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                        channels = outFmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    }
                } else if (outIdx >= 0) {
                    val outBuf = codec.getOutputBuffer(outIdx)
                    if (outBuf != null && info.size > 0) {
                        outBuf.position(info.offset)
                        outBuf.limit(info.offset + info.size)
                        val shorts = outBuf.order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
                        val chCount = max(1, channels)
                        while (shorts.hasRemaining() && collected < targetSamples) {
                            chAccum += shorts.get() / 32768.0
                            chPos++
                            if (chPos >= chCount) {
                                mono[collected++] = chAccum / chCount
                                chAccum = 0.0
                                chPos = 0
                            }
                        }
                    }
                    codec.releaseOutputBuffer(outIdx, false)
                    if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) break
                }
            }

            if (collected < 4096) return hashMapOf("ok" to false)

            val refMid = goertzelPower(mono, 0, collected, 1000.0, sampleRate).coerceAtLeast(1e-12)
            val p16k = if (sampleRate > 34000) goertzelPower(mono, 0, collected, 16000.0, sampleRate) else 0.0
            val p19k = if (sampleRate > 40000) goertzelPower(mono, 0, collected, 19000.0, sampleRate) else 0.0

            val ratio16 = sqrt(p16k / refMid).coerceIn(0.0, 2.0)
            val ratio19 = sqrt(p19k / refMid).coerceIn(0.0, 2.0)
            val possibleTranscode = ratio16 < 0.008 && ratio19 < 0.003

            val verdict = when {
                sampleRate < 40000 -> "Low sample rate (${sampleRate} Hz)"
                ratio19 >= 0.012 -> "Full high-frequency extension (>19 kHz energy present)"
                ratio16 >= 0.01 -> "Moderate extension (cutoff near 18–19 kHz)"
                else -> "Heuristic warning: steep shelf below 16 kHz (possible lossy transcode)"
            }

            hashMapOf(
                "ok" to true,
                "ratio16kHz" to ((ratio16 * 1000.0).roundToInt() / 1000.0),
                "ratio19kHz" to ((ratio19 * 1000.0).roundToInt() / 1000.0),
                "sampleRateHz" to sampleRate,
                "verdict" to verdict,
                "possibleTranscode" to possibleTranscode
            )
        } catch (_: Throwable) {
            hashMapOf("ok" to false)
        } finally {
            try { codec?.stop(); codec?.release() } catch (_: Throwable) {}
            try { extractor.release() } catch (_: Throwable) {}
        }
    }

    private fun goertzelPower(
        samples: DoubleArray,
        offset: Int,
        length: Int,
        targetHz: Double,
        sampleRate: Int
    ): Double {
        if (length <= 0 || sampleRate <= 0 || targetHz >= sampleRate / 2.0) return 0.0
        val omega = (2.0 * PI * targetHz) / sampleRate.toDouble()
        val coeff = 2.0 * cos(omega)
        var q0: Double
        var q1 = 0.0
        var q2 = 0.0
        val end = minOf(samples.size, offset + length)
        for (i in offset until end) {
            q0 = coeff * q1 - q2 + samples[i]
            q2 = q1
            q1 = q0
        }
        return max(0.0, q1 * q1 + q2 * q2 - q1 * q2 * coeff) / (length.toDouble() * length.toDouble())
    }
}
