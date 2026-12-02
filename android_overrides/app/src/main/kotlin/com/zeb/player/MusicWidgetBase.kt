package com.zeb.player

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.widget.RemoteViews
import java.io.File

/**
 * Shared implementation for every ZEB Music home-screen widget size.
 * Each size is a thin subclass that only names its layout and which optional
 * views that layout contains (RemoteViews must never touch a missing view id).
 */
abstract class MusicWidgetBase : AppWidgetProvider() {

    protected abstract val layoutRes: Int
    protected open val hasArtist: Boolean = true
    protected open val hasArt: Boolean = false
    protected open val hasSkipButtons: Boolean = true
    protected open val hasFavorite: Boolean = false

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context))
        }
    }

    private fun buildViews(context: Context): RemoteViews {
        val prefs = context.getSharedPreferences("zeb_music_widget", Context.MODE_PRIVATE)
        val title = prefs.getString("title", "ZEB Music") ?: "ZEB Music"
        val artist = prefs.getString("artist", "Tap to open library") ?: ""
        val playing = prefs.getBoolean("playing", false)
        val isFav = prefs.getBoolean("isFavorite", false)
        val bgColor = prefs.getInt("bgColor", 0xFF0F172A.toInt())
        val alpha = prefs.getInt("alpha", 235).coerceIn(0, 255)
        val finalBg = Color.argb(alpha, Color.red(bgColor), Color.green(bgColor), Color.blue(bgColor))

        val views = RemoteViews(context.packageName, layoutRes)
        views.setTextViewText(R.id.zeb_widget_title, title)
        if (hasArtist) views.setTextViewText(R.id.zeb_widget_artist, artist)
        views.setInt(R.id.zeb_widget_root, "setBackgroundColor", finalBg)

        views.setImageViewResource(
            R.id.zeb_widget_play,
            if (playing) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
        )
        views.setOnClickPendingIntent(
            R.id.zeb_widget_play,
            serviceActionPi(context, PlaybackService.ACTION_TOGGLE, 32)
        )

        if (hasSkipButtons) {
            views.setOnClickPendingIntent(
                R.id.zeb_widget_prev,
                serviceActionPi(context, PlaybackService.ACTION_PREV, 31)
            )
            views.setOnClickPendingIntent(
                R.id.zeb_widget_next,
                serviceActionPi(context, PlaybackService.ACTION_NEXT, 33)
            )
        }

        if (hasFavorite) {
            views.setImageViewResource(
                R.id.zeb_widget_fav,
                if (isFav) android.R.drawable.btn_star_big_on else android.R.drawable.btn_star_big_off
            )
            views.setOnClickPendingIntent(
                R.id.zeb_widget_fav,
                serviceActionPi(context, PlaybackService.ACTION_FAVORITE, 34)
            )
        }

        if (hasArt) {
            var shown = false
            if (prefs.getBoolean("hasArt", false)) {
                try {
                    val f = File(context.filesDir, "zeb_widget_art.png")
                    if (f.exists()) {
                        val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
                        val bmp = BitmapFactory.decodeFile(f.path, opts)
                        if (bmp != null) {
                            views.setImageViewBitmap(R.id.zeb_widget_art, bmp)
                            shown = true
                        }
                    }
                } catch (_: Throwable) {
                }
            }
            if (!shown) {
                views.setImageViewResource(R.id.zeb_widget_art, android.R.drawable.ic_media_play)
            }
        }

        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        if (launch != null) {
            val openPi = PendingIntent.getActivity(
                context,
                30,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.zeb_widget_root, openPi)
        }
        return views
    }

    private fun serviceActionPi(context: Context, action: String, reqCode: Int): PendingIntent {
        val intent = Intent(context, PlaybackService::class.java).apply { this.action = action }
        return PendingIntent.getService(
            context,
            reqCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    companion object {
        private val ALL_SIZES: List<Class<out MusicWidgetBase>> = listOf(
            MusicWidgetProvider::class.java,
            MusicWidgetMiniProvider::class.java,
            MusicWidgetSquareProvider::class.java,
            MusicWidgetLargeProvider::class.java
        )

        /** Re-renders every placed widget of every size from SharedPreferences. */
        fun refreshAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            for (cls in ALL_SIZES) {
                val ids = mgr.getAppWidgetIds(ComponentName(context, cls))
                if (ids.isNotEmpty()) {
                    val intent = Intent(context, cls).apply {
                        action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                        putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                    }
                    context.sendBroadcast(intent)
                }
            }
        }
    }
}

/** 4x1 bar (original size, unchanged look). */
class MusicWidgetProvider : MusicWidgetBase() {
    override val layoutRes: Int = R.layout.zeb_music_widget_small
}

/** 2x1 mini: title + play/pause only. */
class MusicWidgetMiniProvider : MusicWidgetBase() {
    override val layoutRes: Int = R.layout.zeb_music_widget_mini
    override val hasSkipButtons: Boolean = false
}

/** 2x2 square: artwork, title, artist and transport controls. */
class MusicWidgetSquareProvider : MusicWidgetBase() {
    override val layoutRes: Int = R.layout.zeb_music_widget_square
    override val hasArt: Boolean = true
}

/** 4x2 large: big artwork, texts, transport controls and favorite. */
class MusicWidgetLargeProvider : MusicWidgetBase() {
    override val layoutRes: Int = R.layout.zeb_music_widget_large
    override val hasArt: Boolean = true
    override val hasFavorite: Boolean = true
}
