package com.zeb.player

import android.media.audiofx.AudioEffect
import android.media.audiofx.DynamicsProcessing
import android.media.audiofx.LoudnessEnhancer
import android.os.Build

/**
 * "Loud AND clean" for the native engines (ZEB Media3+FFmpeg and Android MediaPlayer).
 *
 * The gain is applied INSIDE the player's own audio session, BEFORE a peak limiter, so the
 * sound gets louder than the phone's own maximum but does not crack, "puff" or distort:
 *   - Android 9+ : DynamicsProcessing = input gain + fast peak limiter (-1.5 dB ceiling).
 *   - Older      : LoudnessEnhancer (it has its own soft limiter), with a lower ceiling.
 * Every call is wrapped: an audio effect that a phone refuses must never stop a film.
 * The same code path works on the phone speaker, wired earphones and Bluetooth.
 */
class ZebLoudness {
    private var session = 0
    private var gainDb = 0f
    // Held as Any: DynamicsProcessing only exists on Android 9+, so older phones never load that class here.
    private var dyn: Any? = null
    private var enh: LoudnessEnhancer? = null

    /** Set (or re-set) the audio session the effect lives on. Safe to call many times. */
    @Synchronized
    fun attach(sessionId: Int) {
        if (sessionId <= 0 || sessionId == session) return
        releaseEffects()
        session = sessionId
        build()
    }

    /** Extra gain in dB (0 = nothing added). Called often; only touches the effect when it changed. */
    @Synchronized
    fun setGainDb(db: Float) {
        val g = db.coerceIn(0f, MAX_DB)
        if (Math.abs(g - gainDb) < 0.05f && (dyn != null || enh != null || g == 0f)) return
        gainDb = g
        if (session <= 0) return
        if (dyn == null && enh == null) build()
        push()
    }

    @Synchronized
    fun release() {
        releaseEffects()
        session = 0
    }

    private fun releaseEffects() {
        try { (dyn as? AudioEffect)?.release() } catch (_: Throwable) {}
        try { enh?.release() } catch (_: Throwable) {}
        dyn = null
        enh = null
    }

    private fun build() {
        if (session <= 0) return
        if (Build.VERSION.SDK_INT >= 28) {
            try {
                dyn = buildDynamics(session)
                return
            } catch (_: Throwable) {
                try { (dyn as? AudioEffect)?.release() } catch (_: Throwable) {}
                dyn = null
            }
        }
        try {
            enh = LoudnessEnhancer(session)
        } catch (_: Throwable) {
            enh = null
        }
        push()
    }

    @android.annotation.TargetApi(28)
    private fun buildDynamics(sessionId: Int): DynamicsProcessing {
        val cfg = DynamicsProcessing.Config.Builder(
            DynamicsProcessing.VARIANT_FAVOR_FREQUENCY_RESOLUTION,
            2,      // channels
            false, 0,   // pre-EQ
            false, 0,   // multi-band compressor
            false, 0,   // post-EQ
            true        // limiter
        ).build()
        val d = DynamicsProcessing(0, sessionId, cfg)
        val limiter = DynamicsProcessing.Limiter(
            true,   // inUse
            true,   // enabled
            0,      // linkGroup (both channels together)
            1.0f,   // attack ms
            60.0f,  // release ms
            20.0f,  // ratio
            -1.5f,  // threshold dB
            0.0f    // post gain dB
        )
        d.setLimiterAllChannelsTo(limiter)
        d.setInputGainAllChannelsTo(gainDb)
        d.enabled = true
        return d
    }

    @android.annotation.TargetApi(28)
    private fun setDynamicsGain(d: Any) {
        val dp = d as DynamicsProcessing
        dp.setInputGainAllChannelsTo(gainDb)
        dp.enabled = true
    }

    private fun push() {
        try {
            val d = dyn
            if (d != null) {
                if (Build.VERSION.SDK_INT >= 28) setDynamicsGain(d)
                return
            }
            val e = enh
            if (e != null) {
                // LoudnessEnhancer takes milli-bel; keep the old-phone ceiling lower (it has no separate limiter).
                val mb = (Math.min(gainDb, OLD_PHONE_MAX_DB) * 100f).toInt()
                e.setTargetGain(mb)
                e.enabled = gainDb > 0.05f
            }
        } catch (_: Throwable) {
            // Effect refused by this phone: playback continues with the plain sound.
        }
    }

    companion object {
        const val MAX_DB = 12f
        private const val OLD_PHONE_MAX_DB = 8f
    }
}
