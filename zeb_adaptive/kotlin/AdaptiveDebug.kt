package com.zeb.player.adaptive

/**
 * Diagnostics and test hooks. Safe to ship (tiny, no side effects); used by the CI matrix and handy
 * for a hidden "device info" screen.
 */
object AdaptiveDebug {
    fun libLoaded(): Boolean = NativeBridge.libLoaded
    fun brainLoaded(): Boolean = NativeBridge.brainLoaded

    /** One value from the signal text the brain was last given, or null. */
    fun signal(key: String): String? = SignalText.parse(ZebAdaptive.lastSignals())[key]

    /** What the pure-Kotlin fallback would say for these signals (fresh governor each time). */
    fun kotlinTierFor(signals: String): Int = KotlinBrain().decide(SignalText.parse(signals)).tier

    /**
     * Runs the real decision path on `base + overrides` without touching the live state of the app
     * (the Rust governor is shared; frames are never marked valid here, so it is not changed).
     * Unusable input is handed over as is: this is also how garbage handling is tested.
     */
    fun decideWith(base: String, overrides: String): Decision {
        val raw = base + "\n" + overrides
        val fromRust = NativeBridge.decide(raw)
        if (fromRust.isNotEmpty()) return Decision.parse(fromRust, "rust")
        return KotlinBrain().decide(SignalText.parse(raw))
    }
}
