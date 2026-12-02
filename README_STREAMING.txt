ZEB Player - streaming files (open this zip at the repo ROOT; the paths below are already the repo paths)

CHANGED existing files (full new versions; only these lines were added or replaced):
  pubspec.yaml                          +youtube_player_iframe, +assets/streaming/channels.json
  lib/engines/player_engine.dart        Media3 / libVLC / libmpv can open web links (headers, buffer plan, quiet-audio)
  lib/engines/zeb_engine.dart           1 line: engine lab may re-order engines for a web stream
  lib/features/player/player_screen.dart  3 lines: engine result memory + "TV already connected: show the stream on the TV too"
  lib/features/home/home_screen.dart    Network tab shows the New Stream screen (was "coming soon")

NEW files:
  lib/features/streaming/*              the streaming module (23 files)
  assets/streaming/channels.json        channel list (only licensed + proof + own country + working)
  test/features/streaming/*_test.dart   unit tests
  tool/streaming_selfcheck.dart         runs every function for real against a local test server
  tool/streaming_channels_check.dart    checks the channel list rules and which channels answer now
  .github/workflows/streaming-check.yml the check workflow: Actions > "ZEB Player - STREAMING CHECK" > Run workflow

NOT touched: subtitles (already removed in this version), AndroidManifest (cleartext is already allowed), the Cast code
(it already sends http/https streams to the TV by itself).

Not compiled when written (no Flutter SDK was available). Run the STREAMING CHECK workflow first: its summary shows every
error and every function's result.
