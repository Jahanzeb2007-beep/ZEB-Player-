package com.zeb.player.adaptive

import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Fallback brain. Used only when libzeb_brain.so (Rust) cannot be loaded, for example on an
 * unexpected CPU type. It follows the SAME rules and tables as the Rust brain but has no chip
 * database and a simpler governor, so the app still adapts correctly to RAM, cores, Android
 * version, heat, battery and memory pressure.
 *
 * Pure Kotlin (no Android classes): it is unit-tested on a normal PC in CI.
 */
internal class KotlinBrain {

    // ---- simple governor (same idea as the Rust one) ----
    private var level = 0
    private var badStreak = 0
    private var lastChangeMs = -1_000_000L
    private var goodSinceMs = -1L
    private var lastSeq = 0L

    @Synchronized
    fun reset() {
        level = 0; badStreak = 0; lastChangeMs = -1_000_000L; goodSinceMs = -1L; lastSeq = 0L
    }

    @Synchronized
    fun decide(s: Map<String, String>): Decision {
        fun i(k: String, d: Int = 0) = s[k]?.trim()?.toIntOrNull() ?: d
        fun b(k: String) = s[k] == "1" || s[k] == "true"

        val api = i("api")
        val ram = i("ram_total_mb")
        val cores = i("cores")
        val khz = i("cpu_max_khz")
        val bench = i("bench", -1)
        val reasons = ArrayList<String>()
        reasons.add("kotlin_fallback")

        // ---- static score ----
        val ramPts = interp(RAM_TABLE, if (ram > 0) ram.toFloat() else 3072f)
        val corePts = interp(CORE_TABLE, if (cores > 0) cores.toFloat() else 4f)
        val freqPts = if (khz > 0) (((khz / 1_000_000f) - 0.8f) / 2.6f * 100f).coerceIn(0f, 100f) else 40f
        val cpuPts = 0.55f * freqPts + 0.45f * corePts
        val apiPts = if (api > 0) ((api - 21) / 13f * 100f).coerceIn(0f, 100f) else 50f
        var score = 0.50f * ramPts + 0.35f * cpuPts + 0.15f * apiPts
        if (bench >= 0) score += ((bench - score) * 0.2f).coerceIn(-8f, 8f)
        val abis = s["abis"] ?: s["abi"] ?: ""
        if (abis.isNotEmpty() && !abis.contains("64")) { score -= 6f; reasons.add("32bit_only") }
        if (b("low_ram")) { score = min(score, 30f); reasons.add("android_go") }
        if (ram in 1..1099) { score = min(score, 18f); reasons.add("tiny_ram") }
        val sc = score.roundToInt().coerceIn(0, 100)
        val tier = when {
            sc < 20 -> 0
            sc < 40 -> 1
            sc < 60 -> 2
            sc < 80 -> 3
            else -> 4
        }

        // ---- live pressure ----
        val thermal = i("thermal")
        var heat = when (thermal) { 0, 1 -> 0; 2 -> 1; 3 -> 2; else -> 3 }
        val temp = i("temp_c10", -1)
        if (heat == 0 && (api == 0 || api < 29) && temp >= 0) heat = if (temp >= 450) 2 else if (temp >= 420) 1 else 0
        var pressure = heat
        if (heat >= 2) reasons.add("very_hot") else if (heat == 1) reasons.add("hot")
        if (b("power_save")) { pressure++; reasons.add("power_save") }
        val battery = i("battery_pct", -1)
        if (battery in 0..15 && !b("charging")) { pressure++; reasons.add("low_battery") }
        val mem = i("mem_pressure")
        if (mem == 1) { pressure++; reasons.add("mem_pressure") } else if (mem >= 2) { pressure += 2; reasons.add("mem_pressure") }
        val avail = i("ram_avail_mb")
        if (avail in 1..249) { pressure++; reasons.add("tight_ram") }
        pressure = min(pressure, 3)

        val afterPressure = max(0, tier - pressure)
        val refresh = i("refresh_hz")
        val budget = 10_000 / max(1, fps(afterPressure, refresh, pressure > 0))
        updateGovernor(
            nowMs = s["now_ms"]?.toLongOrNull() ?: 0L, valid = b("frames_valid"), seq = s["frame_seq"]?.toLongOrNull() ?: 0L,
            p95 = i("frame_p95_ms10"), drop = i("frame_drop_pct"), budget = budget, cap = min(afterPressure, 3),
        )
        if (level > 0) reasons.add("governor_down")

        val eff = max(0, afterPressure - level)
        val constrained = pressure > 0 || level > 0

        var imageCache = IMAGE_CACHE[eff]
        var demux = DEMUX[eff]
        var readahead = READAHEAD[eff]
        var vlc = VLC[eff]
        if (avail > 0) { imageCache = min(imageCache, max(4, avail / 6)); demux = min(demux, max(16, avail / 4)) }
        if (mem > 0 || avail in 1..299) { demux = 16; readahead = 8; vlc = 800 }

        var threads = DECODE_THREADS[eff]
        if (cores > 0) {
            val maxT = max(1, cores - 1)
            threads = if (threads == 0 && cores <= 4) min(maxT, 3) else if (threads > 0) min(threads, maxT) else threads
        }
        val thermalNow = thermal

        val v = LinkedHashMap<String, String>()
        v["brain"] = "kotlin-1.0.0"
        v["tier"] = tier.toString(); v["tier_name"] = NAMES[tier]
        v["eff_tier"] = eff.toString(); v["eff_tier_name"] = NAMES[eff]
        v["score"] = sc.toString(); v["confidence"] = (if (ram > 0) 35 else 20).toString()
        v["matched"] = "none"; v["soc_class"] = "-1"
        v["quality"] = (sc - 12 * (pressure + level)).coerceIn(0, 100).toString()
        v["governor_level"] = level.toString(); v["pressure_steps"] = pressure.toString()
        v["target_fps"] = fps(eff, refresh, constrained).toString()
        v["frame_pacing_fps"] = (if (eff <= 1 || (constrained && eff <= 2)) 30 else 60).toString()
        v["anim_scale_pct"] = ANIM[eff].toString()
        v["effects"] = EFFECTS[eff].toString()
        v["image_cache_mb"] = imageCache.toString()
        v["thumb_px"] = THUMB[eff].toString()
        v["list_prefetch"] = PREFETCH[eff].toString()
        v["decode_threads"] = threads.toString()
        v["demux_mb"] = demux.toString()
        v["readahead_s"] = readahead.toString()
        v["audio_buffer_s"] = "1.0"
        v["vlc_caching_ms"] = vlc.toString()
        v["fast_decode"] = (if (eff == 0 || thermalNow >= 3 || (constrained && tier <= 1)) "1" else "0")
        v["prefer_light_engine"] = (if (eff <= 1 || constrained) "1" else "0")
        v["visualizer_fps"] = VIS_FPS[eff].toString()
        v["bg_workers"] = BG_WORKERS[eff].toString()
        v["reasons"] = reasons.joinToString(",")
        return Decision(v, "kotlin")
    }

    private fun updateGovernor(nowMs: Long, valid: Boolean, seq: Long, p95: Int, drop: Int, budget: Int, cap: Int) {
        if (nowMs < lastChangeMs) { lastChangeMs = -1_000_000L; goodSinceMs = -1L }
        if (level > cap) level = cap
        if (!valid || budget <= 0) return
        if (seq != 0L && seq == lastSeq) return
        lastSeq = seq
        val bad = p95.toLong() * 2 > budget.toLong() * 3 || drop >= 12
        val good = p95.toLong() * 100 <= budget.toLong() * 115 && drop <= 3
        if (bad) {
            goodSinceMs = -1; badStreak++
            if (badStreak >= 2 && level < cap && nowMs - lastChangeMs >= 4_000) { level++; lastChangeMs = nowMs; badStreak = 0 }
        } else if (good) {
            badStreak = 0
            if (goodSinceMs < 0) goodSinceMs = nowMs
            if (level > 0 && nowMs - goodSinceMs >= 30_000 && nowMs - lastChangeMs >= 30_000) {
                level--; lastChangeMs = nowMs; goodSinceMs = nowMs
            }
        } else { badStreak = 0; goodSinceMs = -1 }
    }

    private fun fps(effTier: Int, refreshHz: Int, constrained: Boolean): Int {
        val refresh = if (refreshHz >= 24) refreshHz else 60
        val base = when (effTier) { 0, 1 -> 30; 2, 3 -> 60; else -> refresh.coerceIn(60, 120) }
        val capped = if (constrained && base > 60) 60 else base
        return min(capped, max(refresh, 30)).coerceAtLeast(24)
    }

    private fun interp(t: Array<FloatArray>, x: Float): Float {
        if (x <= t[0][0]) return t[0][1]
        for (n in 1 until t.size) {
            if (x <= t[n][0]) {
                val (x0, y0) = t[n - 1][0] to t[n - 1][1]
                val (x1, y1) = t[n][0] to t[n][1]
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
            }
        }
        return t[t.size - 1][1]
    }

    private companion object {
        val NAMES = arrayOf("nano", "low", "mid", "high", "flagship")
        val RAM_TABLE = arrayOf(
            floatArrayOf(512f, 2f), floatArrayOf(1024f, 8f), floatArrayOf(2048f, 22f), floatArrayOf(3072f, 36f),
            floatArrayOf(4096f, 48f), floatArrayOf(6144f, 64f), floatArrayOf(8192f, 76f),
            floatArrayOf(12288f, 88f), floatArrayOf(16384f, 96f),
        )
        val CORE_TABLE = arrayOf(
            floatArrayOf(1f, 0f), floatArrayOf(2f, 8f), floatArrayOf(4f, 28f), floatArrayOf(6f, 45f),
            floatArrayOf(8f, 58f), floatArrayOf(10f, 70f), floatArrayOf(12f, 80f),
        )
        val ANIM = intArrayOf(40, 65, 85, 100, 100)
        val EFFECTS = intArrayOf(0, 0, 1, 2, 3)
        val IMAGE_CACHE = intArrayOf(6, 12, 24, 48, 96)
        val THUMB = intArrayOf(96, 128, 160, 240, 320)
        val PREFETCH = intArrayOf(4, 8, 12, 20, 32)
        val DECODE_THREADS = intArrayOf(1, 2, 3, 4, 0)
        val DEMUX = intArrayOf(16, 24, 64, 96, 128)
        val READAHEAD = intArrayOf(8, 10, 20, 25, 30)
        val VLC = intArrayOf(800, 1000, 1500, 1800, 2000)
        val VIS_FPS = intArrayOf(15, 20, 30, 45, 60)
        val BG_WORKERS = intArrayOf(1, 1, 2, 3, 4)
    }
}
