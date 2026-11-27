# Player engines

All three engines are required and will sit behind one `PlayerEngine` interface:

| Folder      | Engine                  | Role                                        |
|-------------|-------------------------|---------------------------------------------|
| `media3/`   | Media3 (ExoPlayer)      | First choice: hardware decoding, low power  |
| `libvlc/`   | libVLC                  | RTSP/RTMP/UDP/IPTV and odd containers       |
| `media_kit/`| FFmpeg via media_kit    | Uncommon codecs and streams                 |

Settings lets the user pick an engine manually; when playback fails the app
offers to switch to the next engine. No engine is ever removed without the
owner's approval. Implemented in build stages 2 and 3.

## Owner request (27 Nov 2026): add mpv and GStreamer later
Status: recorded, NOT yet integrated. Keep all existing engines.
- mpv: for video rendering and colour management (desktop performance later).
  Note: media_kit (the FFmpeg engine) already runs on libmpv.
- GStreamer: processing pipelines and fallback. Needs native Android (NDK)
  integration; check APK size, minSdk and 16 KB alignment first.
