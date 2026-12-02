package com.zeb.player

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.ImageFormat
import android.hardware.camera2.CameraAccessException
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.ImageReader
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.SystemClock
import android.view.Surface
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetector
import com.google.mlkit.vision.face.FaceDetectorOptions

/**
 * Sleep-Smart camera part. Matches the interface in SmartSensorsNative.kt:
 *   interface CameraPart { hasPermission(); request(cb); start(sampleMs, emit); stop() }
 *
 * Front camera only, no preview, no picture is ever saved, logged or sent. One frame every
 * [sampleMs] is checked on the phone (offline ML Kit face detection) and thrown away at once.
 * The camera light is on while this runs. It stops with the video, the app going to the
 * background, or the user switching the option off.
 */
class SmartCameraNative(private val activity: Activity) : CameraPart {

    companion object {
        const val REQUEST_CODE = 7422
        private const val MIN_INTERVAL_MS = 1000L
        private const val MAX_INTERVAL_MS = 8000L
    }

    private val lock = Any()
    private var pendingPermission: ((Boolean) -> Unit)? = null

    private var thread: HandlerThread? = null
    private var handler: Handler? = null
    private var device: CameraDevice? = null
    private var session: CameraCaptureSession? = null
    private var reader: ImageReader? = null
    private var detector: FaceDetector? = null

    @Volatile private var running = false
    @Volatile private var busy = false
    @Volatile private var intervalMs = 2000L
    @Volatile private var lastFrameAt = 0L
    private var sensorOrientation = 270
    private var emitter: ((Map<String, Any>) -> Unit)? = null

    override fun hasPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return activity.checkSelfPermission(Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
    }

    override fun request(cb: (Boolean) -> Unit) {
        if (hasPermission()) {
            cb(true)
            return
        }
        if (pendingPermission != null || Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            cb(false)
            return
        }
        pendingPermission = cb
        try {
            activity.requestPermissions(arrayOf(Manifest.permission.CAMERA), REQUEST_CODE)
        } catch (_: Exception) {
            pendingPermission = null
            cb(false)
        }
    }

    /** MainActivity forwards its permission answer here. */
    fun onRequestPermissionsResult(code: Int) {
        if (code != REQUEST_CODE) return
        val cb = pendingPermission
        pendingPermission = null
        cb?.invoke(hasPermission())
    }

    override fun start(sampleMs: Int, emit: (Map<String, Any>) -> Unit) {
        synchronized(lock) {
            if (running) return
            if (!hasPermission()) return
            val manager = activity.getSystemService(Context.CAMERA_SERVICE) as? CameraManager ?: return

            var frontId: String? = null
            var size: android.util.Size? = null
            try {
                for (id in manager.cameraIdList) {
                    val c = manager.getCameraCharacteristics(id)
                    if (c.get(CameraCharacteristics.LENS_FACING) != CameraCharacteristics.LENS_FACING_FRONT) continue
                    val map = c.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP) ?: continue
                    val sizes = map.getOutputSizes(ImageFormat.YUV_420_888) ?: continue
                    size = sizes
                        .filter { it.width >= 320 && it.height >= 240 }
                        .minByOrNull { it.width.toLong() * it.height.toLong() }
                    if (size == null) continue
                    sensorOrientation = c.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 270
                    frontId = id
                    break
                }
            } catch (_: Exception) {
                return
            }
            val id = frontId ?: return      // this phone has no front camera
            val useSize = size ?: return

            intervalMs = sampleMs.toLong().coerceIn(MIN_INTERVAL_MS, MAX_INTERVAL_MS)
            lastFrameAt = 0L
            busy = false
            emitter = emit

            val t = HandlerThread("zeb-smart-camera")
            t.start()
            val h = Handler(t.looper)
            thread = t
            handler = h

            detector = FaceDetection.getClient(
                FaceDetectorOptions.Builder()
                    .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_FAST)
                    .setClassificationMode(FaceDetectorOptions.CLASSIFICATION_MODE_ALL)
                    .build()
            )

            val imageReader = ImageReader.newInstance(useSize.width, useSize.height, ImageFormat.YUV_420_888, 2)
            reader = imageReader
            imageReader.setOnImageAvailableListener({ r -> onFrame(r) }, h)

            running = true
            try {
                manager.openCamera(id, object : CameraDevice.StateCallback() {
                    override fun onOpened(camera: CameraDevice) {
                        synchronized(lock) {
                            if (!running) {
                                camera.close()
                                return
                            }
                            device = camera
                        }
                        createSession(camera, imageReader, h)
                    }

                    override fun onDisconnected(camera: CameraDevice) {
                        camera.close()
                        stop()
                    }

                    override fun onError(camera: CameraDevice, error: Int) {
                        camera.close()
                        stop()
                    }
                }, h)
            } catch (_: CameraAccessException) {
                stopLocked()
            } catch (_: SecurityException) {
                stopLocked()
            } catch (_: Exception) {
                stopLocked()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun createSession(camera: CameraDevice, imageReader: ImageReader, h: Handler) {
        try {
            val request = camera.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW)
            request.addTarget(imageReader.surface)
            camera.createCaptureSession(
                listOf(imageReader.surface),
                object : CameraCaptureSession.StateCallback() {
                    override fun onConfigured(s: CameraCaptureSession) {
                        synchronized(lock) {
                            if (!running) {
                                try { s.close() } catch (_: Exception) {}
                                return
                            }
                            session = s
                        }
                        try {
                            s.setRepeatingRequest(request.build(), null, h)
                        } catch (_: Exception) {
                            stop()
                        }
                    }

                    override fun onConfigureFailed(s: CameraCaptureSession) {
                        stop()
                    }
                },
                h
            )
        } catch (_: Exception) {
            stop()
        }
    }

    private fun rotationDegrees(): Int {
        val rotation = try {
            @Suppress("DEPRECATION")
            activity.windowManager.defaultDisplay.rotation
        } catch (_: Exception) {
            Surface.ROTATION_0
        }
        val device = when (rotation) {
            Surface.ROTATION_90 -> 90
            Surface.ROTATION_180 -> 180
            Surface.ROTATION_270 -> 270
            else -> 0
        }
        // Front camera: ML Kit's documented compensation.
        return (sensorOrientation + device) % 360
    }

    private fun onFrame(r: ImageReader) {
        val image = try { r.acquireLatestImage() } catch (_: Exception) { null } ?: return
        val now = SystemClock.elapsedRealtime()
        val det = detector
        if (!running || busy || det == null || now - lastFrameAt < intervalMs) {
            try { image.close() } catch (_: Exception) {}
            return
        }
        busy = true
        lastFrameAt = now
        val started = now
        try {
            val input = InputImage.fromMediaImage(image, rotationDegrees())
            det.process(input)
                .addOnSuccessListener { faces ->
                    val face = faces.maxByOrNull { it.boundingBox.width() * it.boundingBox.height() }
                    val event: Map<String, Any> = if (face == null) {
                        mapOf("type" to "eyes", "face" to false, "closed" to 0.0)
                    } else {
                        val left = face.leftEyeOpenProbability
                        val right = face.rightEyeOpenProbability
                        val open = when {
                            left != null && right != null -> (left + right) / 2f
                            left != null -> left
                            right != null -> right
                            else -> 1f   // eyes could not be read: do not claim "closed"
                        }
                        mapOf("type" to "eyes", "face" to true, "closed" to (1f - open).coerceIn(0f, 1f).toDouble())
                    }
                    if (running) emitter?.invoke(event)
                }
                .addOnCompleteListener {
                    try { image.close() } catch (_: Exception) {}
                    // Slow phone: if one frame takes more than 1 s, wait longer between frames.
                    if (SystemClock.elapsedRealtime() - started > 1000L) {
                        intervalMs = (intervalMs * 2).coerceAtMost(MAX_INTERVAL_MS)
                    }
                    busy = false
                }
        } catch (_: Exception) {
            try { image.close() } catch (_: Exception) {}
            busy = false
        }
    }

    override fun stop() {
        synchronized(lock) { stopLocked() }
    }

    private fun stopLocked() {
        running = false
        emitter = null
        try { session?.close() } catch (_: Exception) {}
        session = null
        try { device?.close() } catch (_: Exception) {}
        device = null
        try { reader?.close() } catch (_: Exception) {}
        reader = null
        try { detector?.close() } catch (_: Exception) {}
        detector = null
        try { thread?.quitSafely() } catch (_: Exception) {}
        thread = null
        handler = null
        busy = false
    }

    fun release() = stop()
}
