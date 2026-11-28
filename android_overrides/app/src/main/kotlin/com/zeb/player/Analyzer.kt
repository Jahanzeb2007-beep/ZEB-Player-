package com.zeb.player

import android.content.Context
import android.media.MediaCodecList
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build

/** Reads codec, size, bitrate, fps, HDR and decoder info from a video. Fully offline. */
object Analyzer {
    private fun num(f: MediaFormat, key: String): Double? = try {
        if (!f.containsKey(key)) null else try { f.getInteger(key).toDouble() } catch (e: Exception) { f.getFloat(key).toDouble() }
    } catch (e: Exception) { null }

    fun analyze(ctx: Context, uri: Uri, name: String): Map<String, Any?> {
        val out = mutableMapOf<String, Any?>()
        out["container"] = name.substringAfterLast('.', "").lowercase()
        try {
            val r = MediaMetadataRetriever()
            r.setDataSource(ctx, uri)
            out["width"] = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull()
            out["height"] = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull()
            out["rotation"] = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
            out["bitrate"] = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE)?.toLongOrNull()
            out["durationMs"] = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
            r.release()
        } catch (e: Exception) { /* keep going with what we have */ }

        var hdr = "SDR"
        var audioTracks = 0
        var subTracks = 0
        try {
            val ex = MediaExtractor()
            ex.setDataSource(ctx, uri, null)
            var gotVideo = false
            for (i in 0 until ex.trackCount) {
                val f = ex.getTrackFormat(i)
                val mime = f.getString(MediaFormat.KEY_MIME) ?: continue
                when {
                    mime.startsWith("video/") && !gotVideo -> {
                        gotVideo = true
                        out["videoMime"] = mime
                        num(f, MediaFormat.KEY_FRAME_RATE)?.let { out["fps"] = it }
                        if (out["width"] == null) out["width"] = num(f, MediaFormat.KEY_WIDTH)?.toInt()
                        if (out["height"] == null) out["height"] = num(f, MediaFormat.KEY_HEIGHT)?.toInt()
                        if (Build.VERSION.SDK_INT >= 24) {
                            when (num(f, MediaFormat.KEY_COLOR_TRANSFER)?.toInt()) {
                                6 -> hdr = "HDR10 / PQ"
                                7 -> hdr = "HLG"
                            }
                        }
                        val w = (out["width"] as? Int) ?: 0
                        val h = (out["height"] as? Int) ?: 0
                        out["hwDecoder"] = hwDecoder(mime, w, h)
                    }
                    mime.startsWith("audio/") -> {
                        audioTracks++
                        if (audioTracks == 1) {
                            out["audioMime"] = mime
                            out["channels"] = num(f, MediaFormat.KEY_CHANNEL_COUNT)?.toInt()
                            out["sampleRate"] = num(f, MediaFormat.KEY_SAMPLE_RATE)?.toInt()
                        }
                    }
                    mime.startsWith("text/") || mime.contains("subrip") || mime.contains("ass") -> subTracks++
                }
            }
            ex.release()
        } catch (e: Exception) { /* unreadable by MediaExtractor: Auto engine will prefer FFmpeg/VLC */ }
        out["hdr"] = hdr
        out["audioTracks"] = audioTracks
        out["subtitleTracks"] = subTracks
        return out
    }

    private fun hwDecoder(mime: String, w: Int, h: Int): Boolean = try {
        MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos.any { info ->
            if (info.isEncoder || info.supportedTypes.none { it.equals(mime, true) }) return@any false
            val hw = if (Build.VERSION.SDK_INT >= 29) info.isHardwareAccelerated
            else !(info.name.startsWith("OMX.google.") || info.name.startsWith("c2.android."))
            if (!hw) return@any false
            if (w <= 0 || h <= 0) return@any true
            val caps = info.getCapabilitiesForType(mime).videoCapabilities
            caps == null || caps.isSizeSupported(w, h) || caps.isSizeSupported(h, w)
        }
    } catch (e: Throwable) { false }
}
