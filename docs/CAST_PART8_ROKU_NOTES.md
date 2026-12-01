# Cast Part 8 - Roku + final merge

## What is new
- **Roku** (stick, box or Roku TV) now appears in the Cast list by itself (`roku_discovery.dart`)
  and is controlled through Roku's own HTTP interface on port 8060 (`roku_session.dart`).
  Works: play a video / song from the phone, play, pause, stop (Home), position + state, volume keys.
  Seeking is done in steps of about 10 s (Right / Left keys), also used to continue from the phone's position; not exact.
  Does not work (Roku limits, not the app): phone subtitles, audio track, speed.
- On the Roku: Settings > System > Advanced system settings > Control by mobile apps > Network access
  must be **Default** or **Permissive**.
- Roku plays the video through its built-in "Roku Media Player": mp4 / mkv / mov / hls are fine, other
  formats (avi, wmv ...) may not play. If the first request is refused the app tries the second form.
- `CastDevice` got a `roku` flag; `cast_controller.dart`, `cast_ui.dart`, `cast_text2.dart` changed a little.

## Also in this bundle
- Part 7 (Chromecast, DLNA, Kodi, TV browser, subtitles, speed, audio track) - see CAST_PART7_NOTES.md.
- `lib/features/cast/v2/` : Part 6 advanced + Google Cast parts 1-6 as ready-made, tested library code
  (format doctor, queue, health monitor, log, quirk store, noise volume, sleep cast, Cast v2 helpers ...).
  They are NOT connected to the Cast screen: the screen already does these jobs through Part 7.
  Nothing imports them, so they cannot break the app; `flutter test` runs their unit tests.
- `test/features/cast/v2/tv_session_test.dart` was fixed (missing import).
- `CastRemuxNative.kt` was left out on purpose (never compiled, not used by anything).

## Honest limits
- Not tried on a real TV. The Roku code was run against a fake Roku server (play, poll, pause, volume, close).
- Roku's exact media-player request is based on Roku's published control interface; real Roku models
  may differ in what files they accept.
