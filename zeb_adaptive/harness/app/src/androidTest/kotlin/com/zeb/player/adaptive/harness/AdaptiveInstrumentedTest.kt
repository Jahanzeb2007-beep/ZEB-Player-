package com.zeb.player.adaptive.harness

import android.app.Application
import android.content.ComponentCallbacks2
import android.content.Context
import android.os.Build
import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.zeb.player.adaptive.Decision
import com.zeb.player.adaptive.AdaptiveDebug
import com.zeb.player.adaptive.ZebAdaptive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Runs the REAL adaptive system on a real Android system image. The CI matrix starts this on every
 * Android version from 5 to the newest, with different RAM sizes and core counts.
 *
 * Each test prints one `ZEBRESULT` line to logcat; the workflow turns those lines into the tick table.
 */
@RunWith(AndroidJUnit4::class)
class AdaptiveInstrumentedTest {

    private val ctx: Context get() = InstrumentationRegistry.getInstrumentation().targetContext
    private val tag = "ZebAdaptiveTest"

    @Before
    fun start() {
        ZebAdaptive.init(ctx)
        waitForRealDecision()
    }

    /** The first answer comes from the background worker; wait (max 20 s) until it is not the safe default. */
    private fun waitForRealDecision() {
        val end = System.currentTimeMillis() + 20_000
        while (System.currentTimeMillis() < end) {
            if (ZebAdaptive.current().source != "default") return
            Thread.sleep(100)
        }
    }

    private fun assertSane(d: Decision, label: String) {
        assertTrue("$label tier ${d.tier}", d.tier in 0..4)
        assertTrue("$label effTier ${d.effTier}", d.effTier in 0..d.tier)
        assertTrue("$label fps ${d.targetFps}", d.targetFps in 24..120)
        assertTrue("$label anim ${d.animScalePct}", d.animScalePct in 40..100)
        assertTrue("$label effects ${d.effects}", d.effects in 0..3)
        assertTrue("$label cache ${d.imageCacheMb}", d.imageCacheMb >= 4)
        assertTrue("$label demux ${d.int("demux_mb")}", d.int("demux_mb") in 16..128)
        assertTrue("$label threads ${d.int("decode_threads")}", d.int("decode_threads") >= 0)
    }

    @Test
    fun decisionIsReadyAndSane() {
        val d = ZebAdaptive.current()
        assertNotNull(d)
        assertTrue("never left the safe default (source=${d.source})", d.source != "default")
        assertSane(d, "current")

        // one machine-readable line for the summary table
        val line = "ZEBRESULT api=${Build.VERSION.SDK_INT} ram=${AdaptiveDebug.signal("ram_total_mb") ?: "?"} cores=${AdaptiveDebug.signal("cores") ?: "?"} " +
            "khz=${AdaptiveDebug.signal("cpu_max_khz") ?: "?"} bench=${AdaptiveDebug.signal("bench") ?: "-"} source=${d.source} tier=${d.tier} " +
            "eff=${d.effTier} score=${d.int("score")} fps=${d.targetFps} effects=${d.effects} " +
            "matched=${d.str("matched", "none")} reasons=${d.str("reasons").ifEmpty { "-" }.replace(' ', '_')}"
        Log.i(tag, line)
        println(line)
    }

    @Test
    fun nativeLayerReportsHonestly() {
        val report = ZebAdaptive.selfTestReport()
        Log.i(tag, "ZEBSELFTEST " + report.replace('\n', ' '))
        // If both native libraries loaded, the Rust self test must pass completely.
        if (AdaptiveDebug.brainLoaded()) {
            assertTrue("self test failed:\n$report", report.contains("fails=0"))
            assertTrue("database errors:\n$report", report.contains("db_errors=0"))
        }
        // If they did not load, the Kotlin fallback must have produced the decision.
        if (!AdaptiveDebug.brainLoaded()) {
            assertEquals("kotlin", ZebAdaptive.current().source)
        }
    }

    @Test
    fun rustAndKotlinFallbackAgree() {
        if (!AdaptiveDebug.brainLoaded()) return
        val tierRust = ZebAdaptive.current().tier
        val tierKotlin = AdaptiveDebug.kotlinTierFor(ZebAdaptive.lastSignals())
        Log.i(tag, "ZEBAGREE rust=$tierRust kotlin=$tierKotlin")
        // the database may move a phone one tier, never more
        assertTrue("rust $tierRust vs kotlin $tierKotlin", kotlin.math.abs(tierRust - tierKotlin) <= 1)
    }

    @Test
    fun heatLowersQualityAndNeverRaisesIt() {
        val base = AdaptiveDebug.decideWith(ZebAdaptive.lastSignals(), "")
        val hot = AdaptiveDebug.decideWith(ZebAdaptive.lastSignals(), "thermal=3\n")
        val saver = AdaptiveDebug.decideWith(ZebAdaptive.lastSignals(), "power_save=1\n")
        val tight = AdaptiveDebug.decideWith(ZebAdaptive.lastSignals(), "ram_avail_mb=120\nmem_pressure=2\n")
        assertSane(base, "base"); assertSane(hot, "hot"); assertSane(saver, "saver"); assertSane(tight, "tight")
        assertEquals(base.tier, hot.tier) // what the phone IS does not change with heat
        assertTrue(hot.effTier <= base.effTier && hot.quality <= base.quality)
        assertTrue(saver.effTier <= base.effTier && saver.quality <= base.quality)
        assertTrue(tight.effTier <= base.effTier && tight.int("demux_mb") <= base.int("demux_mb"))
    }

    @Test
    fun memoryTrimWakesTheSystemAndItSurvives() {
        val app = ctx.applicationContext as Application
        app.onTrimMemory(ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL)
        val end = System.currentTimeMillis() + 10_000
        var seen = false
        while (System.currentTimeMillis() < end) {
            if (ZebAdaptive.current().reasons.contains("mem_pressure")) { seen = true; break }
            Thread.sleep(100)
        }
        assertTrue("memory pressure never reached the decision", seen)
        assertSane(ZebAdaptive.current(), "after trim")
    }

    @Test
    fun stutteringFramesStepQualityDown() {
        val before = ZebAdaptive.current()
        if (before.effTier == 0) return // nothing left to lower
        // three bad windows, spaced like real ones (the governor never steps faster than 4 s)
        repeat(3) {
            ZebAdaptive.reportFrames(p95Ms10 = 600, dropPct = 40)
            Thread.sleep(4_300)
        }
        val end = System.currentTimeMillis() + 5_000
        while (System.currentTimeMillis() < end && ZebAdaptive.current().int("governor_level") == 0) Thread.sleep(100)
        val after = ZebAdaptive.current()
        Log.i(tag, "ZEBGOV before=${before.effTier} after=${after.effTier} level=${after.int("governor_level")}")
        assertTrue("governor did not react", after.int("governor_level") >= 1)
        assertTrue(after.effTier < before.effTier)
        assertSane(after, "after governor")
    }

    @Test
    fun garbageInputNeverBreaksAnything() {
        val garbage = listOf("", "\u0000\u0001", "api=abc\nram_total_mb=-9\ncores=99999999999", "=\n=\n=", "x".repeat(70_000))
        for (g in garbage) assertSane(AdaptiveDebug.decideWith(g, ""), "garbage")
        assertSane(AdaptiveDebug.decideWith("api=99\nram_total_mb=24000\ncores=16\ncpu_max_khz=5000000\n", ""), "future")
    }
}
