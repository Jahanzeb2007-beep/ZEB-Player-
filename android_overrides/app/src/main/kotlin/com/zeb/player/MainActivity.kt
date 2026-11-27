package com.zeb.player

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.view.Surface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry

class MainActivity : FlutterActivity() {
    private var pendingVideos: MethodChannel.Result? = null
    private var pendingSubtitle: MethodChannel.Result? = null
    private var player: MediaPlayer? = null
    private var texture: TextureRegistry.SurfaceTextureEntry? = null
    private var surface: Surface? = null
    private var ready = false
    private var error = false

    private val permission
        get() = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_VIDEO
        else Manifest.permission.READ_EXTERNAL_STORAGE

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val messenger = engine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "zeb/media").setMethodCallHandler { call, result ->
            when (call.method) {
                "videos" ->
                    if (Build.VERSION.SDK_INT < 23 || checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) {
                        result.success(videos())
                    } else {
                        pendingVideos = result
                        requestPermissions(arrayOf(permission), 1)
                    }
                "pickSubtitle" -> {
                    pendingSubtitle = result
                    startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"), 2)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, "zeb/system_player").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "create" -> {
                        releasePlayer()
                        val entry = engine.renderer.createSurfaceTexture()
                        texture = entry
                        surface = Surface(entry.surfaceTexture())
                        player = MediaPlayer().apply {
                            setDataSource(this@MainActivity, Uri.parse(call.argument<String>("uri")))
                            setSurface(surface)
                            setOnVideoSizeChangedListener { _, w, h ->
                                if (w > 0 && h > 0) entry.surfaceTexture().setDefaultBufferSize(w, h)
                            }
                            setOnPreparedListener { ready = true; it.start() }
                            setOnErrorListener { _, _, _ -> error = true; true }
                            prepareAsync()
                        }
                        result.success(entry.id().toInt())
                    }
                    "state" -> {
                        val p = if (ready && !error) player else null
                        val h = p?.videoHeight ?: 0
                        result.success(mapOf(
                            "ready" to ready, "error" to error,
                            "playing" to (p?.isPlaying ?: false),
                            "position" to (p?.currentPosition ?: 0),
                            "duration" to (p?.duration ?: 0),
                            "aspect" to if (p != null && h > 0) p.videoWidth.toDouble() / h else 16.0 / 9))
                    }
                    "play" -> { if (ready) player?.start(); result.success(null) }
                    "pause" -> { if (ready) player?.pause(); result.success(null) }
                    "seek" -> { if (ready) player?.seekTo(call.argument<Int>("ms") ?: 0); result.success(null) }
                    "dispose" -> { releasePlayer(); result.success(null) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("player", e.message, null)
            }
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

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, perms, grants)
        if (code != 1) return
        if (grants.firstOrNull() == PackageManager.PERMISSION_GRANTED) pendingVideos?.success(videos())
        else pendingVideos?.error("denied", "Permission denied", null)
        pendingVideos = null
    }

    override fun onActivityResult(code: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(code, resultCode, data)
        if (code != 2) return
        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        val text = try {
            uri?.let { u -> contentResolver.openInputStream(u)?.bufferedReader()?.use { it.readText() } }
        } catch (e: Exception) { null }
        pendingSubtitle?.success(text)
        pendingSubtitle = null
    }

    private fun releasePlayer() {
        player?.release(); player = null
        surface?.release(); surface = null
        texture?.release(); texture = null
        ready = false; error = false
    }
} 
