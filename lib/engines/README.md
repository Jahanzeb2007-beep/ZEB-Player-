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

## Owner request (27 Nov 2026): add mpv and GStreamer
- mpv: media_kit (the "ffmpeg"/"mpv" engines) runs on libmpv. Done.
- GStreamer: integrated as engine `gstreamer` (native/gstreamer, docs/GSTREAMER_NOTES.md). It is part of the Auto
  engine order and appears only when the module was built into the app.
