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
| IjkPlayer, Vitamio | - | REMOVED in Part 4A (owner decision) |
| Android system MediaPlayer | Part of Android | OK |
| NextLib / NextPlayer | GPL-3.0 | REMOVED - never use |
| mpv-android AAR, libmpv GPL builds, MPVKit-GPL | GPL | REMOVED - never use |

LGPL means: keep the licence texts and credits inside the app (Settings > "Open source licenses", added in Part 4A), keep the libraries as separate .so files, and never forbid reverse engineering
of those libraries. This file is a technical summary, not legal advice.

## Audio Studio (task 4)
No new library and no new licence. The volume boost (up to 400 %), peak limiter, bass boost, virtualizer, smart level and hiss reduction are all built from libavfilter filters that are already inside the LGPL libmpv / FFmpeg build (`volume`, `alimiter`, `bass`, `equalizer`, `stereowiden`, `dynaudnorm`, `afftdn`, `acompressor`). They are LGPL, so the app code can stay private. Do NOT add GPL-only filters (e.g. `rubberband`) or GPL audio engines.

## Owner decision (30 Nov 2026): no GPL, repository stays private for ever
- Nothing GPL may be added or shipped. The libVLC component list/screen from v5 was removed again; the app shows no per-library "what it does" text. About text is only in the English Privacy Policy ("About ZEB Player").
- OPEN RISK: the libVLC that flutter_vlc_player pulls in may contain GPL parts (libmpeg2, liba52, libdca, libpostproc, x264, x265). Check the built APK's libvlc .so before any release. If it is GPL, libVLC must be replaced by an LGPL-only build or removed (owner approval needed - libVLC is one of the three mandatory engines).

## libVLC replaced by an LGPL-only build (5 Dec 2026)
- `org.videolan.android:libvlc-all` is swapped for ZEB's own build (`tool/libvlc_lgpl/`, workflow `zeb-libvlc-lgpl.yml`, setup `tool/libvlc_lgpl_setup.py`). The engine stays; version 3.7.0.
- Release builds are blocked while that build is missing. Debug builds still use VideoLAN's binary: never share a debug APK.
- Lost compared with VideoLAN's binary: DVD playback, Lua web-page parsers, teletext through zvbi, yadif deinterlacing (linear instead), a few video/audio filters, libVLC renderer discovery.
- libVLC as built is LGPL-3.0-or-later (keeps https). This replaces the "LGPL-2.1" in the table above.
- The "OPEN RISK" and "Decision" notes in this file are history once a release is built with the LGPL AAR and passes the checks.

## Decision (5 Dec 2026): LGPL-only, source stays private
- Chosen path: LGPL libraries only, app source private (same as the 28 Nov and 30 Nov owner rules). GPL is not an option because it would force the source to be published.
- Added `LICENSE` (proprietary, all rights reserved) and `THIRD_PARTY_NOTICES.md` at the repo root.
- The ULTIMATE RELEASE GATE flagged `libvlc.so` (it contains the text `--enable-gpl`). A text match is a strong signal, not proof. Run the check at the end of `THIRD_PARTY_NOTICES.md` on the built APK. If it is confirmed, libVLC has to go.

