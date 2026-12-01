# GStreamer engine - notes

## What GStreamer is for in ZEB Player
GStreamer is a pipeline framework: source -> demux -> decode -> convert -> render. ZEB Player uses it
(offline and online) as:
1. **Streaming engine** - RTSP, RTP, UDP, TCP, SRT, RTMP, HLS, DASH and HTTP(S). For rtsp/rtmp/rtp/udp/srt/mms
   URLs the Auto engine starts on GStreamer.
2. **Compatibility engine** - own demuxers (MP4, MKV, AVI, FLV, OGG, ASF, MPEG-TS/PS ...) and, when allowed,
   the FFmpeg decoders (gst-libav), so files that other engines refuse can still play.
3. **Independent fall-back** - if another engine fails or has no sound, Auto moves on to it (it is before
   Android's weak system player in every list). Local files work with no internet.

Hardware decoding: `androidmedia` plugin (MediaCodec). Audio out: OpenSL ES. Video out: OpenGL ES into a Flutter
texture. Speed changes keep the pitch (scaletempo).

## Auto-engine rules (`lib/engines/auto_engine.dart`, `AutoEngine.preference`)
- live stream scheme -> GStreamer first
- AC3/DTS audio -> zebff, ffmpeg, mpv, libvlc, **gstreamer**, media3, system
- legacy formats / software-only phones -> ... **gstreamer** before media3 and system
- default local video -> media3 first, GStreamer after libvlc/ffmpeg/mpv
- Audio Studio effects -> unchanged (GStreamer cannot apply them)
- rotated videos -> GStreamer last (the GL sink does not rotate)
- the "silent film guard" also applies: a missing video decoder, or an undecodable only-audio-track, is reported as
  an error so Auto switches engine instead of showing a mute / black film.

## Build
`tool/build_gstreamer_ext.sh` (run by `.github/workflows/android-build.yml` before "Prepare Android project"):
downloads `gstreamer-1.0-android-universal-<ver>` (1.26.11, then 1.26.10, 1.26.9, 1.26.8, 1.26.7; the 1.24 line is no longer on the server) from gstreamer.freedesktop.org,
verifies the SHA-256, checks the SDK's FFmpeg is LGPL-only (otherwise gst-libav is left out), runs ndk-build for
armeabi-v7a + arm64-v8a with 16 KB alignment, and creates `third_party/zebgst`.
If it cannot build, it prints a warning and the app is built **without** the engine (nothing else breaks).
Set `ZEB_GST_REQUIRED=1` on that step to fail the build instead.

## Licences
GStreamer + selected plugins: LGPL-2.1+ (notice added to Settings > Open source licenses). No GPL plugins:
`Android.mk` lists only LGPL/permissive ones and stops the build if a GPL one appears.

## Known limits (honest list)
- APK size grows (GStreamer + plugins are about 25-45 MB per ABI before compression; drop `libav` in `Android.mk`
  to save ~12 MB per ABI).
- No audio effects, no embedded-subtitle track selection in this engine yet, no rotated-video support.
- Only armeabi-v7a and arm64-v8a (same as the rest of the app).
- The C bridge was tested on a desktop with the real GStreamer 1.24 (play, pause, seek, scrub, speed, end of
  stream, bad file, fast create/destroy, with AddressSanitizer). The Android-only parts (glimagesink on a
  SurfaceTexture, MediaCodec, OpenSL ES) can only be proven on a phone: please test one video on a device.
