package com.zeb.player

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Room-light reader for the automatic Eye Comfort shades (no permission needed).
 *
 * The sensor runs ONLY while the player screen asks for it ("start") and stops by itself when the app
 * goes to the background ("stop" / [stop]). It uses the slowest sensor rate and sends a new value to Dart
 * at most once a second and only when the light changed by more than ~20 %, so it costs almost nothing.
 */
class AmbientLightNative(ctx: Context, engine: FlutterEngine) : SensorEventListener {
    private val sm = ctx.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
    private val sensor: Sensor? = try { sm?.getDefaultSensor(Sensor.TYPE_LIGHT) } catch (_: Throwable) { null }
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "zeb/light")
    private var running = false
    private var lastSent = -1f
    private var lastAt = 0L

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(sensor != null)
                "start" -> result.success(start())
                "stop" -> { stop(); result.success(null) }
                else -> result.notImplemented()
            }
        }
    }

    private fun start(): Boolean {
        val s = sensor ?: return false
        if (running) return true
        return try {
            lastSent = -1f
            running = sm?.registerListener(this, s, SensorManager.SENSOR_DELAY_NORMAL) == true
            running
        } catch (_: Throwable) { false }
    }

    fun stop() {
        if (!running) return
        running = false
        try { sm?.unregisterListener(this) } catch (_: Throwable) {}
    }

    fun release() {
        stop()
        channel.setMethodCallHandler(null)
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type != Sensor.TYPE_LIGHT || event.values.isEmpty()) return
        val lux = event.values[0]
        val now = SystemClock.elapsedRealtime()
        if (now - lastAt < 1000) return
        val changed = lastSent < 0f || Math.abs(lux - lastSent) > Math.max(2f, lastSent * 0.2f)
        if (!changed) return
        lastSent = lux
        lastAt = now
        try { channel.invokeMethod("lux", lux.toDouble()) } catch (_: Throwable) {}
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
