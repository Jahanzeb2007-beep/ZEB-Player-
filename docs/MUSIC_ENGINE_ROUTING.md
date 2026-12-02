# ZEB Music Module — Engine Routing Specification

Implemented as a pure-Dart deterministic function in `lib/features/music/domain/engine/music_engine_router.dart` with unit tests in `test/music/music_engine_router_test.dart`.

## Decision Table

| Job | Ordered Engine List | Reason |
|---|---|---|
| Normal local audio (`mp3`, `m4a`, `aac`, `flac`, `ogg`, `opus`, `wav`) | `media3 -> zebff -> ffmpeg -> mpv -> libvlc -> system` | Media3 uses hardware/offload decoding, lowest battery drain, and native gapless playback. |
| Formats Media3 cannot decode (`ape`, `dsf`, `dff`, `wv`, `tta`, `mpc`, `wma`, `ac3`, `eac3`, `dts`, `truehd`, `alac`, trackers) | `zebff -> ffmpeg -> mpv -> libvlc -> system` | Requires FFmpeg audio decoders. |
| Audio Studio DSP active (`AudioFx.active`: 5-band EQ, bass, virtualizer, preamp, limiter, night auto-level, denoise, mono/balance/swap, silence trim, ReplayGain) | `ffmpeg -> mpv` (fallback `media3 -> zebff -> libvlc -> system`) | `AudioFx.filter` builds libmpv `af` filter chains supported only by `ffmpeg` and `mpv`. |
| Light EQ on hardware path (optional) | `media3` with Android `Equalizer`/`BassBoost`/`Virtualizer`/`LoudnessEnhancer` | Used **only** if `checkPlatformAudioEffectSupport()` and `audioSessionId` are reliably obtained; otherwise routed to `ffmpeg`/`mpv`. |
| Crossfade (0–12s) | Two simultaneous instances of the active engine (`media3 x2`, fallback `ffmpeg/mpv x2`) | Automatically degrades to **gapless** (with a one-line user notice) when `PowerSnapshot.isConstrained` (`<= 2 GB RAM`, battery saver ON, thermal throttling, or battery `<= 15%`). |
| User-started Internet Radio / stream URL (opt-in, off by default) | `libvlc -> ffmpeg -> mpv -> media3 -> system` | libVLC handles live RTSP/RTMP/UDP/SRT/HLS/DASH streams (GStreamer was removed from ZEB Player). |
| Chromecast playback | Isolated `MusicCastAdapter` -> host `CastController` | Local LAN handoff, not a local audio engine. |
| Last resort | `system` | Android `MediaPlayer` fallback. |

## Silent Fallback & Memory
On engine failure or stall, `MusicPlayerController` records `ZebEngine.markBad(video, kind)` and silently tries the next engine in the returned list. On success, it calls `ZebEngine.remember(video, kind)`.
