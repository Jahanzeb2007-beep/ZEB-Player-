# Feature batch (Dec 6 2026)

1. DLNA / UPnP browse: lib/features/network/dlna_browser.dart, "DLNA" tab in Network tab.
2. Two-finger speed: player_screen.dart (+ switch in More player options).
3. HW+ decode mode: decode_mode.dart, player_engine.dart (mpv: mediacodec zero-copy first).
4. Decode change during playback: player menu > "Video decoding" (restarts at same position).
5. PiP buttons: MainActivity.kt + player_extras.dart (Back/Play/Forward, Previous/Next, Play only, none).
6. Manual folder order: library_screen.dart ("Arrange folders" button, saved on this phone).
7. Share video (Android share sheet): share_video.dart, library long-press and player menu.

Tests: test/dlna_browser_test.dart (new), test/decode_mode_test.dart (HW+ added).
