package com.zeb.player.adaptive

/** The tiny `key=value` text format shared with the C++ and Rust parts. Pure Kotlin. */
internal object SignalText {
    fun parse(text: String): MutableMap<String, String> {
        val out = LinkedHashMap<String, String>()
        for (raw in text.lineSequence()) {
            val line = raw.trim()
            if (line.isEmpty() || line.startsWith("#")) continue
            val i = line.indexOf('=')
            if (i <= 0) continue
            out[line.substring(0, i).trim()] = line.substring(i + 1).trim()
        }
        return out
    }

    fun build(map: Map<String, String>): String {
        val sb = StringBuilder(512)
        for ((k, v) in map) {
            if (k.isEmpty() || v.isEmpty()) continue
            sb.append(k).append('=').append(v.replace('\n', ' ').replace('\r', ' ')).append('\n')
        }
        return sb.toString()
    }
}
