# ZEB Player - GStreamer engine.
#
# Builds libzebgst.so (our JNI bridge) and libgstreamer_android.so (GStreamer + the
# plugins listed below, statically linked into ONE shared library).
#
# Called by tool/build_gstreamer_ext.sh, which sets GSTREAMER_ROOT_ANDROID (the unpacked
# universal GStreamer Android SDK), GSTREAMER_JAVA_SRC_DIR and GSTREAMER_ASSETS_DIR.
#
# LICENCE RULE: only LGPL / permissive plugins. GPL plugins (x264, a52dec, dtsdec, faad,
# mpeg2dec, x265, ...) are NOT in the list and a guard below stops the build if one is added.

LOCAL_PATH := $(call my-dir)

ifndef GSTREAMER_ROOT_ANDROID
$(error GSTREAMER_ROOT_ANDROID is not defined!)
endif

ifeq ($(TARGET_ARCH_ABI),armeabi-v7a)
GSTREAMER_ROOT := $(GSTREAMER_ROOT_ANDROID)/armv7
else ifeq ($(TARGET_ARCH_ABI),arm64-v8a)
GSTREAMER_ROOT := $(GSTREAMER_ROOT_ANDROID)/arm64
else ifeq ($(TARGET_ARCH_ABI),x86)
GSTREAMER_ROOT := $(GSTREAMER_ROOT_ANDROID)/x86
else ifeq ($(TARGET_ARCH_ABI),x86_64)
GSTREAMER_ROOT := $(GSTREAMER_ROOT_ANDROID)/x86_64
else
$(error Target arch ABI not supported: $(TARGET_ARCH_ABI))
endif

# ---------------------------------------------------------------------------
# Our JNI bridge
# ---------------------------------------------------------------------------
include $(CLEAR_VARS)
LOCAL_MODULE           := zebgst
LOCAL_SRC_FILES        := zebgst.c dummy.cpp
LOCAL_SHARED_LIBRARIES := gstreamer_android
LOCAL_LDLIBS           := -llog -landroid
LOCAL_CFLAGS           := -Wall -Wno-unused-parameter -Werror=implicit-function-declaration
include $(BUILD_SHARED_LIBRARY)

# ---------------------------------------------------------------------------
# GStreamer plugin selection.
# Candidates are listed by purpose; a plugin is used only if the SDK really ships its
# static library, so a name that does not exist in some SDK version never breaks the build.
# ---------------------------------------------------------------------------
GSTREAMER_NDK_BUILD_PATH := $(GSTREAMER_ROOT)/share/gst-android/ndk-build/
GSTREAMER_PLUGIN_DIR     := $(GSTREAMER_ROOT)/lib/gstreamer-1.0

# Plumbing: file/fd sources, type detection, playbin, converters, clock helpers.
ZEB_P_CORE := coreelements typefindfunctions playback app autodetect \
              audioconvert audioresample audiorate volume \
              videoconvertscale videoconvert videoscale videorate rawparse
# Containers / demuxers: MP4/MOV, MKV/WebM, AVI, FLV, OGG, ASF/WMV, MPEG-TS/PS, tags, WAV.
ZEB_P_CONTAINERS := isomp4 matroska avi flv ogg asf mpegtsdemux mpegpsdemux \
                    id3demux icydemux apetag wavparse multipart
# Parsers (needed before the hardware decoders).
ZEB_P_PARSERS := audioparsers videoparsersbad
# Decoders that are LGPL / BSD / Apache (software fall-back; hardware comes from androidmedia).
ZEB_P_CODECS := vorbis opus theora vpx flac mpg123 alaw mulaw amrnb amrwbdec jpeg png dav1d speex
# Android hardware decoders (MediaCodec), audio output (OpenSL ES), GL video output.
ZEB_P_SYSTEM := androidmedia opensles opengl
# Network: HTTP(S), RTSP/RTP, UDP/TCP, HLS/DASH, SRT, RTMP.
ZEB_P_NET := tcp udp soup rtsp rtp rtpmanager adaptivedemux2 srt rtmp2 rtmp
# Keep the pitch when playback speed changes.
ZEB_P_EFFECTS := scaletempo

# Old HLS / DASH plugins, only when the SDK has no adaptivedemux2.
ifeq ($(wildcard $(GSTREAMER_PLUGIN_DIR)/libgstadaptivedemux2.a),)
ZEB_P_NET += hls dash
endif

# libav = FFmpeg decoders (AC3, E-AC3, DTS-core, WMV, MPEG-4 ASP, DivX ...). The build script
# sets ZEB_GST_LIBAV=off when the FFmpeg inside the SDK is not LGPL-only.
ifneq ($(ZEB_GST_LIBAV),off)
ZEB_P_CODECS += libav
endif

ZEB_P_CANDIDATES := $(ZEB_P_CORE) $(ZEB_P_CONTAINERS) $(ZEB_P_PARSERS) $(ZEB_P_CODECS) \
                    $(ZEB_P_SYSTEM) $(ZEB_P_NET) $(ZEB_P_EFFECTS)

ZEB_P_PRESENT := $(sort $(foreach p,$(ZEB_P_CANDIDATES),$(if $(wildcard $(GSTREAMER_PLUGIN_DIR)/libgst$(p).a),$(p))))

# Without these the engine cannot play a normal video: stop and let the script drop the engine.
ZEB_P_REQUIRED := coreelements typefindfunctions playback isomp4 matroska androidmedia opensles opengl
ZEB_P_MISSING  := $(filter-out $(ZEB_P_PRESENT),$(ZEB_P_REQUIRED))
ifneq ($(strip $(ZEB_P_MISSING)),)
$(error ZEB GStreamer: required plugins missing from the SDK: $(ZEB_P_MISSING))
endif

# Licence guard (belt and braces).
ZEB_P_GPL := a52dec x264 x265 dtsdec faad mpeg2dec libde265 xvid dvdread dvdsub mad lame twolame \
             sidplay cdio resindvd realmedia openh264 vo-aacenc voaacenc
ZEB_P_GPL_HIT := $(filter $(ZEB_P_GPL),$(ZEB_P_PRESENT))
ifneq ($(strip $(ZEB_P_GPL_HIT)),)
$(error ZEB GStreamer: GPL / restricted plugin(s) in the list: $(ZEB_P_GPL_HIT))
endif

$(info ZEB GStreamer ($(TARGET_ARCH_ABI)) plugins: $(ZEB_P_PRESENT))

GSTREAMER_PLUGINS := $(ZEB_P_PRESENT)

# HTTPS for souphttpsrc (GIO TLS backend). Used only if the SDK ships it.
ifneq ($(wildcard $(GSTREAMER_ROOT)/lib/gio/modules/libgioopenssl.a),)
G_IO_MODULES := openssl
endif

GSTREAMER_EXTRA_DEPS := gstreamer-video-1.0 gobject-2.0
include $(GSTREAMER_NDK_BUILD_PATH)/gstreamer-1.0.mk
