# ZEB Music Module — Open-Source Licenses

**Zero new third-party pubspec packages were added by this module.** No GPL or AGPL code is used anywhere.

## Packages Reused from ZEB Player (Section 2.1)
| Package / Component | License | Native 16 KB Alignment |
|---|---|---|
| Flutter SDK & Material 3 | BSD-3-Clause | Yes (Flutter 3.32.8) |
| `drift`, `sqlite3` | MIT | Uses host `sqlcipher_flutter_libs` |
| `shared_preferences`, `path_provider`, `path`, `crypto` | BSD-3-Clause | Pure Dart / Android SDK |
| `cryptography`, `flutter_secure_storage` | Apache-2.0 / BSD-3-Clause | Host verified |
| `video_player` (Media3) | BSD-3-Clause / Apache-2.0 | Host verified |
| `media_kit` / `flutter_vlc_player` | MIT / LGPL | Host verified |

## Module-Owned Pure Dart & Android SDK Code
- `zip_codec.dart`, `music_tag_service.dart`, `lrc_parser.dart`, `cue_parser.dart`, `mojibake_detector.dart`, `music_engine_router.dart`, `queue_manager.dart`, `sleep_timer_controller.dart`, `replay_gain_math.dart`, `multi_value_splitter.dart`: Original Apache-2.0 compatible module code using only Dart SDK (`dart:io`, `dart:convert`, `dart:typed_data`).
- `PlaybackService.kt`, `MusicSession.kt`, `MusicBrowserService.kt`, `MusicNative.kt`, `MusicWidgetProvider.kt`: Uses only standard Android SDK (`android.media.session.MediaSession`, `android.service.media.MediaBrowserService`, `MediaExtractor`, `MediaCodec`, `android.media.audiofx.*`) — zero external `.so` natives added.
- `libzeb_hyper_audio.so` (`android_overrides/.../cpp/`, `ZebHyperNative.kt`): project's own C11/C++17 source built with the NDK; no third-party code or external binaries. `companion_csharp/` is a separate .NET 8 desktop tool, not bundled in the APK.
