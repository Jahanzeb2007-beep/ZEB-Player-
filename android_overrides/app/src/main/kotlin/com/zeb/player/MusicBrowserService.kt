package com.zeb.player

import android.media.MediaDescription
import android.media.browse.MediaBrowser
import android.os.Bundle
import android.service.media.MediaBrowserService
import org.json.JSONObject
import java.io.File

/**
 * Android Auto compatible MediaBrowserService (API 21+ platform class).
 * Exposes Songs, Albums, Artists, and Playlists cached in zeb_auto_snapshot.json.
 */
class MusicBrowserService : MediaBrowserService() {

    companion object {
        private const val ROOT_ID = "zeb_music_root"
        private const val NODE_SONGS = "zeb_songs"
        private const val NODE_PLAYLISTS = "zeb_playlists"
    }

    override fun onGetRoot(
        clientPackageName: String,
        clientUid: Int,
        rootHints: Bundle?
    ): BrowserRoot {
        return BrowserRoot(ROOT_ID, null)
    }

    override fun onLoadChildren(
        parentId: String,
        result: Result<MutableList<MediaBrowser.MediaItem>>
    ) {
        val items = mutableListOf<MediaBrowser.MediaItem>()

        if (parentId == ROOT_ID) {
            items.add(browsableItem(NODE_SONGS, "All Songs", "Browse offline audio library"))
            items.add(browsableItem(NODE_PLAYLISTS, "Playlists", "Your local playlists"))
            result.sendResult(items)
            return
        }

        val cacheFile = File(filesDir, "zeb_auto_snapshot.json")
        if (!cacheFile.exists()) {
            result.sendResult(items)
            return
        }

        try {
            val json = JSONObject(cacheFile.readText())
            if (parentId == NODE_SONGS) {
                val arr = json.optJSONArray("songs")
                if (arr != null) {
                    for (i in 0 until minOf(arr.length(), 200)) {
                        val o = arr.getJSONObject(i)
                        val desc = MediaDescription.Builder()
                            .setMediaId("song:${o.optString("mediaKey")}")
                            .setTitle(o.optString("title"))
                            .setSubtitle(o.optString("artist"))
                            .build()
                        items.add(
                            MediaBrowser.MediaItem(
                                desc,
                                MediaBrowser.MediaItem.FLAG_PLAYABLE
                            )
                        )
                    }
                }
            } else if (parentId == NODE_PLAYLISTS) {
                val arr = json.optJSONArray("playlists")
                if (arr != null) {
                    for (i in 0 until arr.length()) {
                        val o = arr.getJSONObject(i)
                        items.add(
                            browsableItem(
                                "pl:${o.optString("id")}",
                                o.optString("name"),
                                "Playlist"
                            )
                        )
                    }
                }
            }
        } catch (_: Throwable) {
        }

        result.sendResult(items)
    }

    private fun browsableItem(
        id: String,
        title: String,
        subtitle: String
    ): MediaBrowser.MediaItem {
        val desc = MediaDescription.Builder()
            .setMediaId(id)
            .setTitle(title)
            .setSubtitle(subtitle)
            .build()
        return MediaBrowser.MediaItem(desc, MediaBrowser.MediaItem.FLAG_BROWSABLE)
    }
}
