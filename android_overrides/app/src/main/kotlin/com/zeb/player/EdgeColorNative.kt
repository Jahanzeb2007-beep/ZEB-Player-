package com.zeb.player

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.PixelCopy
import android.graphics.Rect
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.view.WindowManager
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Mood-Sync Edge Glow: reads the average colour around the edges of the video
 * picture. Android 10 (API 29) and newer only. Older phones return null at once
 * and do no work at all, so they are never slowed down.
 *
 * The capture is asynchronous: the main thread is never blocked. The answer is
 * sent back from the PixelCopy callback on a background thread.
 */
class EdgeColorNative(
    private val activity: Activity
) : EdgePart {

    private val lock = Any()
    private var captureInFlight = false

    private val copyThread = HandlerThread("ZebEdgePixelCopy").apply {
        start()
    }

    private val copyHandler = Handler(copyThread.looper)

    /** Stops the background thread when the activity is destroyed. */
    fun release() {
        try {
            copyThread.quitSafely()
        } catch (_: Throwable) {
        }
    }

    override fun captureEdges(
        left: Int,
        top: Int,
        right: Int,
        bottom: Int,
        callback: (List<Int>?) -> Unit
    ) {
        // Mood-Sync Edge Glow runs only on Android 10 and newer.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            callback(null)
            return
        }

        val window = activity.window

        if (window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE != 0) {
            callback(null)
            return
        }

        synchronized(lock) {
            if (captureInFlight) {
                callback(null)
                return
            }
            captureInFlight = true
        }

        val view = window.decorView
        val viewWidth = view.width
        val viewHeight = view.height

        if (viewWidth <= 0 || viewHeight <= 0) {
            clearBusy()
            callback(null)
            return
        }

        val sourceRect = Rect(left, top, right, bottom)

        if (!sourceRect.intersect(0, 0, viewWidth, viewHeight) ||
            sourceRect.width() < 4 ||
            sourceRect.height() < 4
        ) {
            clearBusy()
            callback(null)
            return
        }

        val sourceWidth = sourceRect.width()
        val sourceHeight = sourceRect.height()
        val scale = 64.0 / max(sourceWidth, sourceHeight).toDouble()

        val bitmapWidth = max(8, (sourceWidth * scale).roundToInt())
        val bitmapHeight = max(8, (sourceHeight * scale).roundToInt())

        val bitmap = try {
            Bitmap.createBitmap(
                bitmapWidth,
                bitmapHeight,
                Bitmap.Config.ARGB_8888
            )
        } catch (_: Throwable) {
            clearBusy()
            callback(null)
            return
        }

        try {
            // The glow is drawn outside the video rectangle. Only the video
            // rectangle is copied, so the glow itself is never sampled.
            PixelCopy.request(
                window,
                sourceRect,
                bitmap,
                { copyResult ->
                    var colors: List<Int>? = null
                    try {
                        if (copyResult == PixelCopy.SUCCESS) {
                            colors = sampleBitmap(bitmap)
                        }
                    } catch (_: Throwable) {
                        colors = null
                    } finally {
                        bitmap.recycle()
                        clearBusy()
                    }
                    callback(colors)
                },
                copyHandler
            )
        } catch (_: Throwable) {
            bitmap.recycle()
            clearBusy()
            callback(null)
        }
    }

    private fun clearBusy() {
        synchronized(lock) {
            captureInFlight = false
        }
    }

    private fun sampleBitmap(bitmap: Bitmap): List<Int> {
        val width = bitmap.width
        val height = bitmap.height
        val edgeDepth = max(1, minOf(width, height) / 8)
        val colors = ArrayList<Int>(16)

        // Top edge: four sections from left to right.
        for (section in 0 until 4) {
            val x1 = section * width / 4
            val x2 = (section + 1) * width / 4
            colors.add(
                averageStrip(bitmap, x1, 0, x2, edgeDepth)
            )
        }

        // Right edge: four sections from top to bottom.
        for (section in 0 until 4) {
            val y1 = section * height / 4
            val y2 = (section + 1) * height / 4
            colors.add(
                averageStrip(bitmap, width - edgeDepth, y1, width, y2)
            )
        }

        // Bottom edge: four sections from left to right.
        for (section in 0 until 4) {
            val x1 = section * width / 4
            val x2 = (section + 1) * width / 4
            colors.add(
                averageStrip(bitmap, x1, height - edgeDepth, x2, height)
            )
        }

        // Left edge: four sections from top to bottom.
        for (section in 0 until 4) {
            val y1 = section * height / 4
            val y2 = (section + 1) * height / 4
            colors.add(
                averageStrip(bitmap, 0, y1, edgeDepth, y2)
            )
        }

        return colors
    }

    private fun averageStrip(
        bitmap: Bitmap,
        left: Int,
        top: Int,
        right: Int,
        bottom: Int
    ): Int {
        val x1 = left.coerceIn(0, bitmap.width)
        val y1 = top.coerceIn(0, bitmap.height)
        val x2 = right.coerceIn(x1 + 1, bitmap.width)
        val y2 = bottom.coerceIn(y1 + 1, bitmap.height)

        var allRed = 0L
        var allGreen = 0L
        var allBlue = 0L
        var allCount = 0

        var visibleRed = 0L
        var visibleGreen = 0L
        var visibleBlue = 0L
        var visibleCount = 0

        for (y in y1 until y2) {
            for (x in x1 until x2) {
                val pixel = bitmap.getPixel(x, y)
                val red = Color.red(pixel)
                val green = Color.green(pixel)
                val blue = Color.blue(pixel)

                allRed += red
                allGreen += green
                allBlue += blue
                allCount++

                // Exclude near-black pixels when most of this strip is black.
                val isNearBlack = red < 18 && green < 18 && blue < 18
                if (!isNearBlack) {
                    visibleRed += red
                    visibleGreen += green
                    visibleBlue += blue
                    visibleCount++
                }
            }
        }

        if (allCount == 0) {
            return Color.BLACK
        }

        val useVisiblePixels =
            visibleCount > 0 && visibleCount * 2 < allCount

        val count = if (useVisiblePixels) visibleCount else allCount
        val red = if (useVisiblePixels) visibleRed else allRed
        val green = if (useVisiblePixels) visibleGreen else allGreen
        val blue = if (useVisiblePixels) visibleBlue else allBlue

        return Color.argb(
            255,
            (red / count).toInt().coerceIn(0, 255),
            (green / count).toInt().coerceIn(0, 255),
            (blue / count).toInt().coerceIn(0, 255)
        )
    }
}
