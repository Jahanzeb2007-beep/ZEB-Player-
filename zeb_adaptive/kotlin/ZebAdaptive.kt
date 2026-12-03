package com.zeb.player.adaptive

import android.app.Activity
import android.app.Application
import android.content.BroadcastReceiver
import android.content.ComponentCallbacks2
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.ScheduledThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * ZEB Adaptive: makes the app fit THIS phone, and keeps fitting it.
 *
 * Usage (see README): `ZebAdaptive.init(applicationContext)` once, then read `ZebAdaptive.current()`
 * whenever a setting is needed. It never blocks the main thread, never throws, never needs the network.
 *
 *  - start:   the last stored decision is available immediately; a fresh one follows in the background
 *  - live:    heat, battery saver, low battery and memory pressure lower quality temporarily
 *  - feedback: real frame timings (reportFrames) correct any wrong guess about the hardware
 *  - updates: when Android is updated the stored numbers are discarded and re-measured by itself
 */
object ZebAdaptive {

    /** Called on the main thread whenever any setting changes. */
    private val listeners = CopyOnWriteArrayList<(Decision) -> Unit>()

    private const val NATIVE_REPROBE_MS = 30_000L
    private const val MEM_PRESSURE_HOLD_MS = 60_000L

    @Volatile private var app: Context? = null
    @Volatile private var store: AdaptiveStore? = null
    @Volatile private var current: Decision = Decision.safeDefault()
    @Volatile private var lastSignals: String = ""

    private val pending = AtomicBoolean(false)
    private val fallbackBrain = KotlinBrain()
    private val mainHandler = Handler(Looper.getMainLooper())

    private val exec = ScheduledThreadPoolExecutor(1) { r ->
        Thread(r, "zeb-adaptive").apply { isDaemon = true; priority = Thread.MIN_PRIORITY }
    }

    // live inputs (written from any thread, read by the worker)
    @Volatile private var bench = -1
    @Volatile private var memPressure = 0
    @Volatile private var memPressureUntil = 0L
    @Volatile private var framesFresh = false
    @Volatile private var frameP95 = 0
    @Volatile private var frameDrop = 0
    @Volatile private var frameSeq = 0L
    private var nativeText = ""
    private var nativeAt = -NATIVE_REPROBE_MS

    // -------------------------------------------------------------------------------------
    // public API
    // -------------------------------------------------------------------------------------

    /** Call once, as early as you like (Application.onCreate or MainActivity). Cheap and idempotent. */
    fun init(context: Context) {
        synchronized(this) {
            if (app != null) return
            app = context.applicationContext
        }
        val a = app ?: return
        try {
            val st = AdaptiveStore(a)
            store = st
            st.lastDecision()?.let { current = it }

            // Android updated (or first run): throw away anything measured on the old system
            val fp = fingerprint()
            if (st.fingerprint() != fp) {
                st.saveFingerprint(fp)
                NativeBridge.reset()
                fallbackBrain.reset()
                bench = -1
            } else {
                bench = st.bench()
            }
        } catch (_: Throwable) {}

        try { registerSystemListeners(a) } catch (_: Throwable) {}
        schedule { refreshNow() }
        exec.schedule({ safely { maybeBench() } }, 8, TimeUnit.SECONDS)
    }

    /** The latest decision. Never null, never blocks. */
    fun current(): Decision = current

    fun addListener(l: (Decision) -> Unit) { listeners.addIfAbsent(l) }
    fun removeListener(l: (Decision) -> Unit) { listeners.remove(l) }

    /** Ask for a fresh decision (coalesced: many calls in a row cost one refresh). */
    fun refresh() { requestRefresh() }

    /**
     * Feed the real frame timings of the app (Flutter: SchedulerBinding timings), once per window of
     * roughly 60-120 frames. p95Ms10 = 95th percentile frame time in tenths of a millisecond.
     */
    fun reportFrames(p95Ms10: Int, dropPct: Int) {
        frameP95 = p95Ms10.coerceIn(0, 100_000)
        frameDrop = dropPct.coerceIn(0, 100)
        frameSeq += 1
        framesFresh = true
        requestRefresh()
    }

    /** The exact signal text last given to the brain (for logs and bug reports). */
    fun lastSignals(): String = lastSignals

    /** Built-in checks of the native layer, for the CI matrix and for support. */
    fun selfTestReport(): String {
        val sb = StringBuilder()
        sb.append("sdk=").append(Build.VERSION.SDK_INT).append('\n')
        sb.append("lib_loaded=").append(if (NativeBridge.libLoaded) 1 else 0).append('\n')
        sb.append("brain_loaded=").append(if (NativeBridge.brainLoaded) 1 else 0).append('\n')
        sb.append("source=").append(current.source).append('\n')
        sb.append(NativeBridge.selfTest())
        return sb.toString()
    }

    // -------------------------------------------------------------------------------------
    // refresh pipeline (always on the worker thread)
    // -------------------------------------------------------------------------------------

    private fun schedule(block: () -> Unit) {
        try { exec.execute { safely(block) } } catch (_: Throwable) {}
    }

    private fun requestRefresh() {
        if (app == null) return
        if (pending.compareAndSet(false, true)) {
            schedule { pending.set(false); refreshNow() }
        }
    }

    private inline fun safely(block: () -> Unit) {
        try { block() } catch (_: Throwable) {}
    }

    private fun refreshNow() {
        val a = app ?: return
        val now = SystemClock.elapsedRealtime()
        if (memPressure > 0 && now > memPressureUntil) memPressure = 0

        if (now - nativeAt >= NATIVE_REPROBE_MS) {
            nativeText = NativeBridge.probe()
            nativeAt = now
        }

        val extra = LinkedHashMap<String, String>()
        extra["now_ms"] = now.toString()
        if (bench >= 0) extra["bench"] = bench.toString()
        if (memPressure > 0) extra["mem_pressure"] = memPressure.toString()
        if (framesFresh) {
            framesFresh = false
            extra["frames_valid"] = "1"
            extra["frame_p95_ms10"] = frameP95.toString()
            extra["frame_drop_pct"] = frameDrop.toString()
            extra["frame_seq"] = frameSeq.toString()
        }

        val signals = DeviceProbe.collect(a, nativeText, extra)
        lastSignals = signals

        val fromRust = NativeBridge.decide(signals)
        val d = if (fromRust.isNotEmpty()) Decision.parse(fromRust, "rust")
        else fallbackBrain.decide(SignalText.parse(signals))
        if (!d.values.containsKey("tier")) return // never publish a broken answer

        val changed = !d.sameSettingsAs(current)
        current = d
        if (changed) {
            safely { store?.saveDecision(d) }
            mainHandler.post { for (l in listeners) safely { l(d) } }
        }
    }

    /** One-time speed test (~10 ms), only when the phone is calm, on a background-priority thread. */
    private fun maybeBench() {
        if (bench >= 0 || !NativeBridge.libLoaded) return
        val d = current
        val calm = d.effTier >= d.tier && !d.reasons.contains("power_save") && !d.reasons.contains("low_battery")
        if (!calm) {
            exec.schedule({ safely { maybeBench() } }, 5, TimeUnit.MINUTES)
            return
        }
        try { Process.setThreadPriority(Process.THREAD_PRIORITY_BACKGROUND) } catch (_: Throwable) {}
        val score = NativeBridge.bench()
        if (score in 0..100) {
            bench = score
            safely { store?.saveBench(score) }
            requestRefresh()
        }
    }

    private fun fingerprint(): String = "${Build.FINGERPRINT}|${Build.VERSION.SDK_INT}|${Build.VERSION.INCREMENTAL}"

    // -------------------------------------------------------------------------------------
    // system listeners: everything that can change the decision wakes the worker
    // -------------------------------------------------------------------------------------

    private fun registerSystemListeners(a: Context) {
        val filter = IntentFilter().apply {
            addAction(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED)
            addAction(Intent.ACTION_BATTERY_LOW)
            addAction(Intent.ACTION_BATTERY_OKAY)
            addAction(Intent.ACTION_POWER_CONNECTED)
            addAction(Intent.ACTION_POWER_DISCONNECTED)
        }
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(c: Context?, i: Intent?) { requestRefresh() }
        }
        if (Build.VERSION.SDK_INT >= 33) a.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        else a.registerReceiver(receiver, filter)

        if (Build.VERSION.SDK_INT >= 29) {
            try {
                val pm = a.getSystemService(Context.POWER_SERVICE) as PowerManager
                pm.addThermalStatusListener(exec) { requestRefresh() }
            } catch (_: Throwable) {}
        }

        a.registerComponentCallbacks(object : ComponentCallbacks2 {
            override fun onTrimMemory(level: Int) { onTrim(level) }
            override fun onConfigurationChanged(newConfig: Configuration) { requestRefresh() }
            @Suppress("OVERRIDE_DEPRECATION")
            override fun onLowMemory() { onTrim(ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL) }
        })

        (a as? Application)?.registerActivityLifecycleCallbacks(object : Application.ActivityLifecycleCallbacks {
            override fun onActivityResumed(activity: Activity) { requestRefresh() }
            override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
            override fun onActivityStarted(activity: Activity) {}
            override fun onActivityPaused(activity: Activity) {}
            override fun onActivityStopped(activity: Activity) {}
            override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
            override fun onActivityDestroyed(activity: Activity) {}
        })
    }

    private fun onTrim(level: Int) {
        val p = when {
            level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL && level < ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN -> 2
            level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_MODERATE && level < ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL -> 1
            level >= ComponentCallbacks2.TRIM_MEMORY_BACKGROUND -> 1
            else -> 0
        }
        if (p == 0) return
        memPressure = maxOf(memPressure, p)
        memPressureUntil = SystemClock.elapsedRealtime() + MEM_PRESSURE_HOLD_MS
        requestRefresh()
        // let the pressure expire by itself
        exec.schedule({ safely { requestRefresh() } }, MEM_PRESSURE_HOLD_MS + 1_000, TimeUnit.MILLISECONDS)
    }
}
