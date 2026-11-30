# ZEB Player roadmap

| Part | Content | Status |
|------|---------|--------|
| 1 | Structure, logo, icon, splash, CI, 16 KB check | done, tested |
| 2 | Library, player, 4 engines, fallback, resume, basic subtitles | done, tested |
| 3 | Auto engine, engines + slots, gestures, subtitles, Audio Studio, analyzer, screen modes, PiP | built, needs device test |
| 3B | Own FFmpeg engine (zebff), DTS / AC3 / E-AC3 / TrueHD, licence guard | done, needs a build + device test |
| 3C | Fixes pass on Part 3 / 3B code | done, needs a build + device test |
| 3D | ZebEngine router (single entry point, low-RAM aware ordering), first-launch language picker (9 languages, RTL), notification Play/Pause/Stop, dual subtitles, bug-fix pass | this ZIP, needs a build + device test |
| M1 | Cleanup, bounded caches, memory-pressure handling, engine fault isolation, adaptive playback tuning and legacy-media watchdog | implemented in source; needs build and device tests |
| M2 | One-tap screen enlarge, language asked once, clean child lock, folder library, video thumbnails | implemented in source; needs build and device tests |
| 4 | Secure Vault, PIN, fingerprint, Recovery Key, Owner Info (Keystore), encrypted backup, Privacy page | existing PV2–PV13 work; needs build and device tests |
| 5 | Streaming, M3U, YouTube channel, Chromecast | Chromecast first build done (docs/PART5_CAST_NOTES.md); rest planned |
| 6 | Remaining Advanced Systems, music player | planned |
