package com.zeb.player.adaptive

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter door: MethodChannel "zeb/adaptive".
 *
 *   getDecision        -> Map   every setting (numbers as Int, flags as Boolean)
 *   getPlaybackTuning  -> Map   same field names as the Dart PlaybackTuning class
 *   reportFrames       {p95Ms10:int, dropPct:int}   real frame timings from Dart
 *   refresh            -> true
 *   getSignals         -> String   what the brain was given (for logs)
 *   selfTest           -> String   native self-test report
 *
 * Pushes "decisionChanged" (a Map) to Dart whenever any setting changes.
 */
object AdaptiveChannel {
    const val NAME = "zeb/adaptive"

    private var channel: MethodChannel? = null
    private var listener: ((Decision) -> Unit)? = null

    /** Call once from configureFlutterEngine: `AdaptiveChannel.register(this, flutterEngine.dartExecutor.binaryMessenger, "zeb/adaptive")`. */
    fun register(context: Context, messenger: BinaryMessenger, channelName: String = NAME) {
        unregister()
        ZebAdaptive.init(context)
        val ch = MethodChannel(messenger, channelName)
        ch.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getDecision" -> result.success(ZebAdaptive.current().toFlutterMap())
                    "getPlaybackTuning" -> result.success(ZebAdaptive.current().toPlaybackTuning())
                    "reportFrames" -> {
                        val p95 = (call.argument<Number>("p95Ms10") ?: 0).toInt()
                        val drop = (call.argument<Number>("dropPct") ?: 0).toInt()
                        ZebAdaptive.reportFrames(p95, drop)
                        result.success(true)
                    }
                    "refresh" -> { ZebAdaptive.refresh(); result.success(true) }
                    "getSignals" -> result.success(ZebAdaptive.lastSignals())
                    "selfTest" -> result.success(ZebAdaptive.selfTestReport())
                    else -> result.notImplemented()
                }
            } catch (e: Throwable) {
                // never let an adaptive problem become an app problem: answer with the safe default
                if (call.method == "getDecision") result.success(Decision.safeDefault().toFlutterMap())
                else if (call.method == "getPlaybackTuning") result.success(Decision.safeDefault().toPlaybackTuning())
                else result.error("zeb_adaptive", e.message, null)
            }
        }
        val l: (Decision) -> Unit = { d ->
            try { ch.invokeMethod("decisionChanged", d.toFlutterMap()) } catch (_: Throwable) {}
        }
        ZebAdaptive.addListener(l)
        channel = ch
        listener = l
    }

    fun unregister() {
        listener?.let { ZebAdaptive.removeListener(it) }
        channel?.setMethodCallHandler(null)
        listener = null
        channel = null
    }
}
