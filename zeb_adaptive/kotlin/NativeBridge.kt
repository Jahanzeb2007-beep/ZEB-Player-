package com.zeb.player.adaptive

/**
 * JNI door to the C++ library (libzeb_adaptive.so), which in turn talks to the Rust brain
 * (libzeb_brain.so). Every call is wrapped: if a library is missing (unexpected CPU type, stripped
 * APK, ...) the safe wrappers return neutral values and ZebAdaptive uses [KotlinBrain] instead.
 */
internal object NativeBridge {

    @Volatile var libLoaded: Boolean = false
        private set

    @Volatile var brainLoaded: Boolean = false
        private set

    init {
        // Rust first, so the C++ library finds it already loaded when it asks for it by name.
        try { System.loadLibrary("zeb_brain") } catch (_: Throwable) {}
        try { System.loadLibrary("zeb_adaptive"); libLoaded = true } catch (_: Throwable) { libLoaded = false }
        brainLoaded = if (libLoaded) try { nativeBrainLoaded() } catch (_: Throwable) { false } else false
    }

    @JvmStatic external fun nativeProbe(): String
    @JvmStatic external fun nativeBench(): Int
    @JvmStatic external fun nativeBrainLoaded(): Boolean
    @JvmStatic external fun nativeDecide(signals: String): String
    @JvmStatic external fun nativeReset()
    @JvmStatic external fun nativeSelfTest(): String

    fun probe(): String = if (libLoaded) try { nativeProbe() } catch (_: Throwable) { "" } else ""

    /** 0..100, or -1 when it cannot be measured. */
    fun bench(): Int = if (libLoaded) try { nativeBench() } catch (_: Throwable) { -1 } else -1

    /** Empty string = the Rust brain is not available or failed: use the Kotlin fallback. */
    fun decide(signals: String): String =
        if (brainLoaded) try { nativeDecide(signals) } catch (_: Throwable) { "" } else ""

    fun reset() { if (brainLoaded) try { nativeReset() } catch (_: Throwable) {} }

    fun selfTest(): String =
        if (libLoaded) try { nativeSelfTest() } catch (_: Throwable) { "fails=-102\n" } else "fails=-100\nlib_loaded=0\n"
}
