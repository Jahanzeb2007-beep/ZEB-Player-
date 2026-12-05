# Third-party notices - ZEB Player

ZEB Player's own code is proprietary (see `LICENSE`). It uses the open-source components below.
The complete licence text of every Flutter / Dart package is shown inside the app under
**Settings > Open source licenses** (Flutter builds that page from the real packages).
This file is a technical summary, not legal advice.

## Libraries under the GNU LGPL (used as separate, replaceable shared libraries)

| Component | Licence | Where to get the source and the licence text |
|---|---|---|
| FFmpeg (libavcodec, libavformat, libavutil ...) - ZEB's own audio-decoder build and the one used by media_kit | LGPL-2.1 or later | https://ffmpeg.org |
| libVLC (via flutter_vlc_player) | LGPL-2.1 or later | https://www.videolan.org |
| libmpv (via media_kit) | LGPL-2.1 or later (LGPL configuration) | https://mpv.io and https://github.com/media-kit/media-kit |

How these libraries are used, as the LGPL asks:
- They are separate shared libraries inside the app package (`lib/<cpu>/libvlc.so`, `libmpv.so`,
  `libav*.so`), not compiled into ZEB Player's own code.
- A user may replace any of them with a modified build of the same library.
- `LICENSE` does not forbid reverse engineering of these libraries for that purpose.
- The source of each library is available from the addresses in the table.

## Apache-2.0

AndroidX Media3 / ExoPlayer (https://github.com/androidx/media), Google ML Kit face detection
(used offline for the optional Sleep-Smart eye check; ML Kit's own terms apply).

## Other

Flutter and the Dart packages listed in `pubspec.yaml` are under their own permissive licences
(BSD, MIT or Apache-2.0); their texts are in the in-app licence page.
YouTube videos are played in YouTube's own embedded player and stay under the YouTube Terms of
Service (https://www.youtube.com/t/terms).

## Open check before release

The libVLC build that flutter_vlc_player brings may contain GPL-only codec parts. Before every
release run, on the built APK:

    unzip -p app-release.apk lib/arm64-v8a/libvlc.so | strings | grep -m5 -i -e "--enable-gpl" -e x264 -e liba52 -e libdca

If this prints anything, libVLC must be replaced (or removed) because ZEB Player's source is
kept private and may not be combined with GPL code.
