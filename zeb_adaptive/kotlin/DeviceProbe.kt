package com.zeb.player.adaptive

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import android.view.WindowManager

/**
 * Collects everything Android itself can tell us (no permission needed) and merges it with what the
 * C++ probe found. Android's own values win for identity, memory, battery and heat; the C++ values
 * fill in what Android does not expose (core frequencies, chip names on older versions).
 * Every read is wrapped: a failure only means "unknown".
 */
internal object DeviceProbe {

    fun collect(ctx: Context, nativeText: String, extra: Map<String, String>): String {
        val m = SignalText.parse(nativeText)
        fun put(k: String, v: String?) { if (!v.isNullOrBlank()) m[k] = v.trim() }

        put("api", Build.VERSION.SDK_INT.toString())
        try {
            val abis = Build.SUPPORTED_ABIS
            if (abis.isNotEmpty()) { put("abi", abis[0]); put("abis", abis.joinToString(",")) }
        } catch (_: Throwable) {}
        put("hardware", Build.HARDWARE)
        put("board", Build.BOARD)
        put("model", Build.MODEL)
        put("manufacturer", Build.MANUFACTURER)
        put("brand", Build.BRAND)
        if (Build.VERSION.SDK_INT >= 31) {
            try { put("soc_model", Build.SOC_MODEL); put("soc_vendor", Build.SOC_MANUFACTURER) } catch (_: Throwable) {}
        }

        // memory
        try {
            val am = ctx.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            val mi = ActivityManager.MemoryInfo()
            am.getMemoryInfo(mi)
            if (mi.totalMem > 0) put("ram_total_mb", (mi.totalMem / (1024L * 1024L)).toString())
            if (mi.availMem > 0) put("ram_avail_mb", (mi.availMem / (1024L * 1024L)).toString())
            if (Build.VERSION.SDK_INT >= 19 && am.isLowRamDevice) m["low_ram"] = "1"
        } catch (_: Throwable) {}

        // cores: the C++ probe counts all cores the kernel knows; fall back to the online count
        if (!m.containsKey("cores")) {
            try { put("cores", Runtime.getRuntime().availableProcessors().toString()) } catch (_: Throwable) {}
        }

        // battery (sticky broadcast, no receiver needed)
        try {
            val b: Intent? = ctx.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            if (b != null) {
                val level = b.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
                val scale = b.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
                if (level >= 0 && scale > 0) put("battery_pct", (level * 100 / scale).toString())
                val st = b.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
                m["charging"] = if (st == BatteryManager.BATTERY_STATUS_CHARGING || st == BatteryManager.BATTERY_STATUS_FULL) "1" else "0"
                val t = b.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, -1) // tenths of a degree C
                val old = m["temp_c10"]?.toIntOrNull() ?: -1
                if (t in 100..900 && t > old) m["temp_c10"] = t.toString()
            }
        } catch (_: Throwable) {}

        // power saver and official thermal status
        try {
            val pm = ctx.getSystemService(Context.POWER_SERVICE) as PowerManager
            m["power_save"] = if (pm.isPowerSaveMode) "1" else "0"
            if (Build.VERSION.SDK_INT >= 29) put("thermal", pm.currentThermalStatus.toString())
        } catch (_: Throwable) {}

        // display refresh rate
        try {
            val wm = ctx.getSystemService(Context.WINDOW_SERVICE) as WindowManager
            @Suppress("DEPRECATION")
            val hz = wm.defaultDisplay.refreshRate
            if (hz >= 24f) put("refresh_hz", Math.round(hz).toString())
        } catch (_: Throwable) {}

        for ((k, v) in extra) put(k, v)
        return SignalText.build(m)
    }
}
