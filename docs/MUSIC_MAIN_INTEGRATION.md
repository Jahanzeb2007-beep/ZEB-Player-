# ZEB Music inside ZEB Player: what was changed

Base: ZEB-Player--main__8_.zip + zeb_music_module_libvlc_final.zip (the newest module; the two
other module zips still contain GStreamer, which main removed, so they were not used).

## Changed main files
- lib/engines/audio_fx.dart (more fields, all off by default: video unchanged)
- lib/engines/player_engine.dart (setVolume on all 4 engines), lib/engines/zeb_engine.dart (lastGoodFor / badFor)
- lib/data/db/library_database.dart, user_database.dart (schema 2, new music tables only)
- lib/features/home/home_screen.dart (4th tab: Music)
- android_overrides: MainActivity.kt, AndroidManifest.xml, PlaybackService.kt (video behaviour kept)
- tool/prepare_android.py (CMake for libzeb_hyper_audio)

## Behaviour
- Boombox sound on every song with no settings. Volume is never limited; at >=85% a gentle guide shows.
- Battery Saver does not turn features off. Hot phone or battery <=15% (not charging): effects rest, comes back by itself.
- Music keeps playing with the app in the background or closed (foreground service + lock screen controls).
- Music data lives in the User Data database (music_settings_kv); the song list stays a rebuildable file cache.
