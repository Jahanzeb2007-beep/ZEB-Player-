package com.zeb.player.adaptive

/**
 * The answer of the adaptive system: one device tier plus every setting the app should use right now.
 * Produced by the Rust brain, or by [KotlinBrain] when the native libraries cannot load.
 * Missing keys always return a safe default, so this class never throws.
 */
class Decision internal constructor(val values: Map<String, String>, val source: String) {

    fun int(key: String, def: Int = 0): Int = values[key]?.trim()?.toIntOrNull() ?: def
    fun str(key: String, def: String = ""): String = values[key] ?: def
    fun bool(key: String, def: Boolean = false): Boolean = values[key]?.let { it == "1" || it == "true" } ?: def
    fun float(key: String, def: Float = 0f): Float = values[key]?.trim()?.toFloatOrNull() ?: def

    /** 0 nano, 1 low, 2 mid, 3 high, 4 flagship: what the phone IS. */
    val tier: Int get() = int("tier", 1)

    /** Tier right now: lower than [tier] while the phone is hot, saving battery, low on memory or stuttering. */
    val effTier: Int get() = int("eff_tier", tier)
    val quality: Int get() = int("quality", 50)
    val targetFps: Int get() = int("target_fps", 60)
    val animScalePct: Int get() = int("anim_scale_pct", 100)
    val effects: Int get() = int("effects", 1)
    val imageCacheMb: Int get() = int("image_cache_mb", 16)
    val reasons: List<String> get() = str("reasons").split(',').filter { it.isNotEmpty() }

    /** True when the two decisions would change anything the app can see. */
    fun sameSettingsAs(o: Decision?): Boolean {
        if (o == null) return false
        for (k in SETTING_KEYS) if (values[k] != o.values[k]) return false
        return true
    }

    /** Map for the Flutter side: numbers as Int/Double, flags as Boolean, the rest as String. */
    fun toFlutterMap(): Map<String, Any?> {
        val out = HashMap<String, Any?>()
        for ((k, v) in values) {
            out[k] = when {
                k in BOOL_KEYS -> v == "1" || v == "true"
                k in DOUBLE_KEYS -> v.toDoubleOrNull() ?: 0.0
                v.toIntOrNull() != null -> v.toInt()
                else -> v
            }
        }
        out["source"] = source
        return out
    }

    /** Same field names as the Dart `PlaybackTuning` used by the engines. */
    fun toPlaybackTuning(): Map<String, Any?> = hashMapOf(
        "demuxerMaxMb" to int("demux_mb", 64),
        "readaheadSecs" to int("readahead_s", 20),
        "audioBufferSecs" to float("audio_buffer_s", 1.0f).toDouble(),
        "vlcCachingMs" to int("vlc_caching_ms", 1500),
        "decoderThreads" to int("decode_threads", 0),
        "fastDecode" to bool("fast_decode"),
        "preferLightEngine" to bool("prefer_light_engine"),
        "framePacingFps" to int("frame_pacing_fps", 60),
    )

    fun toText(): String = SignalText.build(values)

    companion object {
        private val BOOL_KEYS = setOf("fast_decode", "prefer_light_engine")
        private val DOUBLE_KEYS = setOf("audio_buffer_s")

        /** Keys that matter to the app; score/confidence changes alone do not trigger a notification. */
        private val SETTING_KEYS = listOf(
            "tier", "eff_tier", "target_fps", "frame_pacing_fps", "anim_scale_pct", "effects", "image_cache_mb",
            "thumb_px", "list_prefetch", "decode_threads", "demux_mb", "readahead_s", "vlc_caching_ms",
            "fast_decode", "prefer_light_engine", "visualizer_fps", "bg_workers",
        )

        fun parse(text: String, source: String): Decision = Decision(SignalText.parse(text), source)

        /** Cautious middle-of-the-road answer used only if everything else failed. */
        fun safeDefault(): Decision = parse(
            "tier=1\ntier_name=low\neff_tier=1\nscore=30\nconfidence=0\nquality=30\ntarget_fps=30\n" +
                "frame_pacing_fps=30\nanim_scale_pct=65\neffects=0\nimage_cache_mb=12\nthumb_px=128\n" +
                "list_prefetch=8\ndecode_threads=2\ndemux_mb=24\nreadahead_s=10\naudio_buffer_s=1.0\n" +
                "vlc_caching_ms=1000\nfast_decode=0\nprefer_light_engine=1\nvisualizer_fps=20\nbg_workers=1\n" +
                "reasons=safe_default\n",
            "default",
        )
    }
}
