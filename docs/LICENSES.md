# Licences and the "no forced source disclosure" rule

Owner rule (28 Nov 2026): ZEB Player's source code must never have to be published.
Any library that would force that (GPL / AGPL, or LGPL used in a way that requires
publishing the app) is removed.

| Component | Licence | Status |
|-----------|---------|--------|
| Flutter, video_player, shared_preferences | BSD-3 | OK |
| Media3 / ExoPlayer, Media3 FFmpeg extension code | Apache-2.0 | OK |
| FFmpeg (own build, no GPL, no non-free) | LGPL-2.1+ | OK, keep notices |
| media_kit + libmpv (default build: `-Dgpl=false`, FFmpeg `--disable-gpl`) | MIT wrapper, LGPL libs | OK, keep notices |
| libVLC (flutter_vlc_player) | MIT wrapper, LGPL-2.1 libVLC | OK, keep notices |
| IjkPlayer (Maven build) | LGPL | Check build flags in Part 4 audit |
| Vitamio | Owner-supplied licensed AAR | Owner's responsibility; not for Play Store |
| NextLib / NextPlayer | GPL-3.0 | REMOVED - never use |
| mpv-android AAR, libmpv GPL builds, MPVKit-GPL | GPL | REMOVED - never use |

LGPL means: keep the licence texts and credits inside the app (an "Open source licenses"
screen, Part 4), keep the libraries as separate .so files, and never forbid reverse engineering
of those libraries. This file is a technical summary, not legal advice.
