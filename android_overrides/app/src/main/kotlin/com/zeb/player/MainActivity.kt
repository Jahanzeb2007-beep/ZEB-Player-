package com.zeb.player

import android.Manifest
import android.app.Activity
import android.app.PictureInPictureParams
import android.content.ActivityNotFoundException
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings
import android.util.Rational
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.charset.CharacterCodingException
import java.nio.charset.CodingErrorAction
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private var pendingVideos: MethodChannel.Result? = null
    private var pendingSubtitle: MethodChannel.Result? = null
    private var pendingFolder: MethodChannel.Result? = null
    private var autoPip = false
    private var natives: NativeEngines? = null
    private var exporter: ClipExporter? = null
    private var remoteChannel: MethodChannel? = null

    private val mediaPermission
        get() = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_VIDEO
        else Manifest.permission.READ_EXTERNAL_STORAGE

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val m = engine.dartExecutor.binaryMessenger
        natives = NativeEngines(this, engine)
        exporter = ClipExporter(applicationContext)

        MethodChannel(m, "zeb/media").setMethodCallHandler { call, result -> media(call, result) }
        MethodChannel(m, "zeb/system").setMethodCallHandler { call, result -> system(call, result) }
        MethodChannel(m, "zeb/native_engine").setMethodCallHandler { call, result -> nativeEngine(call, result) }
        MethodChannel(m, "zeb/clips").setMethodCallHandler { call, result -> clips(call, result) }

        // Lets the notification's Play/Pause/Stop buttons reach the Dart player
        // screen while PlaybackService is running (see PlaybackService.onAction).
        remoteChannel = MethodChannel(m, "zeb/remote")
        PlaybackService.onAction = { action -> remoteChannel?.invokeMethod(action, null) }
    }

    override fun onDestroy() {
        PlaybackService.onAction = null
        natives?.release()
        super.onDestroy()
    }

    // ---------- library, subtitles, analysis ----------
    private fun media(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "videos" ->
                if (Build.VERSION.SDK_INT < 23 || checkSelfPermission(mediaPermission) == PackageManager.PERMISSION_GRANTED) {
                    result.success(videos())
                } else {
                    pendingVideos = result
                    requestPermissions(arrayOf(mediaPermission), 1)
                }
            "pickSubtitle" -> {
                pendingSubtitle = result
                startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"), 2)
            }
            "findSubtitle" -> {
                val path = call.argument<String>("path") ?: ""
                Thread {
                    val text = try { findSubtitle(path) } catch (e: Throwable) { null }
                    runOnUiThread { result.success(text) }
                }.start()
            }
            "analyze" -> {
                val uri = Uri.parse(call.argument<String>("uri"))
                val name = call.argument<String>("name") ?: ""
                Thread {
                    val map = try { Analyzer.analyze(applicationContext, uri, name) } catch (e: Throwable) { emptyMap() }
                    runOnUiThread { result.success(map) }
                }.start()
            }
            else -> result.notImplemented()
        }
    }

    private fun videos(): List<Map<String, String>> {
        val base = MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        val out = mutableListOf<Map<String, String>>()
        val cols = arrayOf(MediaStore.Video.Media._ID, MediaStore.Video.Media.DISPLAY_NAME, MediaStore.Video.Media.DATA)
        contentResolver.query(base, cols, null, null, "${MediaStore.Video.Media.DATE_ADDED} DESC")?.use {
            while (it.moveToNext()) out.add(mapOf(
                "uri" to ContentUris.withAppendedId(base, it.getLong(0)).toString(),
                "name" to (it.getString(1) ?: ""),
                "path" to (it.getString(2) ?: "")))
        }
        return out
    }

    /** Looks for movie.srt / .vtt / .ass / .ssa next to movie.mp4 (when Android lets us read it). */
    private fun findSubtitle(path: String): String? {
        if (path.isBlank()) return null
        val f = File(path)
        val dir = f.parentFile ?: return null
        val base = f.nameWithoutExtension
        val exts = listOf("srt", "vtt", "ass", "ssa")
        val hit = dir.listFiles()?.firstOrNull {
            it.isFile && it.canRead() && it.nameWithoutExtension.equals(base, true) && it.extension.lowercase() in exts
        } ?: return null
        return decode(hit.readBytes())
    }

    /** UTF-8 (with or without BOM), UTF-16, else Windows-1256 (common for old Urdu/Arabic subtitle files). */
    private fun decode(b: ByteArray): String {
        if (b.size >= 2 && b[0] == 0xFF.toByte() && b[1] == 0xFE.toByte()) return String(b, Charsets.UTF_16LE)
        if (b.size >= 2 && b[0] == 0xFE.toByte() && b[1] == 0xFF.toByte()) return String(b, Charsets.UTF_16BE)
        val dec = Charsets.UTF_8.newDecoder().onMalformedInput(CodingErrorAction.REPORT).onUnmappableCharacter(CodingErrorAction.REPORT)
        return try { dec.decode(ByteBuffer.wrap(b)).toString() } catch (e: CharacterCodingException) { String(b, charset("windows-1256")) }
    }

    // ---------- screen, sound, PiP, background ----------
    private fun system(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "sdk" -> result.success(Build.VERSION.SDK_INT)
                "totalRamMb" -> {
                    val am = getSystemService(ACTIVITY_SERVICE) as android.app.ActivityManager
                    val info = android.app.ActivityManager.MemoryInfo()
                    am.getMemoryInfo(info)
                    result.success((info.totalMem / (1024 * 1024)).toInt())
                }
                "getBrightness" -> {
                    val cur = window.attributes.screenBrightness
                    result.success(if (cur >= 0) cur.toDouble() else try {
                        Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS) / 255.0
                    } catch (e: Exception) { 0.5 })
                }
                "setBrightness" -> {
                    val lp = window.attributes
                    lp.screenBrightness = (call.argument<Double>("v") ?: 0.5).toFloat()
                    window.attributes = lp
                    result.success(null)
                }
                "getVolume" -> {
                    val am = getSystemService(AUDIO_SERVICE) as AudioManager
                    result.success(am.getStreamVolume(AudioManager.STREAM_MUSIC).toDouble() / am.getStreamMaxVolume(AudioManager.STREAM_MUSIC))
                }
                "setVolume" -> {
                    val am = getSystemService(AUDIO_SERVICE) as AudioManager
                    val v = call.argument<Double>("v") ?: 0.5
                    am.setStreamVolume(AudioManager.STREAM_MUSIC, (v * am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)).roundToInt(), 0)
                    result.success(null)
                }
                "keepOn" -> {
                    if (call.argument<Boolean>("on") == true) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    result.success(null)
                }
                "autoPip" -> { autoPip = call.argument<Boolean>("on") == true; result.success(null) }
                "pip" -> {
                    if (Build.VERSION.SDK_INT >= 26) {
                        val w = call.argument<Int>("w") ?: 16
                        val h = call.argument<Int>("h") ?: 9
                        enterPictureInPictureMode(PictureInPictureParams.Builder().setAspectRatio(Rational(w, h)).build())
                    }
                    result.success(null)
                }
                "bgStart" -> {
                    val i = Intent(this, PlaybackService::class.java).putExtra("title", call.argument<String>("title"))
                    if (Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
                    result.success(null)
                }
                "bgStop" -> { stopService(Intent(this, PlaybackService::class.java)); result.success(null) }
                "requestNotifications" -> {
                    if (Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("system", e.message, null)
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (autoPip && Build.VERSION.SDK_INT >= 26) {
            try { enterPictureInPictureMode(PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9)).build()) } catch (e: Exception) {}
        }
    }

    // ---------- Kotlin engines ----------
    private fun nativeEngine(call: MethodCall, result: MethodChannel.Result) {
        val n = natives ?: return result.error("engine", "not ready", null)
        try {
            when (call.method) {
                "available" -> result.success(n.available())
                "create" -> result.success(n.create(call.argument<String>("engine") ?: "system", call.argument<String>("uri") ?: ""))
                "state" -> result.success(n.state())
                "play" -> { n.play(); result.success(null) }
                "pause" -> { n.pause(); result.success(null) }
                "seek" -> { n.seek((call.argument<Number>("ms") ?: 0).toLong()); result.success(null) }
                "speed" -> { n.speed((call.argument<Double>("speed") ?: 1.0).toFloat()); result.success(null) }
                "dispose" -> { n.release(); result.success(null) }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("engine", e.message, null)
        }
    }

    // ---------- clips ----------
    private fun clips(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "pickFolder" -> {
                    pendingFolder = result
                    startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                            Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION), 3)
                }
                "exportStart" -> result.success(exporter!!.start(
                    Uri.parse(call.argument<String>("uri")),
                    (call.argument<Number>("startMs") ?: 0).toLong(),
                    (call.argument<Number>("endMs") ?: 0).toLong(),
                    call.argument<String>("name") ?: "zeb_clip",
                    call.argument<Boolean>("fill") ?: true,
                    Uri.parse(call.argument<String>("tree"))))
                "exportStatus" -> result.success(exporter!!.status(call.argument<String>("job") ?: ""))
                "share" -> {
                    val uri = Uri.parse(call.argument<String>("uri"))
                    val pkg = call.argument<String>("package")
                    val send = Intent(Intent.ACTION_SEND).setType("video/mp4")
                        .putExtra(Intent.EXTRA_STREAM, uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    try {
                        if (pkg != null) startActivity(send.setPackage(pkg)) else startActivity(Intent.createChooser(send, "Share clip"))
                        result.success(null)
                    } catch (e: ActivityNotFoundException) {
                        result.error("notfound", "App not installed", null)
                    }
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("clips", e.message, null)
        }
    }

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, perms, grants)
        if (code != 1) return
        if (grants.firstOrNull() == PackageManager.PERMISSION_GRANTED) pendingVideos?.success(videos())
        else pendingVideos?.error("denied", "Permission denied", null)
        pendingVideos = null
    }

    override fun onActivityResult(code: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(code, resultCode, data)
        when (code) {
            2 -> {
                val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
                val text = try { uri?.let { u -> contentResolver.openInputStream(u)?.use { decode(it.readBytes()) } } } catch (e: Exception) { null }
                pendingSubtitle?.success(text)
                pendingSubtitle = null
            }
            3 -> {
                val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
                if (uri != null) {
                    try {
                        contentResolver.takePersistableUriPermission(uri,
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                    } catch (e: Exception) {}
                }
                pendingFolder?.success(uri?.toString())
                pendingFolder = null
            }
        }
    }
}
