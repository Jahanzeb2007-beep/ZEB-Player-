# Third-party notices - ZEB Player

ZEB Player's own code is proprietary (see `LICENSE`). It uses the open-source components below.
The app shows these notices and the licence texts under **Settings > Open source licenses**.
This file is a technical summary, not legal advice.

## GNU LGPL libraries

| Component | Licence | Source |
|---|---|---|
| libVLC 3.7.0, ZEB's LGPL-only build (via flutter_vlc_player) | LGPL-3.0-or-later (as a whole) | Release page below |
| FFmpeg inside ZEB's audio decoders (`libffmpegJNI.so`, linked statically) | LGPL-2.1-or-later | Release page below (source + rebuild kit) |
| FFmpeg and libmpv from media_kit | LGPL | https://github.com/media-kit/libmpv-android-video-build |

Release page: https://github.com/Jahanzeb2007-beep/zeb-player-info/releases/tag/libvlc-lgpl-3.7.0-zeb1

Licence texts: `assets/licenses/`. ZEB Player's own code is not part of any of these libraries.

## Attribution

* Portions of this software are copyright (c) The FreeType Project (www.freetype.org). All rights reserved.
* This software is based in part on the work of the Independent JPEG Group.
* SQLCipher, Copyright (c) Zetetic LLC (BSD-style licence, `assets/licenses/SQLCipher.txt`).
* AndroidX Media3 / ExoPlayer: Apache-2.0.
* Google ML Kit face detection: proprietary, Google's ML Kit Terms apply. It sends technical data to Google (see the Privacy Policy).
* Flutter and the Dart packages in `pubspec.yaml`: their own licences, listed in the app.
* YouTube videos play in YouTube's embedded player under the YouTube Terms of Service.

## Before every release

1. The release page above exists and belongs to the libVLC that is inside the APK.
2. The ULTIMATE RELEASE GATE reports no GPL text (`--enable-gpl`, x264, x265) in any `.so`.
3. If `media_kit_libs_video` changed version, check its libraries again and keep a copy of its source.
