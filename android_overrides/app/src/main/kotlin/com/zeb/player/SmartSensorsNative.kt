package com.zeb.player

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.ArrayDeque
import java.util.Arrays
import kotlin.math.sqrt

/**
 * Optional camera implementation supplied by the camera feature.
 * This class does not implement camera processing itself.
 */
interface CameraPart {
    fun hasPermission(): Boolean
    fun request(cb: (Boolean) -> Unit)
    fun start(sampleMs: Int, emit: (Map<String, Any>) -> Unit)
    fun stop()
}

/**
 * Optional edge color capture implementation supplied by the edge feature.
 */
interface EdgePart {
    /** Answers through [callback] (any thread). Never blocks the caller. */
    fun captureEdges(
        left: Int,
        top: Int,
        right: Int,
        bottom: Int,
        callback: (List<Int>?) -> Unit
    )
}

class SmartSensorsNative(
    private val activity: Activity,
    flutterEngine: FlutterEngine,
    private val cameraPart: CameraPart? = null,
    private val edgePart: EdgePart? = null
) : SensorEventListener, EventChannel.StreamHandler {

    companion object {
        private const val CHANNEL = "zeb/smart"
        private const val EVENTS_CHANNEL = "zeb/smart_events"
        private const val MIC_PERMISSION_REQUEST = 7421

        private const val SAMPLE_RATE = 8000
        private const val AUDIO_BUFFER_SAMPLES = 512
        private const val DEFAULT_SAMPLE_MS = 1000
        private const val MOTION_WINDOW_MS = 3000L
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    private val methodChannel = MethodChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        CHANNEL
    )

    private val eventChannel = EventChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        EVENTS_CHANNEL
    )

    private val sensorManager =
        activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager

    private val accelerometer: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)

    private var eventSink: EventChannel.EventSink? = null

    private var motionEnabled = false
    private var micEnabled = false
    private var cameraEnabled = false

    private var sampleMs = DEFAULT_SAMPLE_MS
    private var lastMotionEmit = 0L

    private data class MotionSample(
        val time: Long,
        val magnitude: Double
    )

    private val motionSamples = ArrayDeque<MotionSample>()

    private var audioRecord: AudioRecord? = null
    private var audioThread: Thread? = null

    @Volatile
    private var audioRunning = false

    private var pendingMicPermission: MethodChannel.Result? = null

    init {
        methodChannel.setMethodCallHandler(::handleMethodCall)
        eventChannel.setStreamHandler(this)
    }

    private fun handleMethodCall(
        call: MethodCall,
        result: MethodChannel.Result
    ) {
        when (call.method) {
            "permissionStatus" -> {
                val kind = call.argument<String>("kind")

                when (kind) {
                    "mic" -> result.success(hasMicPermission())
                    "camera" -> result.success(
                        cameraPart?.hasPermission() ?: false
                    )
                    else -> result.success(false)
                }
            }

            "requestPermission" -> {
                val kind = call.argument<String>("kind")

                when (kind) {
                    "mic" -> requestMicPermission(result)
                    "camera" -> {
                        val camera = cameraPart
                        if (camera == null) {
                            result.success(false)
                        } else if (camera.hasPermission()) {
                            result.success(true)
                        } else {
                            camera.request { granted ->
                                mainHandler.post {
                                    result.success(granted)
                                }
                            }
                        }
                    }
                    else -> result.success(false)
                }
            }

            "startSensors" -> {
                val motion = call.argument<Boolean>("motion") ?: false
                val mic = call.argument<Boolean>("mic") ?: false
                val camera = call.argument<Boolean>("camera") ?: false
                val requestedSampleMs =
                    call.argument<Int>("sampleMs") ?: DEFAULT_SAMPLE_MS

                startSensors(
                    motion,
                    mic,
                    camera,
                    requestedSampleMs
                )

                result.success(null)
            }

            "stopSensors" -> {
                stopSensors()
                result.success(null)
            }

            "captureEdges" -> {
                val left = call.argument<Int>("left") ?: 0
                val top = call.argument<Int>("top") ?: 0
                val right = call.argument<Int>("right") ?: 0
                val bottom = call.argument<Int>("bottom") ?: 0

                val part = edgePart
                if (part == null) {
                    result.success(null)
                } else {
                    var answered = false
                    val answer: (List<Int>?) -> Unit = { colors ->
                        mainHandler.post {
                            if (!answered) {
                                answered = true
                                try {
                                    result.success(colors)
                                } catch (_: Throwable) {
                                }
                            }
                        }
                    }
                    try {
                        part.captureEdges(left, top, right, bottom, answer)
                    } catch (_: Throwable) {
                        answer(null)
                    }
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun hasMicPermission(): Boolean {
        return if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            true
        } else {
            activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
                PackageManager.PERMISSION_GRANTED
        }
    }

    private fun requestMicPermission(result: MethodChannel.Result) {
        if (hasMicPermission()) {
            result.success(true)
            return
        }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.success(true)
            return
        }

        if (pendingMicPermission != null) {
            result.success(false)
            return
        }

        pendingMicPermission = result

        try {
            activity.requestPermissions(
                arrayOf(Manifest.permission.RECORD_AUDIO),
                MIC_PERMISSION_REQUEST
            )
        } catch (_: Exception) {
            pendingMicPermission = null
            result.success(false)
        }
    }

    /**
     * MainActivity must forward its permission callback here.
     */
    fun onRequestPermissionsResult(
        code: Int,
        perms: Array<out String>,
        results: IntArray
    ) {
        if (code != MIC_PERMISSION_REQUEST) return

        val granted = hasMicPermission()
        val result = pendingMicPermission

        pendingMicPermission = null

        if (result != null) {
            mainHandler.post {
                result.success(granted)
            }
        }
    }

    private fun startSensors(
        motion: Boolean,
        mic: Boolean,
        camera: Boolean,
        requestedSampleMs: Int
    ) {
        stopSensors()

        sampleMs = requestedSampleMs.coerceIn(500, 10000)

        motionEnabled = motion
        micEnabled = mic && hasMicPermission()
        cameraEnabled = camera &&
            (cameraPart?.hasPermission() == true)

        if (motionEnabled) {
            startMotion()
        }

        if (micEnabled) {
            startMicrophone()
        }

        if (cameraEnabled) {
            // The camera part is SmartCameraNative, handed in by MainActivity.
            // It stays null when the camera feature is not attached, and then nothing runs here.
            cameraPart?.start(sampleMs) { event ->
                emitEvent(event)
            }
        }
    }

    private fun startMotion() {
        val sensor = accelerometer ?: return

        synchronized(motionSamples) {
            motionSamples.clear()
        }

        lastMotionEmit = 0L

        sensorManager.registerListener(
            this,
            sensor,
            SensorManager.SENSOR_DELAY_NORMAL
        )
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (!motionEnabled || event == null) return
        if (event.sensor.type != Sensor.TYPE_ACCELEROMETER) return

        val x = event.values[0].toDouble()
        val y = event.values[1].toDouble()
        val z = event.values[2].toDouble()

        val magnitude = sqrt(x * x + y * y + z * z)
        val now = SystemClock.elapsedRealtime()

        synchronized(motionSamples) {
            motionSamples.addLast(
                MotionSample(now, magnitude)
            )

            while (
                motionSamples.isNotEmpty() &&
                now - motionSamples.first.time > MOTION_WINDOW_MS
            ) {
                motionSamples.removeFirst()
            }
        }

        if (lastMotionEmit != 0L &&
            now - lastMotionEmit < sampleMs
        ) {
            return
        }

        lastMotionEmit = now

        val variance = calculateMotionVariance()

        emitEvent(
            mapOf(
                "t" to "motion",
                "still" to (variance < 0.02),
                "level" to variance
            )
        )
    }

    private fun calculateMotionVariance(): Double {
        val values = synchronized(motionSamples) {
            motionSamples.map { it.magnitude }
        }

        if (values.size < 2) return 0.0

        val mean = values.average()

        var sum = 0.0

        for (value in values) {
            val difference = value - mean
            sum += difference * difference
        }

        return (sum / values.size).coerceAtLeast(0.0)
    }

    override fun onAccuracyChanged(
        sensor: Sensor?,
        accuracy: Int
    ) {
        // No action needed.
    }

    private fun startMicrophone() {
        if (!hasMicPermission()) return

        val minimumBuffer = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )

        if (minimumBuffer <= 0) return

        val bufferBytes = maxOf(
            minimumBuffer,
            AUDIO_BUFFER_SAMPLES * 2
        )

        var recorder: AudioRecord? = null

        try {
            recorder = AudioRecord(
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                bufferBytes
            )

            if (recorder.state != AudioRecord.STATE_INITIALIZED) {
                recorder.release()
                recorder = null
            }
        } catch (_: Exception) {
            try {
                recorder?.release()
            } catch (_: Exception) {
                // Ignore release errors.
            }
            recorder = null
        }

        // Fall back to MIC when VOICE_RECOGNITION is unavailable.
        if (recorder == null) {
            try {
                recorder = AudioRecord(
                    MediaRecorder.AudioSource.MIC,
                    SAMPLE_RATE,
                    AudioFormat.CHANNEL_IN_MONO,
                    AudioFormat.ENCODING_PCM_16BIT,
                    bufferBytes
                )

                if (recorder.state != AudioRecord.STATE_INITIALIZED) {
                    recorder.release()
                    recorder = null
                }
            } catch (_: Exception) {
                try {
                    recorder?.release()
                } catch (_: Exception) {
                    // Ignore release errors.
                }
                recorder = null
            }
        }

        val activeRecorder = recorder ?: return

        try {
            activeRecorder.startRecording()

            if (activeRecorder.recordingState !=
                AudioRecord.RECORDSTATE_RECORDING
            ) {
                activeRecorder.release()
                return
            }
        } catch (_: Exception) {
            try {
                activeRecorder.release()
            } catch (_: Exception) {
                // Ignore release errors.
            }
            return
        }

        audioRecord = activeRecorder
        audioRunning = true

        val thread = Thread(
            {
                readMicrophone(activeRecorder)
            },
            "ZebSmartMic"
        )

        audioThread = thread
        thread.start()
    }

    private fun readMicrophone(recorder: AudioRecord) {
        val buffer = ShortArray(AUDIO_BUFFER_SAMPLES)

        var squareSum = 0.0
        var sampleCount = 0
        var lastEmit = SystemClock.elapsedRealtime()

        try {
            while (audioRunning && !Thread.currentThread().isInterrupted) {
                val count = recorder.read(
                    buffer,
                    0,
                    buffer.size
                )

                if (count > 0) {
                    for (index in 0 until count) {
                        val value = buffer[index].toDouble()
                        squareSum += value * value
                    }

                    sampleCount += count
                }

                // Audio samples are discarded immediately.
                Arrays.fill(buffer, 0.toShort())

                val now = SystemClock.elapsedRealtime()

                if (now - lastEmit >= sampleMs) {
                    val db = calculateDb(squareSum, sampleCount)

                    squareSum = 0.0
                    sampleCount = 0
                    lastEmit = now

                    emitEvent(
                        mapOf(
                            "t" to "mic",
                            "db" to db
                        )
                    )
                }

                if (count < 0) break
            }
        } catch (_: Exception) {
            // Stop quietly if the recorder becomes unavailable.
        } finally {
            Arrays.fill(buffer, 0.toShort())
        }
    }

    private fun calculateDb(
        squareSum: Double,
        sampleCount: Int
    ): Double {
        if (sampleCount <= 0 || squareSum <= 0.0) {
            return 0.0
        }

        val rms = sqrt(squareSum / sampleCount)

        if (rms <= 0.0) return 0.0

        val rawDb = 20.0 * kotlin.math.log10(rms / 32768.0)

        return (rawDb + 90.0).coerceIn(0.0, 90.0)
    }

    private fun emitEvent(event: Map<String, Any>) {
        mainHandler.post {
            eventSink?.success(event)
        }
    }

    private fun stopMicrophone() {
        audioRunning = false

        val thread = audioThread
        audioThread = null

        val recorder = audioRecord
        audioRecord = null

        try {
            recorder?.stop()
        } catch (_: Exception) {
            // Recorder may already be stopped.
        }

        thread?.interrupt()

        if (thread != null && thread !== Thread.currentThread()) {
            try {
                thread.join(500)
            } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
            }
        }

        try {
            recorder?.release()
        } catch (_: Exception) {
            // Ignore release errors.
        }
    }

    private fun stopSensors() {
        motionEnabled = false
        micEnabled = false

        try {
            sensorManager.unregisterListener(this)
        } catch (_: Exception) {
            // Ignore unregister errors.
        }

        synchronized(motionSamples) {
            motionSamples.clear()
        }

        stopMicrophone()

        if (cameraEnabled) {
            try {
                cameraPart?.stop()
            } catch (_: Exception) {
                // Ignore camera stop errors.
            }
        }

        cameraEnabled = false
        lastMotionEmit = 0L
    }

    /**
     * MainActivity must call this from onPause().
     */
    fun onPause() {
        stopSensors()
    }

    /**
     * Sensors are deliberately not restarted automatically.
     * Dart must acquire them again after the app resumes.
     */
    fun onResume() {
        // No automatic restart.
    }

    fun release() {
        stopSensors()

        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)

        val pending = pendingMicPermission
        pendingMicPermission = null

        if (pending != null) {
            mainHandler.post {
                pending.success(false)
            }
        }
    }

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
