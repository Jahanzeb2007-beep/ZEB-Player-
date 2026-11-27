# ZEB Player - build stages

| Stage | Contents | Status |
|------|----------|--------|
| 1 | Project structure, logo, launcher icons, splash, themes, languages (EN/UR/HI), GitHub Actions build | **Done (this ZIP)** |
| 2 | Library (scan device videos, folders), permissions flow, Media3 player screen, gestures, resume position (Room/DataStore equivalent, local only) | Next |
| 3 | media_kit (FFmpeg) and libVLC engines, engine selection and automatic switching, 16 KB check | |
| 4 | Local subtitles (SRT/VTT/ASS), delay/size/colour/position, audio equalizer, bass boost, volume boost, lightweight Video Enhance, background play, PiP, notification controls | |
| 5 | Network streams (URL, M3U/IPTV, HLS, DASH, RTSP), Chromecast (local + online) | |
| 6 | PIN + fingerprint App Lock, Child Lock, Hidden Folders, Recovery Key, protected Owner Info (7-tap), encrypted backup/restore | |
| 7 | Privacy Policy (HTML for GitHub Pages + in-app), YouTube channel placement, final documentation | |

Rules for every stage: offline-first (everything local works with no internet),
no ads, no analytics, no tracking, no extra permissions without a reason,
and nothing is called "tested" unless it has actually been built and run.
