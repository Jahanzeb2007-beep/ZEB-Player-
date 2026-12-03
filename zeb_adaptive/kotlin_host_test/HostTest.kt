package com.zeb.player.adaptive

// Runs on a normal JVM (no Android). Checks the pure-Kotlin parts: wire format, Decision, KotlinBrain.
private var failures = 0
private fun check(name: String, ok: Boolean) {
    if (!ok) { failures++; println("FAIL $name") }
}

private fun sig(api: Int, ram: Int, cores: Int, khz: Int, extra: String = ""): Map<String, String> =
    SignalText.parse("api=$api\nram_total_mb=$ram\ncores=$cores\ncpu_max_khz=$khz\nabis=arm64-v8a,armeabi-v7a\nbattery_pct=80\nrefresh_hz=60\n$extra")

fun main() {
    // wire format
    val m = SignalText.parse("a=1\n# c\nb = two\nbad\n=x\n")
    check("parse", m["a"] == "1" && m["b"] == "two" && m.size == 2)
    check("build", SignalText.build(mapOf("k" to "v", "e" to "")) == "k=v\n")

    // Decision
    val d0 = Decision.safeDefault()
    check("safeDefault tier", d0.tier == 1 && d0.targetFps == 30 && d0.reasons.contains("safe_default"))
    check("empty decision never throws", Decision.parse("", "x").tier == 1)
    val pt = d0.toPlaybackTuning()
    check("playback tuning keys", pt["demuxerMaxMb"] == 24 && pt["fastDecode"] == false && pt["preferLightEngine"] == true && pt["framePacingFps"] == 30)
    check("flutter map types", d0.toFlutterMap()["audio_buffer_s"] is Double && d0.toFlutterMap()["tier"] is Int)

    // brain ladder
    val brain = KotlinBrain()
    val nano = brain.decide(sig(21, 900, 4, 1_200_000, "abis=armeabi-v7a\n"))
    val low = brain.decide(sig(30, 1800, 8, 1_800_000))
    val mid = brain.decide(sig(33, 4500, 8, 2_400_000))
    val flag = brain.decide(sig(36, 11500, 8, 4_200_000, "refresh_hz=120\n"))
    check("ladder", nano.int("score") < low.int("score") && low.int("score") < mid.int("score") && mid.int("score") < flag.int("score"))
    check("nano light", nano.tier == 0 && nano.effects == 0 && nano.targetFps == 30)
    check("flagship full", flag.tier == 4 && flag.effects == 3 && flag.targetFps == 120)
    check("future android", brain.decide(sig(99, 16000, 10, 4_500_000)).tier >= 3)
    check("unknown phone cautious", brain.decide(emptyMap()).tier <= 2)

    // pressure never raises
    val base = brain.decide(sig(34, 8000, 8, 3_000_000))
    for (extra in listOf("thermal=2\n", "thermal=4\n", "power_save=1\n", "battery_pct=8\n", "mem_pressure=2\n", "ram_avail_mb=150\n")) {
        val d = brain.decide(sig(34, 8000, 8, 3_000_000, extra))
        check("pressure $extra", d.effTier <= base.effTier && d.quality <= base.quality && d.tier == base.tier)
    }
    check("heat steps", brain.decide(sig(34, 8000, 8, 3_000_000, "thermal=3\n")).effTier == base.effTier - 2)

    // governor
    val g = KotlinBrain()
    var last = 0
    for (i in 1..6) last = g.decide(sig(34, 8000, 8, 3_000_000, "frames_valid=1\nframe_p95_ms10=450\nframe_drop_pct=25\nframe_seq=$i\nnow_ms=${i * 10_000}\n")).effTier
    check("governor lowers", last < base.effTier)
    for (i in 7..40) last = g.decide(sig(34, 8000, 8, 3_000_000, "frames_valid=1\nframe_p95_ms10=120\nframe_drop_pct=0\nframe_seq=$i\nnow_ms=${i * 10_000}\n")).effTier
    check("governor recovers", last == base.effTier)

    // threads never exceed cores, any garbage survives
    for (c in 1..12) for (r in listOf(1024, 3000, 6000, 12000)) {
        val t = brain.decide(sig(34, r, c, 2_500_000)).int("decode_threads")
        check("threads $c/$r", t == 0 || t <= maxOf(1, c - 1))
    }
    brain.decide(SignalText.parse("api=abc\nram_total_mb=-5\ncores=99999999999\nthermal=x\n"))

    if (failures == 0) println("ALL KOTLIN HOST TESTS PASSED") else { println("$failures KOTLIN CHECK(S) FAILED"); System.exit(1) }
}
