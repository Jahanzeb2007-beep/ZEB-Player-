package com.zeb.player.adaptive

import android.content.Context

/**
 * Remembers the last decision and the measured speed score, fully offline (SharedPreferences).
 * Reading it costs about a millisecond, so the app can start with a good decision immediately and
 * refine it in the background.
 */
internal class AdaptiveStore(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("zeb_adaptive", Context.MODE_PRIVATE)

    fun lastDecision(): Decision? {
        val text = prefs.getString("decision", null) ?: return null
        val d = Decision.parse(text, "stored")
        return if (d.values.containsKey("tier")) d else null
    }

    fun saveDecision(d: Decision) {
        prefs.edit().putString("decision", d.toText()).apply()
    }

    /** Fingerprint of the Android build the stored numbers belong to. */
    fun fingerprint(): String = prefs.getString("fingerprint", "") ?: ""

    fun saveFingerprint(fp: String) {
        prefs.edit().putString("fingerprint", fp).remove("bench").apply()
    }

    fun bench(): Int = prefs.getInt("bench", -1)

    fun saveBench(score: Int) {
        prefs.edit().putInt("bench", score).apply()
    }
}
