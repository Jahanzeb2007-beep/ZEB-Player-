package com.zeb.player;

import android.content.Context;
import android.util.Log;
import android.view.Surface;

/**
 * Bridge to ZEB's GStreamer engine (native/gstreamer/jni/zebgst.c).
 *
 * This class lives in the app so the app compiles whether or not the GStreamer module was
 * built: the GStreamer Java classes are reached by reflection, and the native libraries are
 * loaded lazily. If anything is missing, {@link #init} returns false and the engine simply
 * never appears in the Auto engine list.
 */
public final class ZebGstNative {
    private ZebGstNative() {}

    /** Called from the native thread when the video size becomes known. */
    public interface Listener {
        void onVideoSize(int width, int height);
    }

    // Indexes of the array returned by nativeState().
    public static final int READY = 0, ERROR = 1, PLAYING = 2, POSITION_MS = 3, DURATION_MS = 4,
            WIDTH = 5, HEIGHT = 6, BUFFERING = 7, ENDED = 8;

    private static final String TAG = "ZebGst";
    private static boolean tried;
    private static boolean ok;
    private static String why = "";

    /** Cheap check (no library is loaded): is the GStreamer module part of this build? */
    public static synchronized boolean present() {
        if (tried) return ok;
        try {
            Class.forName("org.freedesktop.gstreamer.GStreamer");
            return true;
        } catch (Throwable t) {
            return false;
        }
    }

    /** Loads the libraries and initialises GStreamer once. Safe to call repeatedly. */
    public static synchronized boolean init(Context ctx) {
        if (tried) return ok;
        tried = true;
        try {
            // Order matters: libgstreamer_android registers GStreamer's own natives first.
            System.loadLibrary("gstreamer_android");
            System.loadLibrary("zebgst");
            Class<?> gst = Class.forName("org.freedesktop.gstreamer.GStreamer");
            gst.getMethod("init", Context.class).invoke(null, ctx.getApplicationContext());
            ok = true;
        } catch (Throwable t) {
            ok = false;
            why = String.valueOf(t);
            Log.w(TAG, "GStreamer engine not available: " + t);
        }
        return ok;
    }

    public static synchronized String why() {
        return why;
    }

    /** Returns a handle (0 on failure). The player starts playing as soon as it is ready. */
    public static native long nativeCreate(String uri, Surface surface, Listener listener);

    public static native void nativePlay(long handle);

    public static native void nativePause(long handle);

    public static native void nativeSeek(long handle, long ms);

    public static native void nativeSetRate(long handle, double rate);

    public static native long[] nativeState(long handle);

    /** Stops the pipeline and frees everything. The handle must not be used afterwards. */
    public static native void nativeDestroy(long handle);
}
