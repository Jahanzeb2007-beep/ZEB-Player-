/*
 * ZEB Player - GStreamer engine (native part).
 *
 * One Zeb instance = one playbin pipeline that draws into an Android Surface
 * (a Flutter SurfaceTexture) through glimagesink + GstVideoOverlay.
 *
 * Threading model
 *   - Every pipeline operation runs on ONE private thread ("app thread") that owns a
 *     GLib main loop. The JNI entry points only post small commands to that loop, so the
 *     Flutter UI thread never blocks on GStreamer (except create/destroy, which wait a
 *     bounded time).
 *   - The app thread keeps a cached copy of position / duration / size / flags. Dart polls
 *     it through nativeState(), which only reads that cache under a mutex.
 *
 * Nothing here is GPL: GStreamer core and the plugins chosen in Android.mk are LGPL.
 */
#include <string.h>
#include <stdint.h>
#include <jni.h>
#include <pthread.h>
#include <android/log.h>
#include <android/native_window.h>
#include <android/native_window_jni.h>
#include <gst/gst.h>
#include <gst/video/video.h>
#include <gst/video/videooverlay.h>

GST_DEBUG_CATEGORY_STATIC (zeb_debug);
#define GST_CAT_DEFAULT zeb_debug

#define TAG "ZebGst"
#define LOGI(...) __android_log_print (ANDROID_LOG_INFO, TAG, __VA_ARGS__)
#define LOGW(...) __android_log_print (ANDROID_LOG_WARN, TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print (ANDROID_LOG_ERROR, TAG, __VA_ARGS__)

/* playbin flags (GstPlayFlags) */
#define PLAY_FLAG_VIDEO       (1 << 0)
#define PLAY_FLAG_AUDIO       (1 << 1)
#define PLAY_FLAG_TEXT        (1 << 2)
#define PLAY_FLAG_VIS         (1 << 3)
#define PLAY_FLAG_SOFT_VOLUME (1 << 4)

#define START_TIMEOUT_US   (6 * G_TIME_SPAN_SECOND)
#define STOP_TIMEOUT_US    (3 * G_TIME_SPAN_SECOND)
#define TICK_MS            250

typedef struct _Zeb
{
  /* set once in create, never changed afterwards */
  gchar *uri;
  ANativeWindow *window;
  jobject listener;             /* global ref or NULL */
  pthread_t thread;

  GMutex lock;
  GCond cond;

  /* ---- guarded by lock ---- */
  gboolean started;             /* app thread finished building the pipeline */
  gboolean stopped;             /* app thread finished its teardown */
  gboolean abandoned;           /* destroy() stopped waiting: the thread frees everything */
  gboolean quit_requested;
  gboolean ready, error, eos, buffering, want_play;
  gint64 position_ms, duration_ms;      /* duration_ms < 0: unknown yet */
  gint width, height;                   /* display size (pixel aspect applied) */
  GstObject *overlay;                   /* element implementing GstVideoOverlay, or NULL */

  /* ---- app thread only ---- */
  GstElement *pipeline;
  GMainContext *context;
  GMainLoop *loop;
  GSource *bus_source, *tick_source;
  gboolean is_live, seeking, size_notified;
  gboolean missing_audio_decoder;
  gint notified_w, notified_h;
  GstState target;
  gint64 pending_seek_ms;       /* -1 = none */
  gdouble rate;
} Zeb;

/* ------------------------------------------------------------------ */
/* JNI plumbing                                                        */
/* ------------------------------------------------------------------ */

static JavaVM *java_vm;
static pthread_key_t current_jni_env;
static jmethodID on_video_size_method;

static void
detach_current_thread (void *env)
{
  if (java_vm)
    (*java_vm)->DetachCurrentThread (java_vm);
}

static JNIEnv *
get_jni_env (void)
{
  JNIEnv *env = pthread_getspecific (current_jni_env);
  if (env == NULL) {
    JavaVMAttachArgs args;
    args.version = JNI_VERSION_1_6;
    args.name = "ZebGst";
    args.group = NULL;
    if ((*java_vm)->AttachCurrentThread (java_vm, &env, &args) < 0) {
      LOGE ("Failed to attach thread to the JVM");
      return NULL;
    }
    pthread_setspecific (current_jni_env, env);
  }
  return env;
}

static void
notify_video_size (Zeb * z, gint w, gint h)
{
  JNIEnv *env;
  if (!z->listener || !on_video_size_method)
    return;
  env = get_jni_env ();
  if (!env)
    return;
  (*env)->CallVoidMethod (env, z->listener, on_video_size_method, (jint) w,
      (jint) h);
  if ((*env)->ExceptionCheck (env)) {
    (*env)->ExceptionClear (env);
    LOGW ("Listener threw while reporting the video size");
  }
}

/* ------------------------------------------------------------------ */
/* Helpers (app thread)                                                */
/* ------------------------------------------------------------------ */

static void
set_error (Zeb * z, const gchar * why)
{
  LOGE ("ERROR: %s", why ? why : "unknown");
  g_mutex_lock (&z->lock);
  z->error = TRUE;
  g_mutex_unlock (&z->lock);
}

static void
request_state (Zeb * z, GstState s)
{
  GstStateChangeReturn r;
  if (!z->pipeline)
    return;
  z->target = s;
  r = gst_element_set_state (z->pipeline, s);
  if (r == GST_STATE_CHANGE_FAILURE)
    set_error (z, "state change failed");
}

/* Reads the pixel-aspect-corrected size of the current video stream (0,0 if none). */
static void
query_video_size (Zeb * z, gint * w, gint * h)
{
  GstPad *pad = NULL;
  *w = 0;
  *h = 0;
  g_signal_emit_by_name (z->pipeline, "get-video-pad", 0, &pad);
  if (pad) {
    GstCaps *caps = gst_pad_get_current_caps (pad);
    if (caps) {
      GstVideoInfo info;
      if (gst_video_info_from_caps (&info, caps)) {
        gint pn = GST_VIDEO_INFO_PAR_N (&info);
        gint pd = GST_VIDEO_INFO_PAR_D (&info);
        gint64 dw = GST_VIDEO_INFO_WIDTH (&info);
        if (pn > 0 && pd > 0)
          dw = (dw * pn + pd / 2) / pd;
        *w = (gint) dw;
        *h = GST_VIDEO_INFO_HEIGHT (&info);
      }
      gst_caps_unref (caps);
    }
    gst_object_unref (pad);
  }
}

/* Tells Java (SurfaceTexture buffer size) and the sink about a new video size. */
static void
publish_video_size (Zeb * z, gint w, gint h)
{
  GstObject *ov = NULL;

  if (w <= 0 || h <= 0)
    return;
  g_mutex_lock (&z->lock);
  z->width = w;
  z->height = h;
  if (z->overlay)
    ov = gst_object_ref (z->overlay);
  g_mutex_unlock (&z->lock);

  if (w != z->notified_w || h != z->notified_h) {
    z->notified_w = w;
    z->notified_h = h;
    notify_video_size (z, w, h);       /* Java: setDefaultBufferSize(w, h) */
  }
  if (ov) {
    gst_video_overlay_set_render_rectangle (GST_VIDEO_OVERLAY (ov), 0, 0, w, h);
    gst_video_overlay_expose (GST_VIDEO_OVERLAY (ov));
    gst_object_unref (ov);
  }
  z->size_notified = TRUE;
}

static void
refresh_info (Zeb * z)
{
  gint64 pos = -1, dur = -1;
  gint w = 0, h = 0;
  gboolean ready, seeking, eos;

  if (!z->pipeline)
    return;

  g_mutex_lock (&z->lock);
  ready = z->ready;
  eos = z->eos;
  dur = z->duration_ms;
  g_mutex_unlock (&z->lock);
  seeking = z->seeking;
  if (!ready)
    return;

  if (dur < 0) {
    gint64 d = 0;
    if (gst_element_query_duration (z->pipeline, GST_FORMAT_TIME, &d)
        && d > 0)
      dur = d / GST_MSECOND;
    else
      dur = z->is_live ? 0 : -1;
  }
  if (!seeking && !eos) {
    gint64 p = 0;
    if (gst_element_query_position (z->pipeline, GST_FORMAT_TIME, &p) && p >= 0)
      pos = p / GST_MSECOND;
  }

  query_video_size (z, &w, &h);
  if (w > 0 && h > 0 && (w != z->notified_w || h != z->notified_h))
    publish_video_size (z, w, h);

  g_mutex_lock (&z->lock);
  if (dur >= 0)
    z->duration_ms = dur;
  if (pos >= 0)
    z->position_ms = pos;
  else if (eos && z->duration_ms > 0)
    z->position_ms = z->duration_ms;
  g_mutex_unlock (&z->lock);
}

static void
do_seek (Zeb * z, gint64 ms)
{
  gint64 ns;
  gboolean ok;

  if (!z->pipeline)
    return;
  if (ms < 0)
    ms = 0;
  ns = ms * GST_MSECOND;
  z->seeking = TRUE;
  g_mutex_lock (&z->lock);
  z->eos = FALSE;
  z->position_ms = ms;
  g_mutex_unlock (&z->lock);

  ok = gst_element_seek (z->pipeline, z->rate, GST_FORMAT_TIME,
      GST_SEEK_FLAG_FLUSH | GST_SEEK_FLAG_ACCURATE,
      GST_SEEK_TYPE_SET, ns, GST_SEEK_TYPE_NONE, GST_CLOCK_TIME_NONE);
  if (!ok) {
    LOGW ("Seek to %" G_GINT64_FORMAT " ms was refused", ms);
    z->seeking = FALSE;
  }
}

/* ------------------------------------------------------------------ */
/* Bus handling                                                        */
/* ------------------------------------------------------------------ */

/* Streaming-thread handler: gives glimagesink our window as soon as it asks for one. */
static GstBusSyncReply
bus_sync_cb (GstBus * bus, GstMessage * msg, gpointer user_data)
{
  Zeb *z = (Zeb *) user_data;

  if (gst_is_video_overlay_prepare_window_handle_message (msg)) {
    GstObject *src = GST_MESSAGE_SRC (msg);
    if (src && GST_IS_VIDEO_OVERLAY (src) && z->window) {
      g_mutex_lock (&z->lock);
      if (z->overlay)
        gst_object_unref (z->overlay);
      z->overlay = gst_object_ref (src);
      g_mutex_unlock (&z->lock);
      gst_video_overlay_set_window_handle (GST_VIDEO_OVERLAY (src),
          (guintptr) z->window);
    }
  }
  return GST_BUS_PASS;
}

static void
on_async_done (Zeb * z)
{
  gboolean first;
  gint w, h;

  g_mutex_lock (&z->lock);
  first = !z->ready;
  g_mutex_unlock (&z->lock);

  if (first) {
    /* Size first, so Java can resize the texture BEFORE Dart starts showing it. */
    query_video_size (z, &w, &h);
    publish_video_size (z, w, h);
    g_mutex_lock (&z->lock);
    z->ready = TRUE;
    g_mutex_unlock (&z->lock);
    refresh_info (z);
    LOGI ("Ready: %dx%d", w, h);

    if (z->pending_seek_ms >= 0) {
      gint64 p = z->pending_seek_ms;
      z->pending_seek_ms = -1;
      do_seek (z, p);
    }
    g_mutex_lock (&z->lock);
    if (z->want_play && !z->buffering && !z->error) {
      g_mutex_unlock (&z->lock);
      request_state (z, GST_STATE_PLAYING);
    } else {
      g_mutex_unlock (&z->lock);
    }
  } else {
    z->seeking = FALSE;
    if (z->pending_seek_ms >= 0) {
      gint64 p = z->pending_seek_ms;
      z->pending_seek_ms = -1;
      do_seek (z, p);
    }
    refresh_info (z);
  }
}

static void
on_buffering (Zeb * z, gint percent)
{
  gboolean play, ready;

  if (z->is_live)
    return;
  g_mutex_lock (&z->lock);
  play = z->want_play;
  ready = z->ready;
  if (percent < 100) {
    gboolean was = z->buffering;
    z->buffering = TRUE;
    g_mutex_unlock (&z->lock);
    /* Pause while the buffer refills (only once a clip is really running). */
    if (!was && play && ready && z->target == GST_STATE_PLAYING)
      request_state (z, GST_STATE_PAUSED);
  } else {
    z->buffering = FALSE;
    g_mutex_unlock (&z->lock);
    if (play && ready && z->target != GST_STATE_PLAYING)
      request_state (z, GST_STATE_PLAYING);
  }
}

static void
on_element_message (Zeb * z, GstMessage * msg)
{
  const GstStructure *s = gst_message_get_structure (msg);
  const gchar *type, *detail;

  if (!s || !gst_structure_has_name (s, "missing-plugin"))
    return;
  type = gst_structure_get_string (s, "type");
  detail = gst_structure_get_string (s, "detail");
  LOGW ("Missing plugin: type=%s detail=%s", type ? type : "?",
      detail ? detail : "?");
  if (type && detail && g_str_equal (type, "decoder")) {
    if (g_str_has_prefix (detail, "video/")) {
      /* Sound without picture is not a success: let the Auto engine pick another. */
      set_error (z, "no decoder for the video stream");
    } else if (g_str_has_prefix (detail, "audio/")) {
      z->missing_audio_decoder = TRUE;
    }
  }
}

/* A film whose only audio track cannot be decoded would play silently: report it. */
static void
check_silent_film (Zeb * z)
{
  gint n_audio = 0;
  if (!z->missing_audio_decoder || !z->pipeline)
    return;
  g_object_get (z->pipeline, "n-audio", &n_audio, NULL);
  if (n_audio <= 0)
    set_error (z, "no decoder for the audio stream (silent film)");
  z->missing_audio_decoder = FALSE;
}

static gboolean
bus_cb (GstBus * bus, GstMessage * msg, gpointer user_data)
{
  Zeb *z = (Zeb *) user_data;
  gboolean from_pipeline = (GST_MESSAGE_SRC (msg) == GST_OBJECT (z->pipeline));

  switch (GST_MESSAGE_TYPE (msg)) {
    case GST_MESSAGE_ERROR:{
      GError *err = NULL;
      gchar *dbg = NULL;
      gchar *text;
      gst_message_parse_error (msg, &err, &dbg);
      text = g_strdup_printf ("%s: %s (%s)",
          GST_OBJECT_NAME (msg->src), err ? err->message : "?",
          dbg ? dbg : "");
      set_error (z, text);
      g_free (text);
      g_clear_error (&err);
      g_free (dbg);
      break;
    }
    case GST_MESSAGE_WARNING:{
      GError *err = NULL;
      gst_message_parse_warning (msg, &err, NULL);
      LOGW ("Warning from %s: %s", GST_OBJECT_NAME (msg->src),
          err ? err->message : "?");
      g_clear_error (&err);
      break;
    }
    case GST_MESSAGE_EOS:
      LOGI ("End of stream");
      g_mutex_lock (&z->lock);
      z->eos = TRUE;
      if (z->duration_ms > 0)
        z->position_ms = z->duration_ms;
      g_mutex_unlock (&z->lock);
      break;
    case GST_MESSAGE_ASYNC_DONE:
      if (from_pipeline)
        on_async_done (z);
      break;
    case GST_MESSAGE_BUFFERING:{
      gint percent = 0;
      gst_message_parse_buffering (msg, &percent);
      on_buffering (z, percent);
      break;
    }
    case GST_MESSAGE_DURATION_CHANGED:
      g_mutex_lock (&z->lock);
      z->duration_ms = -1;
      g_mutex_unlock (&z->lock);
      break;
    case GST_MESSAGE_CLOCK_LOST:
      if (z->target == GST_STATE_PLAYING) {
        gst_element_set_state (z->pipeline, GST_STATE_PAUSED);
        gst_element_set_state (z->pipeline, GST_STATE_PLAYING);
      }
      break;
    case GST_MESSAGE_LATENCY:
      gst_bin_recalculate_latency (GST_BIN (z->pipeline));
      break;
    case GST_MESSAGE_ELEMENT:
      on_element_message (z, msg);
      break;
    default:
      break;
  }
  return G_SOURCE_CONTINUE;
}

static gboolean
tick_cb (gpointer user_data)
{
  Zeb *z = (Zeb *) user_data;
  refresh_info (z);
  check_silent_film (z);
  return G_SOURCE_CONTINUE;
}

/* ------------------------------------------------------------------ */
/* Commands, always executed on the app thread                         */
/* ------------------------------------------------------------------ */

typedef struct
{
  Zeb *z;
  gint64 i;
  gdouble d;
} Cmd;

typedef void (*CmdFunc) (Cmd * c);

typedef struct
{
  CmdFunc fn;
  Cmd cmd;
} CmdBox;

static gboolean
run_cmd (gpointer user_data)
{
  CmdBox *b = (CmdBox *) user_data;
  b->fn (&b->cmd);
  g_free (b);
  return G_SOURCE_REMOVE;
}

/* Always through an idle source: g_main_context_invoke() could run the function
 * directly on the calling (Java) thread, which is exactly what we must avoid. */
static void
post (Zeb * z, CmdFunc fn, gint64 i, gdouble d)
{
  CmdBox *b;
  GSource *src;

  if (!z->context)
    return;
  b = g_new0 (CmdBox, 1);
  b->fn = fn;
  b->cmd.z = z;
  b->cmd.i = i;
  b->cmd.d = d;
  src = g_idle_source_new ();
  g_source_set_callback (src, run_cmd, b, NULL);
  g_source_attach (src, z->context);
  g_source_unref (src);
}

static void
cmd_play (Cmd * c)
{
  Zeb *z = c->z;
  gboolean ready, eos;

  g_mutex_lock (&z->lock);
  z->want_play = TRUE;
  ready = z->ready;
  eos = z->eos;
  g_mutex_unlock (&z->lock);

  if (!ready || !z->pipeline)
    return;                     /* on_async_done() starts playback */
  if (eos)
    do_seek (z, 0);
  g_mutex_lock (&z->lock);
  if (!z->buffering) {
    g_mutex_unlock (&z->lock);
    request_state (z, GST_STATE_PLAYING);
  } else {
    g_mutex_unlock (&z->lock);
  }
}

static void
cmd_pause (Cmd * c)
{
  Zeb *z = c->z;
  gboolean ready;

  g_mutex_lock (&z->lock);
  z->want_play = FALSE;
  ready = z->ready;
  g_mutex_unlock (&z->lock);
  if (ready)
    request_state (z, GST_STATE_PAUSED);
}

static void
cmd_seek (Cmd * c)
{
  Zeb *z = c->z;
  gboolean ready;

  g_mutex_lock (&z->lock);
  ready = z->ready;
  g_mutex_unlock (&z->lock);

  if (!ready) {
    z->pending_seek_ms = c->i;  /* applied when the clip is prerolled */
    return;
  }
  if (z->seeking)
    z->pending_seek_ms = c->i;  /* last one wins */
  else
    do_seek (z, c->i);
}

static void
cmd_rate (Cmd * c)
{
  Zeb *z = c->z;
  gdouble r = c->d;
  gint64 pos = 0;
  gboolean ready;

  if (r < 0.25)
    r = 0.25;
  if (r > 4.0)
    r = 4.0;
  z->rate = r;

  g_mutex_lock (&z->lock);
  ready = z->ready;
  pos = z->position_ms;
  g_mutex_unlock (&z->lock);
  if (!ready || !z->pipeline)
    return;
  {
    gint64 p = 0;
    if (gst_element_query_position (z->pipeline, GST_FORMAT_TIME, &p) && p >= 0)
      pos = p / GST_MSECOND;
  }
  do_seek (z, pos);             /* a flushing seek is how GStreamer changes the rate */
}

static void
cmd_quit (Cmd * c)
{
  if (c->z->loop)
    g_main_loop_quit (c->z->loop);
}

/* ------------------------------------------------------------------ */
/* The app thread                                                      */
/* ------------------------------------------------------------------ */

static gboolean
build_pipeline (Zeb * z)
{
  GstElement *vsink, *afilter;
  GstBus *bus;
  guint flags = 0;
  GstStateChangeReturn r;

#ifndef ZEB_HOST_TEST
  if (!z->window) {
    set_error (z, "no native window");
    return FALSE;
  }
#endif
  z->pipeline = gst_element_factory_make ("playbin", "zeb-playbin");
  if (!z->pipeline) {
    set_error (z, "playbin plugin is missing");
    return FALSE;
  }
  g_object_set (z->pipeline, "uri", z->uri, NULL);

  /* Audio + video + software volume. Subtitles are drawn by the app, not here. */
  g_object_get (z->pipeline, "flags", &flags, NULL);
  flags |= PLAY_FLAG_VIDEO | PLAY_FLAG_AUDIO | PLAY_FLAG_SOFT_VOLUME;
  flags &= ~(PLAY_FLAG_TEXT | PLAY_FLAG_VIS);
  g_object_set (z->pipeline, "flags", flags, NULL);

  /* A little more look-ahead helps on slow networks; local files are not affected. */
  g_object_set (z->pipeline, "buffer-duration", (gint64) (6 * GST_SECOND), NULL);

#ifdef ZEB_HOST_TEST
  /* Unit-test build on a desktop: no window, silent sinks that still keep the clock. */
  vsink = gst_element_factory_make ("fakesink", "zeb-videosink");
  if (vsink)
    g_object_set (vsink, "sync", TRUE, NULL);
  {
    GstElement *asink = gst_element_factory_make ("fakesink", "zeb-audiosink");
    if (asink) {
      g_object_set (asink, "sync", TRUE, NULL);
      g_object_set (z->pipeline, "audio-sink", asink, NULL);
    }
  }
#else
  vsink = gst_element_factory_make ("glimagesink", "zeb-videosink");
#endif
  if (vsink)
    g_object_set (z->pipeline, "video-sink", vsink, NULL);
  else
    LOGW ("glimagesink not available, letting playbin choose a sink");

  /* Keep the pitch when the speed changes. Wrapped in converters so any decoder output fits. */
  afilter = gst_parse_bin_from_description
      ("audioconvert ! scaletempo ! audioconvert", TRUE, NULL);
  if (afilter)
    g_object_set (z->pipeline, "audio-filter", afilter, NULL);
  else
    LOGW ("scaletempo not available: speed changes will shift the pitch");

  bus = gst_element_get_bus (z->pipeline);
  gst_bus_set_sync_handler (bus, bus_sync_cb, z, NULL);
  z->bus_source = gst_bus_create_watch (bus);
  g_source_set_callback (z->bus_source, (GSourceFunc) bus_cb, z, NULL);
  g_source_attach (z->bus_source, z->context);
  gst_object_unref (bus);

  z->tick_source = g_timeout_source_new (TICK_MS);
  g_source_set_callback (z->tick_source, tick_cb, z, NULL);
  g_source_attach (z->tick_source, z->context);

  /* PAUSED first: the clip prerolls, then on_async_done() starts playback. */
  z->target = GST_STATE_PAUSED;
  r = gst_element_set_state (z->pipeline, GST_STATE_PAUSED);
  if (r == GST_STATE_CHANGE_FAILURE) {
    set_error (z, "could not start the pipeline");
    return FALSE;
  }
  if (r == GST_STATE_CHANGE_NO_PREROLL) {
    /* Live source (RTSP, UDP, ...): no preroll and no buffering pauses. */
    z->is_live = TRUE;
    g_mutex_lock (&z->lock);
    z->ready = TRUE;
    g_mutex_unlock (&z->lock);
    request_state (z, GST_STATE_PLAYING);
  }
  return TRUE;
}

static void
teardown (Zeb * z)
{
  if (z->tick_source) {
    g_source_destroy (z->tick_source);
    g_source_unref (z->tick_source);
    z->tick_source = NULL;
  }
  if (z->pipeline) {
    GstBus *bus = gst_element_get_bus (z->pipeline);
    gst_bus_set_sync_handler (bus, NULL, NULL, NULL);
    gst_object_unref (bus);
  }
  if (z->bus_source) {
    g_source_destroy (z->bus_source);
    g_source_unref (z->bus_source);
    z->bus_source = NULL;
  }
  if (z->pipeline) {
    gst_element_set_state (z->pipeline, GST_STATE_NULL);
    gst_object_unref (z->pipeline);
    z->pipeline = NULL;
  }
  g_mutex_lock (&z->lock);
  if (z->overlay) {
    gst_object_unref (z->overlay);
    z->overlay = NULL;
  }
  g_mutex_unlock (&z->lock);
  if (z->window) {
    ANativeWindow_release (z->window);
    z->window = NULL;
  }
}

static void
zeb_free (Zeb * z)
{
  g_mutex_clear (&z->lock);
  g_cond_clear (&z->cond);
  g_free (z->uri);
  g_free (z);
}

static void *
app_function (void *userdata)
{
  Zeb *z = (Zeb *) userdata;
  gboolean skip_loop;

  z->context = g_main_context_new ();
  g_main_context_push_thread_default (z->context);
  z->loop = g_main_loop_new (z->context, FALSE);

  build_pipeline (z);

  g_mutex_lock (&z->lock);
  z->started = TRUE;
  g_cond_broadcast (&z->cond);
  skip_loop = z->quit_requested;
  g_mutex_unlock (&z->lock);

  if (!skip_loop)
    g_main_loop_run (z->loop);

  teardown (z);
  g_main_loop_unref (z->loop);
  z->loop = NULL;
  g_main_context_pop_thread_default (z->context);
  g_main_context_unref (z->context);
  z->context = NULL;

  if (z->listener) {
    JNIEnv *env = get_jni_env ();
    if (env)
      (*env)->DeleteGlobalRef (env, z->listener);
    z->listener = NULL;
  }

  g_mutex_lock (&z->lock);
  if (z->abandoned) {
    g_mutex_unlock (&z->lock);
    zeb_free (z);               /* nobody is waiting for us any more */
  } else {
    z->stopped = TRUE;
    g_cond_broadcast (&z->cond);
    g_mutex_unlock (&z->lock);
  }
  return NULL;
}

/* ------------------------------------------------------------------ */
/* Java bindings (class com.zeb.player.ZebGstNative, static methods)   */
/* ------------------------------------------------------------------ */

static Zeb *
zeb_create (const char *uri, ANativeWindow * window, jobject listener_global)
{
  Zeb *z;
  gint64 deadline;

  GST_DEBUG_CATEGORY_INIT (zeb_debug, "zebgst", 0, "ZEB Player GStreamer engine");

  z = g_new0 (Zeb, 1);
  g_mutex_init (&z->lock);
  g_cond_init (&z->cond);
  z->rate = 1.0;
  z->want_play = TRUE;
  z->pending_seek_ms = -1;
  z->duration_ms = -1;
  z->uri = g_strdup (uri ? uri : "");
  z->window = window;
  z->listener = listener_global;
  LOGI ("Creating player for %s", z->uri);

  if (pthread_create (&z->thread, NULL, app_function, z) != 0) {
    LOGE ("pthread_create failed");
    z->listener = NULL;         /* the caller still owns the global ref */
    z->window = NULL;           /* ... and the window */
    zeb_free (z);
    return NULL;
  }

  deadline = g_get_monotonic_time () + START_TIMEOUT_US;
  g_mutex_lock (&z->lock);
  while (!z->started) {
    if (!g_cond_wait_until (&z->cond, &z->lock, deadline))
      break;
  }
  if (!z->started)
    LOGW ("Pipeline did not start within the time limit");
  g_mutex_unlock (&z->lock);
  return z;
}

static void
zeb_snapshot (Zeb * z, jlong v[9])
{
  memset (v, 0, 9 * sizeof (jlong));
  if (!z) {
    v[1] = 1;
    return;
  }
  g_mutex_lock (&z->lock);
  v[0] = z->ready && !z->error;
  v[1] = z->error;
  v[2] = z->want_play && z->ready && !z->eos && !z->error;
  v[3] = z->position_ms;
  v[4] = z->duration_ms > 0 ? z->duration_ms : 0;
  v[5] = z->width;
  v[6] = z->height;
  v[7] = z->buffering;
  v[8] = z->eos;
  g_mutex_unlock (&z->lock);
}

static void
zeb_destroy (Zeb * z)
{
  gint64 deadline;
  gboolean done;

  if (!z)
    return;
  LOGI ("Destroying player");
  g_mutex_lock (&z->lock);
  z->quit_requested = TRUE;
  g_mutex_unlock (&z->lock);
  post (z, cmd_quit, 0, 0);

  deadline = g_get_monotonic_time () + STOP_TIMEOUT_US;
  g_mutex_lock (&z->lock);
  while (!z->stopped) {
    if (!g_cond_wait_until (&z->cond, &z->lock, deadline))
      break;
  }
  done = z->stopped;
  if (!done)
    z->abandoned = TRUE;
  g_mutex_unlock (&z->lock);

  if (done) {
    pthread_join (z->thread, NULL);
    zeb_free (z);
  } else {
    LOGW ("Teardown is slow; the worker thread will finish and free it");
    pthread_detach (z->thread);
  }
}

static jlong
native_create (JNIEnv * env, jclass klass, jstring juri, jobject surface,
    jobject listener)
{
  Zeb *z;
  const char *uri;
  ANativeWindow *window = NULL;
  jobject glistener = NULL;

  if (!gst_is_initialized ()) {
    LOGE ("GStreamer is not initialised (GStreamer.init was not called)");
    return 0;
  }
  uri = (*env)->GetStringUTFChars (env, juri, NULL);
  if (surface)
    window = ANativeWindow_fromSurface (env, surface);
  if (listener)
    glistener = (*env)->NewGlobalRef (env, listener);

  z = zeb_create (uri, window, glistener);
  if (uri)
    (*env)->ReleaseStringUTFChars (env, juri, uri);
  if (!z) {
    if (window)
      ANativeWindow_release (window);
    if (glistener)
      (*env)->DeleteGlobalRef (env, glistener);
    return 0;
  }
  return (jlong) (intptr_t) z;
}

static void
native_play (JNIEnv * env, jclass klass, jlong h)
{
  Zeb *z = (Zeb *) (intptr_t) h;
  if (z)
    post (z, cmd_play, 0, 0);
}

static void
native_pause (JNIEnv * env, jclass klass, jlong h)
{
  Zeb *z = (Zeb *) (intptr_t) h;
  if (z)
    post (z, cmd_pause, 0, 0);
}

static void
native_seek (JNIEnv * env, jclass klass, jlong h, jlong ms)
{
  Zeb *z = (Zeb *) (intptr_t) h;
  if (z)
    post (z, cmd_seek, (gint64) ms, 0);
}

static void
native_set_rate (JNIEnv * env, jclass klass, jlong h, jdouble rate)
{
  Zeb *z = (Zeb *) (intptr_t) h;
  if (z)
    post (z, cmd_rate, 0, (gdouble) rate);
}

/* [0] ready  [1] error  [2] playing  [3] position ms  [4] duration ms
 * [5] width  [6] height [7] buffering [8] ended */
static jlongArray
native_state (JNIEnv * env, jclass klass, jlong h)
{
  jlong v[9];
  jlongArray out;

  zeb_snapshot ((Zeb *) (intptr_t) h, v);
  out = (*env)->NewLongArray (env, 9);
  if (out)
    (*env)->SetLongArrayRegion (env, out, 0, 9, v);
  return out;
}

static void
native_destroy (JNIEnv * env, jclass klass, jlong h)
{
  zeb_destroy ((Zeb *) (intptr_t) h);
}

static JNINativeMethod native_methods[] = {
  {"nativeCreate",
      "(Ljava/lang/String;Landroid/view/Surface;Lcom/zeb/player/ZebGstNative$Listener;)J",
      (void *) native_create},
  {"nativePlay", "(J)V", (void *) native_play},
  {"nativePause", "(J)V", (void *) native_pause},
  {"nativeSeek", "(JJ)V", (void *) native_seek},
  {"nativeSetRate", "(JD)V", (void *) native_set_rate},
  {"nativeState", "(J)[J", (void *) native_state},
  {"nativeDestroy", "(J)V", (void *) native_destroy},
};

jint
JNI_OnLoad (JavaVM * vm, void *reserved)
{
  JNIEnv *env = NULL;
  jclass klass, listener;

  java_vm = vm;
  if ((*vm)->GetEnv (vm, (void **) &env, JNI_VERSION_1_6) != JNI_OK) {
    LOGE ("Could not get JNIEnv");
    return JNI_ERR;
  }
  klass = (*env)->FindClass (env, "com/zeb/player/ZebGstNative");
  if (!klass) {
    LOGE ("Class com.zeb.player.ZebGstNative not found");
    (*env)->ExceptionClear (env);
    return JNI_ERR;
  }
  if ((*env)->RegisterNatives (env, klass, native_methods,
          G_N_ELEMENTS (native_methods)) < 0) {
    LOGE ("RegisterNatives failed");
    (*env)->ExceptionClear (env);
    return JNI_ERR;
  }
  listener = (*env)->FindClass (env, "com/zeb/player/ZebGstNative$Listener");
  if (!listener) {
    (*env)->ExceptionClear (env);
    return JNI_ERR;
  }
  on_video_size_method = (*env)->GetMethodID (env, listener, "onVideoSize", "(II)V");
  if (!on_video_size_method) {
    (*env)->ExceptionClear (env);
    return JNI_ERR;
  }
  pthread_key_create (&current_jni_env, detach_current_thread);
  return JNI_VERSION_1_6;
}
