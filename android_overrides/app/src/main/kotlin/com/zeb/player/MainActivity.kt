package com.zeb.player

import android.Manifest
import android.app.Activity
import android.app.PictureInPictureParams
import android.content.ActivityNotFoundException
import android.content.ContentUris
import android.app.ActivityManager
import android.app.AlertDialog
import android.app.Dialog
import android.content.DialogInterface
import android.app.RecoverableSecurityException
import android.content.ContentValues
import android.os.Environment
import android.provider.MediaStore
import android.provider.DocumentsContract
import android.database.Cursor
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.CipherInputStream
import javax.crypto.CipherOutputStream
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec
import android.util.Base64
import java.util.UUID
import android.content.ComponentName
import android.content.Context
import android.content.ComponentCallbacks2
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.BatteryManager
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.hardware.fingerprint.FingerprintManager
import android.webkit.MimeTypeMap
import android.util.Rational
import android.util.Size
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import java.io.FileOutputStream
import java.io.ByteArrayOutputStream
import android.view.WindowManager
import android.view.OrientationEventListener
import android.content.pm.ActivityInfo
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
    private var pendingMediaPermission: MethodChannel.Result? = null
    private var pendingSafResult: MethodChannel.Result? = null
    private var pendingSafMode: String? = null
    private var pendingSafLocalPath: String? = null
    private var pendingVaultResult: MethodChannel.Result? = null
    private var pendingVaultFile: File? = null
    private var pendingVaultUri: Uri? = null
    private var pendingVaultMode: String? = null
    private var pendingVaultName: String? = null
    private var pendingVaultSize: Long = 0L
    private var pendingVaultHash: String? = null
    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingBiometricResult: MethodChannel.Result? = null
    private var biometricCancellation: CancellationSignal? = null
    private var legacyFingerprintDialog: Dialog? = null
    private var autoPip = false
    private var natives: NativeEngines? = null
    private var castNative: CastNative? = null
    private var castRemux: CastRemuxNative? = null
    private var castTranscode: CastTranscodeNative? = null
    private var smartSensors: SmartSensorsNative? = null
    private var smartCamera: SmartCameraNative? = null
    private var edgeColorNative: EdgeColorNative? = null
    private var lightNative: AmbientLightNative? = null
    private var remoteChannel: MethodChannel? = null
    private var systemChannel: MethodChannel? = null
    private var shareNative: ShareNative? = null
    private var orientationChannel: MethodChannel? = null
    private var appAutoRotateEnabled = false   // true while the sensor listener is running
    private var savedRequestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
    private var appOrientationListener: OrientationEventListener? = null
    // Player rotation rules (the player screen owns the orientation while a film is open):
    //  - before the screen button: upright (portrait) only, the phone turning sideways changes nothing;
    //  - after the screen button: big picture; the two landscape sides follow the phone by themselves,
    //    but turning the phone upright does NOT leave landscape (only the button does);
    //  - player lock pressed: nothing rotates at all.
    private var playerOrientationActive = false
    private var landscapeMode = false
    private var orientationLocked = false

    private val mediaPermission
        get() = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_VIDEO
        else Manifest.permission.READ_EXTERNAL_STORAGE

    // ---------- Picture-in-Picture buttons ----------
    // Layout comes from Settings > Player > More player options: seek | queue | play | none.
    private var pipLayout = "seek"
    private var pipPlaying = true
    private var pipStepSecs = 10
    private var pipHasPrev = false
    private var pipHasNext = false
    private var pipW = 16
    private var pipH = 9
    private var pipReceiver: android.content.BroadcastReceiver? = null
    private val pipActionName = "com.zeb.player.PIP_ACTION"

    @android.annotation.TargetApi(26)
    private fun pipButton(code: String, title: String, icon: Int, req: Int): android.app.RemoteAction {
        val i = Intent(pipActionName).setPackage(packageName).putExtra("code", code)
        val flags = android.app.PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= 23) android.app.PendingIntent.FLAG_IMMUTABLE else 0)
        val pi = android.app.PendingIntent.getBroadcast(this, req, i, flags)
        return android.app.RemoteAction(android.graphics.drawable.Icon.createWithResource(this, icon), title, title, pi)
    }

    @android.annotation.TargetApi(26)
    private fun buildPipParams(): PictureInPictureParams {
        val b = PictureInPictureParams.Builder().setAspectRatio(Rational(pipW, pipH))
        val acts = ArrayList<android.app.RemoteAction>()
        val play = pipButton(
            "toggle",
            if (pipPlaying) "Pause" else "Play",
            if (pipPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
            3
        )
        when (pipLayout) {
            "seek" -> {
                acts.add(pipButton("back", "Back", android.R.drawable.ic_media_rew, 1))
                acts.add(play)
                acts.add(pipButton("fwd", "Forward", android.R.drawable.ic_media_ff, 5))
            }
            "queue" -> {
                if (pipHasPrev) acts.add(pipButton("prev", "Previous", android.R.drawable.ic_media_previous, 2))
                acts.add(play)
                if (pipHasNext) acts.add(pipButton("next", "Next", android.R.drawable.ic_media_next, 4))
            }
            "play" -> acts.add(play)
            else -> {}
        }
        if (acts.isNotEmpty()) b.setActions(acts)
        return b.build()
    }

    private fun pipReadConfig(call: MethodCall) {
        pipLayout = call.argument<String>("layout") ?: pipLayout
        pipPlaying = call.argument<Boolean>("playing") ?: pipPlaying
        pipStepSecs = call.argument<Int>("step") ?: pipStepSecs
        pipHasPrev = call.argument<Boolean>("hasPrev") ?: pipHasPrev
        pipHasNext = call.argument<Boolean>("hasNext") ?: pipHasNext
    }

    private fun pipRegister() {
        if (pipReceiver != null) return
        val r = object : android.content.BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val code = intent?.getStringExtra("code") ?: return
                when (code) {
                    "toggle" -> remoteChannel?.invokeMethod("toggle", null)
                    "back" -> remoteChannel?.invokeMethod("pipSeek", -pipStepSecs)
                    "fwd" -> remoteChannel?.invokeMethod("pipSeek", pipStepSecs)
                    "prev" -> remoteChannel?.invokeMethod("pipQueue", -1)
                    "next" -> remoteChannel?.invokeMethod("pipQueue", 1)
                }
            }
        }
        pipReceiver = r
        try {
            val f = IntentFilter(pipActionName)
            if (Build.VERSION.SDK_INT >= 33) registerReceiver(r, f, Context.RECEIVER_NOT_EXPORTED)
            else registerReceiver(r, f)
        } catch (_: Throwable) { pipReceiver = null }
    }

    private fun pipUnregister() {
        val r = pipReceiver ?: return
        pipReceiver = null
        try { unregisterReceiver(r) } catch (_: Throwable) {}
    }

    @android.annotation.TargetApi(26)
    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: android.content.res.Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        if (isInPictureInPictureMode) pipRegister() else pipUnregister()
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val m = engine.dartExecutor.binaryMessenger
        natives = NativeEngines(this, engine)
        castNative = CastNative(this, engine)
        castRemux = CastRemuxNative(this, engine) // Cast v2: make a TV-friendly copy (container / audio to AAC)
        castTranscode = CastTranscodeNative(this, engine) // Cast v2: re-encode AV1 / 10-bit HEVC to H.264 for the TV
        MusicNative.register(engine, this) // ZEB Music: library scan, widgets, DSP, lock screen
        // Smart features: Sleep-Smart sensors, Noise-Adaptive microphone level, Mood-Sync Edge Glow
        // (EdgeColorNative: Android 10+ only). SmartCameraNative = front camera eye check (Sleep-Smart).
        edgeColorNative = EdgeColorNative(this)
        smartCamera = SmartCameraNative(this)
        smartSensors = SmartSensorsNative(this, engine, smartCamera, edgeColorNative)
        lightNative = AmbientLightNative(this, engine) // room light for the automatic Eye Comfort shades
        shareNative = ShareNative(this, m) // ZEB Share: fast phone-to-phone transfer (Wi-Fi Direct, file access)

        // ZEB Adaptive: fits the app to this phone (RAM, CPU, Android version, heat, battery, frame timing).
        // Guarded: if anything in it fails the app simply runs with its normal settings.
        try { com.zeb.player.adaptive.AdaptiveChannel.register(applicationContext, m, "zeb/adaptive") } catch (_: Throwable) {}

        MethodChannel(m, "zeb/media").setMethodCallHandler { call, result -> media(call, result) }
        systemChannel = MethodChannel(m, "zeb/system")
        systemChannel?.setMethodCallHandler { call, result -> system(call, result) }
        orientationChannel = MethodChannel(m, "zeb/orientation")
        orientationChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "portraitLock" -> {
                    beginPlayerOrientation()
                    landscapeMode = false
                    stopOrientationListener()
                    applyPlayerOrientation()
                    result.success(true)
                }
                "enterLandscape" -> {
                    // Big picture right now (works with Android Auto-rotate OFF too).
                    beginPlayerOrientation()
                    landscapeMode = true
                    applyPlayerOrientation()
                    startOrientationListener()
                    result.success(true)
                }
                "exitToPortrait" -> {
                    beginPlayerOrientation()
                    landscapeMode = false
                    stopOrientationListener()
                    applyPlayerOrientation()
                    result.success(null)
                }
                "setLocked" -> {
                    beginPlayerOrientation()
                    orientationLocked = call.argument<Boolean>("locked") == true
                    if (orientationLocked) stopOrientationListener() else startOrientationListener()
                    applyPlayerOrientation()
                    result.success(orientationLocked)
                }
                "setEnabled" -> {
                    // Old menu switch: on = same as the screen button, off = back to upright.
                    val enabled = call.argument<Boolean>("enabled") == true
                    beginPlayerOrientation()
                    landscapeMode = enabled
                    if (enabled) startOrientationListener() else stopOrientationListener()
                    applyPlayerOrientation()
                    result.success(landscapeMode)
                }
                "stop" -> {
                    endPlayerOrientation()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(m, "zeb/native_engine").setMethodCallHandler { call, result -> nativeEngine(call, result) }
        MethodChannel(m, "zeb/biometric").setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> result.success(isBiometricAvailable())
                "authenticate" -> authenticateBiometric(result)
                else -> result.notImplemented()
            }
        }

        // Lets the notification's Play/Pause/Stop buttons reach the Dart player
        // screen while PlaybackService is running (see PlaybackService.onAction).
        remoteChannel = MethodChannel(m, "zeb/remote")
        PlaybackService.onAction = { action -> remoteChannel?.invokeMethod(action, null) }
    }


    private fun beginPlayerOrientation() {
        if (playerOrientationActive) return
        savedRequestedOrientation = requestedOrientation
        playerOrientationActive = true
    }

    /** The player screen closed: hand the orientation back to Android exactly as it was. */
    private fun endPlayerOrientation() {
        stopOrientationListener()
        landscapeMode = false
        orientationLocked = false
        if (playerOrientationActive) {
            playerOrientationActive = false
            requestedOrientation = savedRequestedOrientation
        }
    }

    /** Sets the screen direction that matches the current player rules (see the state comment above). */
    private fun applyPlayerOrientation() {
        if (!playerOrientationActive) return
        requestedOrientation = when {
            orientationLocked -> ActivityInfo.SCREEN_ORIENTATION_LOCKED
            landscapeMode -> ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
            else -> ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        }
    }

    /**
     * App-owned landscape following. OrientationEventListener reads the physical sensor directly,
     * so the Android quick-settings "Auto-rotate" switch is not required. It only runs in big-picture
     * mode and never while locked. It only ever picks one of the two landscape sides: turning the phone
     * upright does not leave landscape (the screen button does that).
     */
    private fun startOrientationListener() {
        if (!landscapeMode || orientationLocked || appOrientationListener != null) return
        val listener = object : OrientationEventListener(this) {
            override fun onOrientationChanged(degrees: Int) {
                if (!landscapeMode || orientationLocked || degrees == ORIENTATION_UNKNOWN) return
                // A clear sideways position only (the dead zone stops flickering near upright).
                val target = when {
                    degrees in 60..120 -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE
                    degrees in 240..300 -> ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
                    else -> return
                }
                if (requestedOrientation != target) requestedOrientation = target
            }
        }
        if (listener.canDetectOrientation()) {
            appOrientationListener = listener
            appAutoRotateEnabled = true
            listener.enable()
        }
    }

    private fun stopOrientationListener() {
        appOrientationListener?.disable()
        appOrientationListener = null
        appAutoRotateEnabled = false
    }

    // Forward Android memory pressure to the existing Dart system channel.
    // These callbacks exist on API 21+, so the implementation is safe on Android 5.
    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        try { systemChannel?.invokeMethod("memoryPressure", level) } catch (_: Throwable) {}
    }

    override fun onLowMemory() {
        super.onLowMemory()
        try { systemChannel?.invokeMethod("memoryPressure", ComponentCallbacks2.TRIM_MEMORY_COMPLETE) } catch (_: Throwable) {}
    }

    override fun onPause() {
        cancelBiometricAuthentication()
        appOrientationListener?.disable()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (appAutoRotateEnabled) appOrientationListener?.enable()
    }

    override fun onStop() {
        cancelBiometricAuthentication()
        // Microphone / motion sensors never run while the app is in the background.
        try { smartSensors?.onPause() } catch (_: Throwable) {}
        try { smartCamera?.stop() } catch (_: Throwable) {}
        try { lightNative?.stop() } catch (_: Throwable) {}
        super.onStop()
    }

    override fun onDestroy() {
        try { shareNative?.dispose() } catch (_: Throwable) {}
        pipUnregister()
        cancelBiometricAuthentication()
        appOrientationListener?.disable()
        appOrientationListener = null
        PlaybackService.onAction = null
        natives?.release()
        castNative?.release()
        castRemux?.dispose()
        castRemux = null
        castTranscode?.dispose()
        castTranscode = null
        smartSensors?.release()
        smartSensors = null
        smartCamera?.release()
        smartCamera = null
        edgeColorNative?.release()
        edgeColorNative = null
        lightNative?.release()
        lightNative = null
        super.onDestroy()
    }

    // ---------- system biometric shortcut for the Vault PIN ----------
    private fun isBiometricAvailable(): Boolean {
        return try {
            when {
                Build.VERSION.SDK_INT < 23 -> false
                Build.VERSION.SDK_INT >= 29 -> {
                    val manager = getSystemService(BIOMETRIC_SERVICE) as? BiometricManager
                    manager?.canAuthenticate() == BiometricManager.BIOMETRIC_SUCCESS
                }
                else -> {
                    @Suppress("DEPRECATION")
                    val manager = getSystemService(FINGERPRINT_SERVICE) as? FingerprintManager
                    @Suppress("DEPRECATION")
                    manager != null && manager.isHardwareDetected && manager.hasEnrolledFingerprints()
                }
            }
        } catch (_: Throwable) {
            false
        }
    }

    private fun authenticateBiometric(result: MethodChannel.Result) {
        if (pendingBiometricResult != null) {
            result.success(false)
            return
        }
        if (!isBiometricAvailable()) {
            result.success(false)
            return
        }
        pendingBiometricResult = result
        try {
            if (Build.VERSION.SDK_INT >= 28) {
                authenticateWithBiometricPrompt()
            } else if (Build.VERSION.SDK_INT >= 23) {
                authenticateWithFingerprintManager()
            } else {
                finishBiometricAuthentication(false)
            }
        } catch (_: Throwable) {
            finishBiometricAuthentication(false)
        }
    }

    @android.annotation.TargetApi(28)
    private fun authenticateWithBiometricPrompt() {
        val executor = java.util.concurrent.Executor { command -> runOnUiThread(command) }
        val prompt = BiometricPrompt.Builder(this)
            .setTitle("Unlock Private Vault")
            .setDescription("Confirm your identity to continue.")
            .setNegativeButton(
                "Use PIN instead",
                executor,
                DialogInterface.OnClickListener { _, _ ->
                    finishBiometricAuthentication(false)
                }
            )
            .build()
        val cancellation = CancellationSignal()
        biometricCancellation = cancellation
        prompt.authenticate(
            cancellation,
            executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(
                    authenticationResult: BiometricPrompt.AuthenticationResult
                ) {
                    finishBiometricAuthentication(true)
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    finishBiometricAuthentication(false)
                }
            }
        )
    }

    @Suppress("DEPRECATION")
    private fun authenticateWithFingerprintManager() {
        val manager = getSystemService(FINGERPRINT_SERVICE) as? FingerprintManager
        if (manager == null || !manager.isHardwareDetected || !manager.hasEnrolledFingerprints()) {
            finishBiometricAuthentication(false)
            return
        }

        val dialog = AlertDialog.Builder(this)
            .setTitle("Unlock Private Vault")
            .setMessage("Touch the fingerprint sensor to continue.")
            .setNegativeButton("Use PIN instead") { _, _ ->
                finishBiometricAuthentication(false)
            }
            .create()
        legacyFingerprintDialog = dialog
        dialog.setOnCancelListener { finishBiometricAuthentication(false) }
        dialog.setOnDismissListener {
            if (pendingBiometricResult != null) finishBiometricAuthentication(false)
        }
        dialog.show()

        val cancellation = CancellationSignal()
        biometricCancellation = cancellation
        manager.authenticate(
            null,
            cancellation,
            0,
            object : FingerprintManager.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(
                    authenticationResult: FingerprintManager.AuthenticationResult
                ) {
                    finishBiometricAuthentication(true)
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    finishBiometricAuthentication(false)
                }

                override fun onAuthenticationFailed() {
                    // Keep the prompt open so the user can retry or choose PIN.
                }
            },
            Handler(Looper.getMainLooper())
        )
    }

    private fun finishBiometricAuthentication(success: Boolean) {
        val result = pendingBiometricResult ?: return
        pendingBiometricResult = null

        val cancellation = biometricCancellation
        biometricCancellation = null
        if (cancellation != null && !cancellation.isCanceled) {
            cancellation.cancel()
        }

        val dialog = legacyFingerprintDialog
        legacyFingerprintDialog = null
        if (dialog != null) {
            dialog.setOnCancelListener(null)
            dialog.setOnDismissListener(null)
            if (dialog.isShowing) dialog.dismiss()
        }

        result.success(success)
    }

    private fun cancelBiometricAuthentication() {
        if (pendingBiometricResult != null) {
            finishBiometricAuthentication(false)
        }
    }

    // ---------- library, subtitles, analysis ----------
    private fun media(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "videos" ->
                if (Build.VERSION.SDK_INT < 23 || checkSelfPermission(mediaPermission) == PackageManager.PERMISSION_GRANTED) {
                    Thread {
                        val rows = try { videos() } catch (e: Throwable) { null }
                        runOnUiThread {
                            if (rows != null) result.success(rows) else result.error("query", "Could not read videos", null)
                        }
                    }.start()
                } else {
                    pendingVideos = result
                    requestPermissions(arrayOf(mediaPermission), 1)
                }
            "thumb" -> {
                val u = call.argument<String>("uri") ?: ""
                val w = call.argument<Int>("w") ?: 320
                val h = call.argument<Int>("h") ?: 180
                val atMs = (call.argument<Number>("timeMs") ?: 0).toLong()
                Thread {
                    val bytes = try { thumbBytes(Uri.parse(u), w, h, atMs) } catch (e: Throwable) { null }
                    runOnUiThread { result.success(bytes) }
                }.start()
            }
            "saveImage" -> {
                // Screenshot of exactly what the engine shows (PNG bytes from Dart).
                val bytes = call.argument<ByteArray>("bytes")
                val atMs = (call.argument<Number>("timeMs") ?: 0).toLong()
                val nm = call.argument<String>("name") ?: "video"
                if (bytes == null || bytes.isEmpty()) {
                    result.success(null)
                } else {
                    Thread {
                        val saved = try { saveEncoded(bytes, nm, atMs) } catch (e: Throwable) { null }
                        runOnUiThread { result.success(saved) }
                    }.start()
                }
            }
            "saveFrame" -> {
                // Screenshot: saves the picture at this moment of the video to Pictures/ZEB Player.
                val u = call.argument<String>("uri") ?: ""
                val atMs = (call.argument<Number>("timeMs") ?: 0).toLong()
                val nm = call.argument<String>("name") ?: "video"
                Thread {
                    val saved = try { saveFrame(u, atMs, nm) } catch (e: Throwable) { null }
                    runOnUiThread { result.success(saved) }
                }.start()
            }
            "hideMedia" -> hideMedia(call, result)
            "unhideMedia" -> unhideMedia(call, result)
            "pickMedia" -> pickMedia(call, result)
            "decryptForPlay" -> decryptForPlay(call, result)
            "deleteVaultFile" -> deleteVaultFile(call, result)
            "clearPlayCache" -> clearPlayCache(result)
            "scanVaultOrphans" -> scanVaultOrphans(call, result)
            "verifyVaultFile" -> verifyVaultFile(call, result)
            "pickSafFolder" -> {
                if (pendingSafResult != null) return result.error("busy", "A folder selection is already pending", null)
                pendingSafResult = result; pendingSafMode = call.argument<String>("mode") ?: "export"
                pendingSafLocalPath = call.argument<String>("localPath")
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                startActivityForResult(intent, 7)
            }
            "exportFolderToSaf" -> exportFolderToSaf(call, result)
            "importSafFolder" -> importSafFolder(call, result)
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

    private fun exportFolderToSaf(call: MethodCall, result: MethodChannel.Result) {
        val treeText = call.argument<String>("treeUri") ?: return result.error("argument", "Missing SAF folder URI", null)
        val localPath = call.argument<String>("localPath") ?: return result.error("argument", "Missing local folder", null)
        Thread {
            try {
                val tree = Uri.parse(treeText)
                val rootId = DocumentsContract.getTreeDocumentId(tree)
                val rootUri = DocumentsContract.buildDocumentUriUsingTree(tree, rootId)
                val source = File(localPath)
                if (!source.isDirectory) throw IllegalArgumentException("Backup folder does not exist")
                copyDirectoryToSaf(source, rootUri)
                runOnUiThread { result.success(true) }
            } catch (e: Throwable) { runOnUiThread { result.error("saf_export", e.message, null) } }
        }.start()
    }

    private fun copyDirectoryToSaf(source: File, parentUri: Uri) {
        source.listFiles()?.forEach { child ->
            if (child.isDirectory) {
                val dirUri = DocumentsContract.createDocument(contentResolver, parentUri, DocumentsContract.Document.MIME_TYPE_DIR, child.name)
                    ?: throw IllegalStateException("Cannot create folder ${child.name}")
                copyDirectoryToSaf(child, dirUri)
            } else {
                val mime = android.webkit.MimeTypeMap.getSingleton().getMimeTypeFromExtension(child.extension) ?: "application/octet-stream"
                val outUri = DocumentsContract.createDocument(contentResolver, parentUri, mime, child.name)
                    ?: throw IllegalStateException("Cannot create file ${child.name}")
                contentResolver.openOutputStream(outUri, "w")?.use { out -> child.inputStream().use { input -> input.copyTo(out, 1024 * 1024) } }
                    ?: throw IllegalStateException("Cannot write ${child.name}")
            }
        }
    }

    private fun importSafFolder(call: MethodCall, result: MethodChannel.Result) {
        val treeText = call.argument<String>("treeUri") ?: return result.error("argument", "Missing SAF folder URI", null)
        val localPath = call.argument<String>("localPath") ?: return result.error("argument", "Missing destination", null)
        Thread {
            try {
                val target = File(localPath); if (target.exists()) target.deleteRecursively(); target.mkdirs()
                val tree = Uri.parse(treeText); val id = DocumentsContract.getTreeDocumentId(tree)
                val root = DocumentsContract.buildDocumentUriUsingTree(tree, id)
                copySafDirectoryToLocal(root, target)
                runOnUiThread { result.success(target.absolutePath) }
            } catch (e: Throwable) { runOnUiThread { result.error("saf_import", e.message, null) } }
        }.start()
    }

    private fun copySafDirectoryToLocal(parentUri: Uri, target: File) {
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(parentUri, DocumentsContract.getDocumentId(parentUri))
        contentResolver.query(children, arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID, DocumentsContract.Document.COLUMN_DISPLAY_NAME, DocumentsContract.Document.COLUMN_MIME_TYPE), null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val id = cursor.getString(0); val name = cursor.getString(1) ?: "unnamed"; val mime = cursor.getString(2)
                val childUri = DocumentsContract.buildDocumentUriUsingTree(parentUri, id)
                val safe = File(target, name)
                if (mime == DocumentsContract.Document.MIME_TYPE_DIR) { safe.mkdirs(); copySafDirectoryToLocal(childUri, safe) }
                else contentResolver.openInputStream(childUri)?.use { input -> safe.outputStream().use { output -> input.copyTo(output, 1024 * 1024) } }
                    ?: throw IllegalStateException("Cannot read $name")
            }
        } ?: throw IllegalStateException("Cannot list selected folder")
    }

    private fun hideMedia(call: MethodCall, result: MethodChannel.Result) {
        if (pendingVaultResult != null) return result.error("busy", "A media operation is already running", null)
        val uriText = call.argument<String>("uri") ?: return result.error("argument", "Missing media URI", null)
        val uri = Uri.parse(uriText)
        val name = call.argument<String>("name")?.takeIf { it.isNotBlank() } ?: "hidden_video"
        val mediaKey = call.argument<String>("mediaKey") ?: return result.error("key_missing", "Media encryption key is unavailable", null)
        if (try { Base64.decode(mediaKey, Base64.NO_WRAP).size != 32 } catch (_: Throwable) { true }) return result.error("key_invalid", "Media encryption key is invalid", null)
        Thread {
            var privateFile: File? = null
            try {
                val dir = File(filesDir, "hidden_media").apply { if (!exists() && !mkdirs()) error("Cannot create private vault directory") }
                val copied = File(dir, "${UUID.randomUUID()}.vault")
                privateFile = copied
                val digest = MessageDigest.getInstance("SHA-256")
                var bytes = 0L
                contentResolver.openInputStream(uri)?.use { input ->
                    copied.outputStream().buffered().use { output ->
                        val buf = ByteArray(128 * 1024)
                        while (true) {
                            val n = input.read(buf); if (n < 0) break
                            output.write(buf, 0, n); digest.update(buf, 0, n); bytes += n
                        }
                    }
                } ?: error("Cannot read original media")
                val expected = digest.digest().joinToString("") { "%02x".format(it) }
                val verifyDigest = MessageDigest.getInstance("SHA-256")
                var verifyBytes = 0L
                copied.inputStream().buffered().use { input ->
                    val buf = ByteArray(128 * 1024)
                    while (true) { val n = input.read(buf); if (n < 0) break; verifyDigest.update(buf, 0, n); verifyBytes += n }
                }
                val actual = verifyDigest.digest().joinToString("") { "%02x".format(it) }
                if (bytes != verifyBytes || expected != actual || bytes <= 0L) error("Private copy verification failed")
                // Encrypt and authenticate the private copy BEFORE asking Android to delete the source.
                val encryptedFile = sealPrivateFile(copied, mediaKey, actual, bytes)
                val copiedFile = encryptedFile
                runOnUiThread {
                    if (Build.VERSION.SDK_INT >= 30) {
                        pendingVaultResult = result; pendingVaultFile = copiedFile; pendingVaultUri = uri; pendingVaultMode = "hide"; pendingVaultName = name; pendingVaultSize = bytes; pendingVaultHash = actual
                        try {
                            val request = MediaStore.createDeleteRequest(contentResolver, listOf(uri))
                            startIntentSenderForResult(request.intentSender, 5, null, 0, 0, 0)
                        } catch (e: Throwable) { rollbackVault("delete_request", e.message ?: "Could not request deletion") }
                    } else if (Build.VERSION.SDK_INT == 29) {
                        try {
                            val deleted = contentResolver.delete(uri, null, null)
                            if (deleted > 0) result.success(mapOf("hiddenPath" to copiedFile.absolutePath, "size" to bytes, "sha256" to actual, "name" to name, "encrypted" to true))
                            else { copiedFile.delete(); result.error("delete_failed", "Original media was not removed; encrypted copy rolled back", null) }
                        } catch (e: RecoverableSecurityException) {
                            pendingVaultResult = result; pendingVaultFile = copiedFile; pendingVaultUri = uri; pendingVaultMode = "hide"; pendingVaultName = name; pendingVaultSize = bytes; pendingVaultHash = actual
                            try { startIntentSenderForResult(e.userAction.actionIntent.intentSender, 5, null, 0, 0, 0) }
                            catch (x: Throwable) { rollbackVault("consent", x.message ?: "Could not request consent") }
                        } catch (e: Throwable) { copiedFile.delete(); result.error("delete_failed", e.message, null) }
                    } else {
                        if (Build.VERSION.SDK_INT >= 23 && checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                            pendingVaultResult = result; pendingVaultFile = copiedFile; pendingVaultUri = uri; pendingVaultMode = "permission"; pendingVaultSize = bytes; pendingVaultHash = actual
                            requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), 6)
                        } else finishLegacyHide(uri, copiedFile, bytes, actual, name, result)
                    }
                }
            } catch (e: Throwable) {
                privateFile?.delete()
                runOnUiThread { result.error("hide_failed", e.message ?: "Could not hide media", null) }
            }
        }.start()
    }

    private fun finishLegacyHide(uri: Uri, file: File, bytes: Long, hash: String, name: String, result: MethodChannel.Result) {
        try {
            if (contentResolver.delete(uri, null, null) > 0) {
                result.success(mapOf("hiddenPath" to file.absolutePath, "size" to bytes, "sha256" to hash, "name" to name, "encrypted" to true))
            } else { file.delete(); result.error("delete_failed", "Original media was not removed; encrypted copy rolled back", null) }
        } catch (e: Throwable) { file.delete(); result.error("delete_failed", e.message ?: "Could not remove original media", null) }
    }

    private fun unhideMedia(call: MethodCall, result: MethodChannel.Result) {
        val source = call.argument<String>("hiddenPath")?.let { File(it) } ?: return result.error("argument", "Missing private media path", null)
        val name = call.argument<String>("name")?.takeIf { it.isNotBlank() } ?: "restored_video.mp4"
        val expectedHash = call.argument<String>("sha256") ?: return result.error("argument", "Missing vault checksum", null)
        val expectedSize = call.argument<Number>("size")?.toLong() ?: return result.error("argument", "Missing vault size", null)
        val mediaKey = call.argument<String>("mediaKey") ?: return result.error("key_missing", "Media encryption key is unavailable", null)
        if (!source.isFile || !source.canonicalPath.startsWith(File(filesDir, "hidden_media").canonicalPath + File.separator))
            return result.error("not_found", "Private media file is missing or outside the vault", null)
        Thread {
            var uri: Uri? = null
            var clearFile: File? = null
            try {
                ensureEncryptedInPlace(source, mediaKey, expectedHash, expectedSize)
                clearFile = File(cacheDir, "restore-${UUID.randomUUID()}.tmp")
                openDecrypted(source, mediaKey).use { input -> clearFile!!.outputStream().buffered().use { output -> input.copyTo(output) } }
                val plain = clearFile!!
                if (plain.length() != expectedSize || sha256(plain) != expectedHash) error("Private media integrity check failed")
                // "type" is video (default, unchanged), audio or image: each goes back to its own gallery collection.
                val kind = call.argument<String>("type") ?: "video"
                val ext = name.substringAfterLast('.', if (kind == "audio") "mp3" else if (kind == "image") "jpg" else "mp4").lowercase()
                val mime = MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext)
                    ?: (if (kind == "audio") "audio/mpeg" else if (kind == "image") "image/jpeg" else "video/mp4")
                val collection = when (kind) {
                    "audio" -> MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
                    "image" -> MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                    else -> MediaStore.Video.Media.EXTERNAL_CONTENT_URI
                }
                val relDir = when (kind) {
                    "audio" -> Environment.DIRECTORY_MUSIC + "/ZEB Player"
                    "image" -> Environment.DIRECTORY_PICTURES + "/ZEB Player"
                    else -> Environment.DIRECTORY_MOVIES + "/ZEB Player"
                }
                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                    put(MediaStore.MediaColumns.MIME_TYPE, mime)
                    if (Build.VERSION.SDK_INT >= 29) put(MediaStore.MediaColumns.RELATIVE_PATH, relDir)
                }
                uri = contentResolver.insert(collection, values) ?: error("Could not create Gallery entry")
                contentResolver.openOutputStream(uri!!, "w")?.use { out -> plain.inputStream().buffered().use { it.copyTo(out) } } ?: error("Could not write restored media")
                val restoredUri = uri.toString()
                if (!source.delete()) error("Restored media, but could not remove encrypted private copy; keep vault record")
                runOnUiThread { result.success(mapOf("uri" to restoredUri, "name" to name)) }
            } catch (e: Throwable) {
                uri?.let { try { contentResolver.delete(it, null, null) } catch (_: Throwable) {} }
                runOnUiThread { result.error("unhide_failed", e.message ?: "Could not restore media", null) }
            } finally { clearFile?.delete() }
        }.start()
    }

    /** Opens the gallery so the person can pick videos, songs or images (kind = video | audio | image).
     *  Real MediaStore URIs are returned, so hideMedia can ask Android to remove the originals. */
    private fun pickMedia(call: MethodCall, result: MethodChannel.Result) {
        if (pendingPickResult != null) return result.error("busy", "A gallery picker is already open", null)
        val collection = when (call.argument<String>("kind") ?: "video") {
            "audio" -> MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
            "image" -> MediaStore.Images.Media.EXTERNAL_CONTENT_URI
            else -> MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        }
        val intent = Intent(Intent.ACTION_PICK, collection).putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        pendingPickResult = result
        try { startActivityForResult(intent, 31) }
        catch (e: Throwable) { pendingPickResult = null; result.error("picker", e.message ?: "No gallery app found", null) }
    }

    private fun collectPicked(data: Intent?): List<Map<String, Any?>> {
        val uris = ArrayList<Uri>()
        data?.data?.let { uris.add(it) }
        val clip = data?.clipData
        if (clip != null) for (i in 0 until clip.itemCount) clip.getItemAt(i).uri?.let { if (!uris.contains(it)) uris.add(it) }
        return uris.map { u ->
            var display = "media_${System.currentTimeMillis()}"
            try {
                contentResolver.query(u, arrayOf(MediaStore.MediaColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                    if (c.moveToFirst() && !c.isNull(0)) display = c.getString(0)
                }
            } catch (_: Throwable) { }
            mapOf("uri" to u.toString(), "name" to display)
        }
    }

    /** Decrypts one vault file into the app cache so it can be played or shown. Call clearPlayCache afterwards. */
    private fun decryptForPlay(call: MethodCall, result: MethodChannel.Result) {
        val source = call.argument<String>("hiddenPath")?.let { File(it) } ?: return result.error("argument", "Missing private media path", null)
        val name = call.argument<String>("name")?.takeIf { it.isNotBlank() } ?: "media"
        val mediaKey = call.argument<String>("mediaKey") ?: return result.error("key_missing", "Media encryption key is unavailable", null)
        val expectedHash = call.argument<String>("sha256") ?: ""
        val expectedSize = call.argument<Number>("size")?.toLong() ?: 0L
        if (!source.isFile || !source.canonicalPath.startsWith(File(filesDir, "hidden_media").canonicalPath + File.separator))
            return result.error("not_found", "Private media file is missing or outside the vault", null)
        Thread {
            var out: File? = null
            try {
                if (expectedHash.length == 64) ensureEncryptedInPlace(source, mediaKey, expectedHash, expectedSize)
                val dir = File(cacheDir, "vault_play").apply { mkdirs() }
                val safe = name.replace(Regex("[^A-Za-z0-9._-]"), "_").takeLast(80)
                val target = File(dir, "${UUID.randomUUID()}_$safe")
                out = target
                openDecrypted(source, mediaKey).use { input -> target.outputStream().buffered().use { o -> input.copyTo(o) } }
                if (expectedSize > 0 && target.length() != expectedSize) error("Private media integrity check failed")
                runOnUiThread { result.success(mapOf("path" to target.absolutePath)) }
            } catch (e: Throwable) {
                out?.delete()
                runOnUiThread { result.error("play_failed", e.message ?: "Could not open vault media", null) }
            }
        }.start()
    }

    private fun clearPlayCache(result: MethodChannel.Result) {
        Thread {
            try { File(cacheDir, "vault_play").listFiles()?.forEach { it.delete() } } catch (_: Throwable) { }
            runOnUiThread { result.success(true) }
        }.start()
    }

    /** Deletes the encrypted private copy for good (only inside the vault folder). The database row is removed by Dart. */
    private fun deleteVaultFile(call: MethodCall, result: MethodChannel.Result) {
        val source = call.argument<String>("hiddenPath")?.let { File(it) } ?: return result.error("argument", "Missing private media path", null)
        val root = File(filesDir, "hidden_media").canonicalPath + File.separator
        if (source.exists() && !source.canonicalPath.startsWith(root)) return result.error("not_found", "File is outside the vault", null)
        val ok = !source.exists() || source.delete()
        if (ok) result.success(true) else result.error("delete_failed", "Could not delete the private file", null)
    }

    /** Finds encrypted media files whose database rows were lost (for example after an interrupted index write).
     * Each candidate is authenticated/decrypted to a temporary file before it is reported to Flutter.
     */
    private fun scanVaultOrphans(call: MethodCall, result: MethodChannel.Result) {
        val keyBase64 = call.argument<String>("mediaKey")
            ?: return result.error("key_missing", "Media encryption key is unavailable", null)
        val known = (call.argument<List<String>>("knownPaths") ?: emptyList()).toSet()
        if (try { Base64.decode(keyBase64, Base64.NO_WRAP).size != 32 } catch (_: Throwable) { true })
            return result.error("key_invalid", "Media encryption key is invalid", null)
        Thread {
            try {
                val dir = File(filesDir, "hidden_media")
                val found = mutableListOf<Map<String, Any>>()
                if (dir.exists()) dir.listFiles()?.filter { it.isFile && it.name.endsWith(".zebenc") && it.absolutePath !in known }?.forEach { encrypted ->
                    val temp = File(cacheDir, "orphan-check-${UUID.randomUUID()}.tmp")
                    try {
                        val digest = MessageDigest.getInstance("SHA-256")
                        var size = 0L
                        openDecrypted(encrypted, keyBase64).use { input ->
                            temp.outputStream().buffered().use { output ->
                                val buffer = ByteArray(128 * 1024)
                                while (true) {
                                    val count = input.read(buffer)
                                    if (count < 0) break
                                    output.write(buffer, 0, count)
                                    digest.update(buffer, 0, count)
                                    size += count
                                }
                            }
                        }
                        if (size > 0L) {
                            val hash = digest.digest().joinToString("") { "%02x".format(it) }
                            found.add(mapOf("path" to encrypted.absolutePath, "size" to size, "sha256" to hash))
                        }
                    } catch (_: Throwable) {
                        // Authentication failures are never offered as recoverable files.
                    } finally { temp.delete() }
                }
                runOnUiThread { result.success(found) }
            } catch (e: Throwable) {
                runOnUiThread { result.error("orphan_scan_failed", e.message ?: "Could not scan Vault storage", null) }
            }
        }.start()
    }

    /** Authenticates an encrypted media payload and verifies its plaintext size/hash. */
    private fun verifyVaultFile(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path") ?: return result.error("argument", "Missing encrypted file path", null)
        val key = call.argument<String>("mediaKey") ?: return result.error("key_missing", "Media encryption key is unavailable", null)
        val expectedSize = call.argument<Number>("size")?.toLong() ?: return result.error("argument", "Missing expected size", null)
        val expectedHash = call.argument<String>("sha256") ?: return result.error("argument", "Missing expected hash", null)
        Thread {
            val temp = File(cacheDir, "vault-backup-check-${UUID.randomUUID()}.tmp")
            try {
                val source = File(path)
                if (!source.isFile || !source.name.endsWith(".zebenc")) throw IllegalArgumentException("Not an encrypted Vault media file")
                val digest = MessageDigest.getInstance("SHA-256")
                var count = 0L
                openDecrypted(source, key).use { input ->
                    temp.outputStream().buffered().use { output ->
                        val buffer = ByteArray(128 * 1024)
                        while (true) {
                            val n = input.read(buffer)
                            if (n < 0) break
                            output.write(buffer, 0, n)
                            digest.update(buffer, 0, n)
                            count += n
                        }
                    }
                }
                val actual = digest.digest().joinToString("") { "%02x".format(it) }
                if (count != expectedSize || !actual.equals(expectedHash, ignoreCase = true))
                    throw SecurityException("Encrypted media integrity check failed")
                runOnUiThread { result.success(true) }
            } catch (e: Throwable) {
                runOnUiThread { result.error("vault_verify_failed", e.message ?: "Could not authenticate encrypted media", null) }
            } finally { temp.delete() }
        }.start()
    }

    private fun rollbackVault(code: String, message: String) {
        pendingVaultFile?.delete()
        pendingVaultFile = null; pendingVaultUri = null; pendingVaultMode = null; pendingVaultName = null; pendingVaultSize = 0L; pendingVaultHash = null
        pendingVaultResult?.error(code, "$message; private copy rolled back", null)
        pendingVaultResult = null
    }

    private fun videos(): List<Map<String, String>> {
        // "external" covers the phone storage and every SD card / USB volume; the URI form is
        // identical to EXTERNAL_CONTENT_URI, so saved resume positions keep working.
        val base = if (Build.VERSION.SDK_INT >= 29) MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        else MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        val out = mutableListOf<Map<String, String>>()
        val cols = arrayOf(
            MediaStore.Video.Media._ID, MediaStore.Video.Media.DISPLAY_NAME, MediaStore.Video.Media.DATA,
            MediaStore.Video.Media.DURATION, MediaStore.Video.Media.SIZE, MediaStore.Video.Media.BUCKET_DISPLAY_NAME,
            MediaStore.Video.Media.DATE_MODIFIED,
            MediaStore.Video.Media.WIDTH, MediaStore.Video.Media.HEIGHT)
        contentResolver.query(base, cols, null, null, "${MediaStore.Video.Media.DATE_ADDED} DESC")?.use {
            while (it.moveToNext()) out.add(mapOf(
                "uri" to ContentUris.withAppendedId(base, it.getLong(0)).toString(),
                "name" to (it.getString(1) ?: ""),
                "path" to (it.getString(2) ?: ""),
                "duration" to it.getLong(3).toString(),
                "size" to it.getLong(4).toString(),
                "bucket" to (it.getString(5) ?: ""),
                "modifiedAt" to it.getLong(6).toString(),
                "width" to it.getInt(7).toString(),
                "height" to it.getInt(8).toString()))
        }
        return out
    }

    /** A small JPEG picture from inside the video (list thumbnails). Null when none can be made. */
    private fun thumbBytes(uri: Uri, w: Int, h: Int, atMs: Long = 0L): ByteArray? {
        var bmp: Bitmap? = null
        // atMs > 0 = a frame from that moment (Replayed scenes); otherwise the normal list thumbnail.
        if (atMs <= 0L && Build.VERSION.SDK_INT >= 29) {
            try { bmp = contentResolver.loadThumbnail(uri, Size(w, h), null) } catch (_: Throwable) { bmp = null }
        }
        if (bmp == null) {
            // Older Android, or no stored thumbnail: grab one frame from inside the video.
            val r = MediaMetadataRetriever()
            try {
                r.setDataSource(this, uri)
                val ms = (r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L)
                val at = if (atMs > 0L) atMs * 1000L else if (ms > 20000) 10_000_000L else (ms * 1000 / 3)
                bmp = r.getFrameAtTime(at, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
            } catch (_: Throwable) {
                bmp = null
            } finally {
                try { r.release() } catch (_: Throwable) {}
            }
        }
        val b = bmp ?: return null
        val scaled = if (b.width > w) Bitmap.createScaledBitmap(b, w, maxOf(1, b.height * w / b.width), true) else b
        val out = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, 80, out)
        return out.toByteArray()
    }

    /** Saves finished PNG bytes to Pictures/ZEB Player. Returns where it was saved, or null. */
    private fun saveEncoded(bytes: ByteArray, name: String, atMs: Long): String? {
        val safe = name.substringBeforeLast('.').replace(Regex("[^A-Za-z0-9 _-]"), "_").take(40).ifBlank { "video" }
        val fileName = "ZEB_${safe}_${atMs}.png"
        if (Build.VERSION.SDK_INT >= 29) {
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/ZEB Player")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val target = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return null
            val ok = contentResolver.openOutputStream(target)?.use { it.write(bytes); true } ?: false
            if (!ok) { try { contentResolver.delete(target, null, null) } catch (_: Throwable) {}; return null }
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            contentResolver.update(target, values, null, null)
            return "Pictures/ZEB Player/" + fileName
        }
        val dir = File(getExternalFilesDir(Environment.DIRECTORY_PICTURES), "ZEB Player")
        dir.mkdirs()
        val f = File(dir, fileName)
        FileOutputStream(f).use { it.write(bytes) }
        MediaScannerConnection.scanFile(this, arrayOf(f.absolutePath), arrayOf("image/png"), null)
        return f.absolutePath
    }

    /** Screenshot: the full-size frame at [atMs] saved as a JPEG. Returns where it was saved, or null. */
    private fun saveFrame(u: String, atMs: Long, name: String): String? {
        val r = MediaMetadataRetriever()
        var bmp: Bitmap? = null
        try {
            val uri = Uri.parse(u)
            if (uri.scheme.isNullOrEmpty()) r.setDataSource(u) else r.setDataSource(this, uri)
            bmp = r.getFrameAtTime(maxOf(0L, atMs) * 1000L, MediaMetadataRetriever.OPTION_CLOSEST)
        } finally {
            try { r.release() } catch (_: Throwable) {}
        }
        val b = bmp ?: return null
        val safe = name.substringBeforeLast('.').replace(Regex("[^A-Za-z0-9 _-]"), "_").take(40).ifBlank { "video" }
        val fileName = "ZEB_${safe}_${atMs}.jpg"
        if (Build.VERSION.SDK_INT >= 29) {
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
                put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/ZEB Player")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val target = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return null
            val ok = contentResolver.openOutputStream(target)?.use { b.compress(Bitmap.CompressFormat.JPEG, 95, it) } ?: false
            if (!ok) { try { contentResolver.delete(target, null, null) } catch (_: Throwable) {}; return null }
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            contentResolver.update(target, values, null, null)
            return "Pictures/ZEB Player/" + fileName
        }
        // Android 9 and older: the app's own picture folder (no storage permission needed).
        val dir = File(getExternalFilesDir(Environment.DIRECTORY_PICTURES), "ZEB Player")
        dir.mkdirs()
        val f = File(dir, fileName)
        FileOutputStream(f).use { b.compress(Bitmap.CompressFormat.JPEG, 95, it) }
        MediaScannerConnection.scanFile(this, arrayOf(f.absolutePath), arrayOf("image/jpeg"), null)
        return f.absolutePath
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
                "securityClock" -> {
                    val bootId = try {
                        if (Build.VERSION.SDK_INT >= 24) {
                            Settings.Global.getInt(contentResolver, "boot_count").toString()
                        } else {
                            File("/proc/sys/kernel/random/boot_id").readText().trim()
                        }
                    } catch (_: Exception) {
                        try { File("/proc/sys/kernel/random/boot_id").readText().trim() }
                        catch (_: Exception) { "boot-unknown" }
                    }
                    result.success(mapOf("elapsedRealtimeMs" to android.os.SystemClock.elapsedRealtime(), "bootId" to bootId))
                }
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
                "secure" -> {
                    // Blocks screenshots, screen recording and the recent-apps preview.
                    if (call.argument<Boolean>("on") == true) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(null)
                }
                "deviceState" -> result.success(deviceState())
                // First-run permission pages (onboarding).
                "storageAccess" -> result.success(mapOf(
                    "sdk" to Build.VERSION.SDK_INT,
                    "media" to (Build.VERSION.SDK_INT < 23 || checkSelfPermission(mediaPermission) == PackageManager.PERMISSION_GRANTED),
                    "allFiles" to hasAllFilesAccess()
                ))
                "requestMedia" -> {
                    if (Build.VERSION.SDK_INT < 23 || checkSelfPermission(mediaPermission) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else if (pendingMediaPermission != null) {
                        result.success(false)
                    } else {
                        pendingMediaPermission = result
                        requestPermissions(arrayOf(mediaPermission), 8)
                    }
                }
                "openAllFilesAccess" -> {
                    if (Build.VERSION.SDK_INT >= 30) {
                        result.success(openFirst(listOf(
                            { Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:$packageName")) },
                            { Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION) },
                            { Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")) }
                        )))
                    } else {
                        // Android 10 and older have no "all files" switch: the normal storage permission is the same thing.
                        result.success(false)
                    }
                }
                "externalVolumes" -> result.success(externalVolumes())
                // Battery-saver guide (Settings > Player). No extra permission: only opens system screens.
                "batteryInfo" -> {
                    val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                    result.success(mapOf(
                        "manufacturer" to Build.MANUFACTURER,
                        "brand" to Build.BRAND,
                        "powerSave" to pm.isPowerSaveMode,
                        "unrestricted" to (Build.VERSION.SDK_INT < 23 || pm.isIgnoringBatteryOptimizations(packageName))
                    ))
                }
                "openBatterySettings" -> {
                    val ok = openFirst(listOf(
                        { Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS) },
                        { Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS) },
                        { Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")) }
                    ))
                    result.success(ok)
                }
                "openAppSettings" -> result.success(openFirst(listOf(
                    { Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")) }
                )))
                "openAutostart" -> {
                    fun c(pkg: String, cls: String) = { Intent().setComponent(ComponentName(pkg, cls)) }
                    result.success(openFirst(listOf(
                        c("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
                        c("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
                        c("com.huawei.systemmanager", "com.huawei.systemmanager.optimize.process.ProtectActivity"),
                        c("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
                        c("com.oppo.safe", "com.oppo.safe.permission.startup.StartupAppListActivity"),
                        c("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"),
                        c("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"),
                        c("com.samsung.android.lool", "com.samsung.android.sm.ui.battery.BatteryActivity"),
                        c("com.transsion.phonemaster", "com.cyin.himgr.autostart.AutoStartActivity")
                    )))
                }
                "autoPip" -> { autoPip = call.argument<Boolean>("on") == true; result.success(null) }
                "pip" -> {
                    if (Build.VERSION.SDK_INT >= 26) {
                        pipW = call.argument<Int>("w") ?: 16
                        pipH = call.argument<Int>("h") ?: 9
                        pipReadConfig(call)
                        try { enterPictureInPictureMode(buildPipParams()) } catch (e: Exception) {}
                    }
                    result.success(null)
                }
                "pipConfig" -> {
                    pipReadConfig(call)
                    if (Build.VERSION.SDK_INT >= 26) {
                        try { setPictureInPictureParams(buildPipParams()) } catch (e: Exception) {}
                    }
                    result.success(null)
                }
                "shareVideo" -> {
                    try {
                        val raw = call.argument<String>("uri") ?: ""
                        val name = call.argument<String>("name") ?: ""
                        val uri = Uri.parse(raw)
                        val mime = contentResolver.getType(uri) ?: "video/*"
                        val send = Intent(Intent.ACTION_SEND).setType(mime)
                            .putExtra(Intent.EXTRA_STREAM, uri)
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        send.clipData = android.content.ClipData.newRawUri(name, uri)
                        startActivity(Intent.createChooser(send, name))
                        result.success(true)
                    } catch (e: Throwable) {
                        result.success(false)
                    }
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

    /** True when the app may read every file (Android 11+: "Allow access to manage all files"). */
    private fun hasAllFilesAccess(): Boolean =
        if (Build.VERSION.SDK_INT >= 30) Environment.isExternalStorageManager()
        else Build.VERSION.SDK_INT < 23 || checkSelfPermission(mediaPermission) == PackageManager.PERMISSION_GRANTED

    /** Mounted, removable, non-primary volumes (SD cards, USB drives). */
    private fun externalVolumes(): List<Map<String, String>> {
        val out = mutableListOf<Map<String, String>>()
        try {
            val sm = getSystemService(Context.STORAGE_SERVICE) as android.os.storage.StorageManager
            for (v in sm.storageVolumes) {
                if (v.isPrimary || !v.isRemovable || v.state != Environment.MEDIA_MOUNTED) continue
                val rawPath: String? = try {
                    if (Build.VERSION.SDK_INT >= 30) v.directory?.path
                    else v.javaClass.getMethod("getPath").invoke(v) as? String
                } catch (_: Throwable) { null }
                val path = rawPath ?: ""
                val uuid = v.uuid ?: (path.ifEmpty { v.getDescription(this) })
                out.add(mapOf("uuid" to uuid, "label" to v.getDescription(this), "path" to path))
            }
        } catch (_: Throwable) {}
        return out
    }

    /** Opens the first of [makers] that this phone can handle. True if one opened. */
    private fun openFirst(makers: List<() -> Intent>): Boolean {
        for (make in makers) {
            try {
                startActivity(make().addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: Throwable) { /* not on this phone, try the next one */ }
        }
        return false
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (autoPip && Build.VERSION.SDK_INT >= 26) {
            try { enterPictureInPictureMode(buildPipParams()) } catch (e: Exception) {}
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
                "loudness" -> { n.loudness((call.argument<Double>("db") ?: 0.0).toFloat()); result.success(null) }
                "volume" -> { n.volume((call.argument<Double>("volume") ?: 1.0).toFloat()); result.success(null) }
                "dispose" -> { n.release(); result.success(null) }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("engine", e.message, null)
        }
    }

    private val mediaMagic = byteArrayOf(0x5A, 0x45, 0x42, 0x56, 0x31) // ZEBV1

    /** AES-256-GCM streaming container. The raw key is held by Flutter secure storage. */
    private fun sealPrivateFile(clear: File, keyBase64: String, expectedHash: String, expectedSize: Long): File {
        val key = Base64.decode(keyBase64, Base64.NO_WRAP)
        require(key.size == 32) { "Invalid AES-256 media key" }
        val iv = ByteArray(12).also { SecureRandom().nextBytes(it) }
        val encrypted = File(clear.parentFile, clear.nameWithoutExtension + ".zebenc")
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        // nosemgrep: kotlin.lang.security.gcm-detection.gcm-detection (IV comes from SecureRandom per file; decrypt reuses that stored IV)
        cipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(128, iv))
        try {
            encrypted.outputStream().buffered().use { raw ->
                raw.write(mediaMagic); raw.write(iv)
                CipherOutputStream(raw, cipher).use { out -> clear.inputStream().buffered().use { it.copyTo(out) } }
            }
            val verifyFile = File(cacheDir, "verify-${UUID.randomUUID()}.tmp")
            try {
                openDecrypted(encrypted, keyBase64).use { input -> verifyFile.outputStream().buffered().use { input.copyTo(it) } }
                kotlin.check(verifyFile.length() == expectedSize && sha256(verifyFile) == expectedHash) { "Encrypted media verification failed" }
            } finally { verifyFile.delete() }
            check(clear.delete()) { "Could not remove temporary plaintext copy" }
            return encrypted
        } catch (e: Throwable) { encrypted.delete(); throw e }
    }

    /** Upgrade PV6 plaintext vault entries in place on first restore, without changing DB paths. */
    private fun ensureEncryptedInPlace(file: File, keyBase64: String, hash: String, size: Long) {
        val header = ByteArray(mediaMagic.size)
        val read = file.inputStream().use { it.read(header) }
        if (read == mediaMagic.size && header.contentEquals(mediaMagic)) return
        require(file.length() == size && sha256(file) == hash) { "Legacy private media failed its integrity check" }
        val encrypted = sealPrivateFile(file, keyBase64, hash, size)
        // The original plaintext is removed only after the encrypted replacement is fully verified.
        try {
            if (!encrypted.renameTo(file)) {
                encrypted.copyTo(file, overwrite = true)
                encrypted.delete()
            }
        } catch (e: Throwable) {
            // Keep the verified encrypted sibling rather than deleting the only remaining copy.
            throw IllegalStateException("Legacy media was encrypted at ${encrypted.name}, but could not be moved into its original vault path", e)
        }
    }

    private fun openDecrypted(encrypted: File, keyBase64: String): java.io.InputStream {
        val raw = encrypted.inputStream().buffered()
        try {
            val header = ByteArray(mediaMagic.size + 12)
            var offset = 0
            while (offset < header.size) { val n = raw.read(header, offset, header.size - offset); if (n < 0) error("Encrypted vault file is truncated"); offset += n }
            require(header.copyOfRange(0, mediaMagic.size).contentEquals(mediaMagic)) { "Unknown encrypted vault format" }
            val iv = header.copyOfRange(mediaMagic.size, header.size)
            val key = Base64.decode(keyBase64, Base64.NO_WRAP)
            require(key.size == 32) { "Invalid AES-256 media key" }
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            // nosemgrep: kotlin.lang.security.gcm-detection.gcm-detection (IV comes from SecureRandom per file; decrypt reuses that stored IV)
            cipher.init(Cipher.DECRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(128, iv))
            return CipherInputStream(raw, cipher)
        } catch (e: Throwable) { raw.close(); throw e }
    }

    private fun sha256(file: File): String {
        val d = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input -> val b = ByteArray(128 * 1024); while (true) { val n = input.read(b); if (n < 0) break; d.update(b, 0, n) } }
        return d.digest().joinToString("") { "%02x".format(it) }
    }

    /** RAM, battery, battery-saver and thermal state for PowerTuner (no permission needed). */
    private fun deviceState(): Map<String, Any?> {
        val out = HashMap<String, Any?>()
        try {
            val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            val mi = ActivityManager.MemoryInfo()
            am.getMemoryInfo(mi)
            out["totalRamMb"] = mi.totalMem / (1024 * 1024)
            out["availRamMb"] = mi.availMem / (1024 * 1024)
            out["lowMemory"] = mi.lowMemory
            out["lowRamDevice"] = am.isLowRamDevice
        } catch (e: Exception) {}
        try {
            val b = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            val level = b?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
            val scale = b?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
            if (level >= 0 && scale > 0) out["batteryPct"] = level * 100 / scale
            val st = b?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
            out["charging"] = st == BatteryManager.BATTERY_STATUS_CHARGING || st == BatteryManager.BATTERY_STATUS_FULL
        } catch (e: Exception) {}
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            out["powerSave"] = pm.isPowerSaveMode
            out["thermal"] = if (Build.VERSION.SDK_INT >= 29) pm.currentThermalStatus else 0
        } catch (e: Exception) {}
        return out
    }

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, perms, grants)
        if (code == CastNative.REQ) {
            castNative?.onPermission(perms, grants)
            return
        }
        if (code == ShareNative.REQ) {
            shareNative?.onPermission(perms, grants)
            return
        }
        if (code == SmartCameraNative.REQUEST_CODE) {
            // Smart features: camera permission answer.
            smartCamera?.onRequestPermissionsResult(code)
            return
        }
        if (code == 7421) {
            // Smart features: microphone permission answer.
            @Suppress("UNCHECKED_CAST")
            smartSensors?.onRequestPermissionsResult(code, perms as Array<String>, grants)
            return
        }
        if (code == 6) {
            val r = pendingVaultResult; val f = pendingVaultFile; val u = pendingVaultUri
            if (grants.firstOrNull() == PackageManager.PERMISSION_GRANTED && r != null && f != null && u != null) {
                finishLegacyHide(u, f, pendingVaultSize, pendingVaultHash ?: "", pendingVaultName ?: "hidden_video", r)
            } else rollbackVault("permission_denied", "Storage permission denied")
            pendingVaultResult = null; pendingVaultFile = null; pendingVaultUri = null; pendingVaultMode = null; pendingVaultName = null; pendingVaultSize = 0L; pendingVaultHash = null
            return
        }
        if (code == 8) {
            pendingMediaPermission?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            pendingMediaPermission = null
            return
        }
        if (code != 1) return
        if (grants.firstOrNull() == PackageManager.PERMISSION_GRANTED) pendingVideos?.success(videos())
        else pendingVideos?.error("denied", "Permission denied", null)
        pendingVideos = null
    }

    override fun onActivityResult(code: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(code, resultCode, data)
        if (MusicNative.onActivityResult(code, resultCode, data)) return
        when (code) {
            7 -> {
                val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
                if (uri != null) {
                    try { contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION) } catch (_: Throwable) { }
                    pendingSafResult?.success(uri.toString())
                } else pendingSafResult?.error("cancelled", "Folder selection cancelled", null)
                pendingSafResult = null; pendingSafMode = null; pendingSafLocalPath = null
            }
            5 -> {
                val r = pendingVaultResult; val f = pendingVaultFile; val u = pendingVaultUri
                if (resultCode == Activity.RESULT_OK && r != null && f != null && u != null) {
                    val stillPresent = try { contentResolver.query(u, arrayOf(MediaStore.Video.Media._ID), null, null, null)?.use { it.moveToFirst() } ?: false } catch (_: Throwable) { false }
                    if (stillPresent) {
                        rollbackVault("delete_not_confirmed", "Android did not remove the original media")
                    } else {
                        val name = pendingVaultName ?: "hidden_video"
                        val size = pendingVaultSize; val hash = pendingVaultHash ?: error("Media checksum was lost")
                        r.success(mapOf("hiddenPath" to f.absolutePath, "size" to size, "sha256" to hash, "name" to name, "encrypted" to true))
                    }
                } else rollbackVault("consent_denied", "System deletion confirmation was denied")
                pendingVaultResult = null; pendingVaultFile = null; pendingVaultUri = null; pendingVaultMode = null; pendingVaultName = null; pendingVaultSize = 0L; pendingVaultHash = null
            }
            31 -> {
                val r = pendingPickResult
                pendingPickResult = null
                if (resultCode == Activity.RESULT_OK && data != null) r?.success(collectPicked(data)) else r?.success(emptyList<Map<String, Any?>>())
            }
            2 -> {
                val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
                val text = try { uri?.let { u -> contentResolver.openInputStream(u)?.use { decode(it.readBytes()) } } } catch (e: Exception) { null }
                pendingSubtitle?.success(text)
                pendingSubtitle = null
            }
        }
    }
}
