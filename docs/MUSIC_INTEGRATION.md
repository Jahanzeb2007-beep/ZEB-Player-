# ZEB Music Module — Integration & Build Checklist

> **Start with `MAIN_INTEGRATION_GAPS.md`.** Several paths below (`lib/ui/home_screen.dart`, `library_db.dart`, `user_db.dart`, `core/engine/`) are named differently in the real main repo, and the module needs host APIs the main repo does not have yet.

> **Important Honesty Note:** This module was authored without a local Flutter/Gradle compiler in the generation environment. **Your first GitHub Actions run is the first real compile.** Every Dart, Kotlin, and XML file was written against Flutter 3.32.8, Dart 3.6+, and Android SDK 35/36 (`minSdk 21`).

---

## Option A: Merge into the Main ZEB Player Repository

**DO NOT copy `host_stubs/`, `standalone_apk/`, or `.github/` into ZEB Player.** Those folders exist only so the module can be compiled as a standalone APK or analyzed in isolation.

### 1. Copy Module Files
Copy the following directories into the root of `zeb_player/`:
- `lib/features/music/` → `lib/features/music/`
- `lib/data/db/music_library_tables.dart` → `lib/data/db/music_library_tables.dart`
- `lib/data/db/music_user_tables.dart` → `lib/data/db/music_user_tables.dart`
- `lib/data/services/music_*.dart` → `lib/data/services/`
- `android_overrides/app/src/main/kotlin/com/zeb/player/MusicNative.kt`
- `android_overrides/app/src/main/kotlin/com/zeb/player/MusicSession.kt`
- `android_overrides/app/src/main/kotlin/com/zeb/player/MusicBrowserService.kt`
- `android_overrides/app/src/main/kotlin/com/zeb/player/MusicWidgetBase.kt` (replaces the old MusicWidgetProvider.kt; holds all 4 widget sizes)
- `android_overrides/app/src/main/kotlin/com/zeb/player/ZebHyperNative.kt`
- `android_overrides/app/src/main/cpp/` (HyperCore C11/C++17 NDK sources + CMakeLists.txt)
- `android_overrides/app/src/main/kotlin/com/zeb/player/PlaybackService.kt` (backward-compatible replacement)
- `android_overrides/app/src/main/res/layout/zeb_music_widget_{small,mini,square,large}.xml`
- `android_overrides/app/src/main/res/xml/zeb_music_widget_{small,mini,square,large}_info.xml`
- `android_overrides/app/src/main/res/xml/automotive_app_desc.xml`
- `test/music/` → `test/music/`
- `docs/MUSIC_*.md` → `docs/`

### 2. Zero New `pubspec.yaml` Packages Required
The module uses zero additional third-party pubspec packages (pure-Dart ZIP codec, ID3v2 parser/writer, CUE/LRC parsers, and platform `MediaSession` / `MediaBrowserService`).

### 3. Patch `MainActivity.kt` (3 lines)
Inside `android_overrides/app/src/main/kotlin/com/zeb/player/MainActivity.kt`:
```kotlin
override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    // Add this line:
    MusicNative.register(flutterEngine, this)
}

override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    if (!MusicNative.onActivityResult(requestCode, resultCode, data)) {
        super.onActivityResult(requestCode, resultCode, data)
    }
}
```

### 4. Patch `AndroidManifest.xml` (template in `tool/prepare_android.py` or `android_overrides/`)
Insert the contents of `android_overrides/app/src/main/AndroidManifest.music.xml.snippet` inside `<application>...</application>`.

### 5. Patch Drift Databases (`schemaVersion` 1 → 2, additive only)
In `lib/data/db/library_db.dart`:
```dart
import 'music_library_tables.dart';

@DriftDatabase(tables: [
  // existing v1 tables...,
  MusicTrackMeta, CueSheets, CueTracks, WaveformPeaks, LibraryHealthIssues,
])
// Bump schemaVersion => 2;
// Inside migration.onUpgrade:
if (from < 2) {
  await MusicLibraryMigration.applyV2(m);
}
```
In `lib/data/db/user_db.dart`:
```dart
import 'music_user_tables.dart';

@DriftDatabase(tables: [
  // existing v1 tables...,
  MusicQueues, MusicQueueItems, MusicPlayLogs, TagEditHistory,
  DeviceEqProfiles, TrackSpeedPrefs, ReplayGainCache, MusicSettingsKv,
])
// Bump schemaVersion => 2;
// Inside migration.onUpgrade:
if (from < 2) {
  await MusicUserMigration.applyV2(m);
}
```

### 6. Patch `HomeScreen` NavigationBar (4th Destination)
In `lib/ui/home_screen.dart` (or equivalent):
```dart
import 'package:zeb_player/features/music/ui/music_home.dart';

// Add MusicHome() to IndexedStack children:
const [LibraryScreen(), NetworkScreen(), SettingsScreen(), MusicHome()]

// Add 4th NavigationDestination:
NavigationDestination(
  icon: Icon(Icons.music_note_outlined),
  selectedIcon: Icon(Icons.music_note_rounded),
  label: 'Music',
)
```

### 7. Verify Import Mapping
Ensure the main repo exports or aligns these contract symbols (matching `host_stubs/lib/core/host_contracts.dart` or adjust imports in `lib/features/music/`):
- `MediaKey.forFile(pathOrUri, sizeBytes: ...)`
- `VaultAccess.isChildLockEnabled`, `VaultAccess.moveToVault(...)`
- `AppStrings.of(context)`
- `ZebTheme.light()`, `ZebTheme.dark(amoled: ...)`
- `CastController` (isolated in `lib/data/services/music_cast_adapter.dart`)

---

## Option B: Build a Standalone ZEB Music APK via GitHub Actions

1. Extract the ZIP into a new GitHub repository.
2. Push to `main` (or trigger **Actions → Build ZEB Music Standalone APK → Run workflow**).
3. GitHub Actions executes `standalone_apk/prepare_standalone.py`, runs `flutter analyze` and `flutter test test/music/`, and outputs `zeb-music-release-apk` (`app-release.apk` for `arm64-v8a` + `armeabi-v7a`).

---

## MethodChannel Reference (`zeb/music` & `zeb/music/events`)

| Method | Arguments | Return Type |
|---|---|---|
| `queryMediaStoreAudio` | none | `List<Map<String, dynamic>>` |
| `getAlbumArtBytes` | `{uri, path, maxSize}` | `Uint8List?` |
| `requestWritePermission` | `{uris}` | `bool` |
| `requestDeletePermission` | `{uris}` | `bool` |
| `replaceFileFromTemp` | `{tempPath, targetPath, targetUri}` | `bool` |
| `moveOrRenameFile` | `{sourcePath, sourceUri, destPath}` | `Map<String, dynamic>` |
| `renameFolder` | `{folderPath, newName}` | `Map<String, dynamic>` |
| `computeReplayGain` | `{path, uri}` | `{ok, trackGainDb, trackPeak}` |
| `cancelReplayGain` | none | `bool` |
| `extractWaveformPeaks` | `{path, uri, bars}` | `List<double>` |
| `getAudioOutputRoute` | none | `{routeType, deviceKey, deviceLabel}` |
| `checkPlatformAudioEffectSupport` | none | `bool` |
| `applyPlatformAudioEffects` | `{sessionId, bands, bass, virtualizer, boost}` | `bool` |
| `updatePlaybackMetadata` | `{title, artist, album, artworkPath, durationMs, positionMs, playing, isFavorite, notifCompact}` | `bool` |
| `createPinnedShortcut` | `{id, label, kind, ref}` | `bool` |
| `updateWidgetState` | `{title, artist, playing, isFavorite, bgColor, alpha}` | `bool` |
| `scheduleWakeAlarm` | `{epochMs, queueId, enabled}` | `bool` |
| `syncAutoLibrarySnapshot` | `{json}` | `bool` |
| `analyzeAudioDna` | `{path, uri}` | `{ok, estimatedBpm, dynamicRangeDb, energyPercent, bassWeightPercent, brightnessPercent, moodLabel}` |
| `verifyAudioSpectrum` | `{path, uri}` | `{ok, ratio16kHz, ratio19kHz, sampleRateHz, verdict, possibleTranscode}` |
| `getHardwareTierProfile` | none | `{tierId, tierLabel, totalRamMb, cpuCores, sdkInt, abi, nativeLibraryLoaded, artCacheMb, waveformBars, enableBackdropBlur}` |
| `configureHyperCore` | `{sampleRateHz, contourPercent, volumeLevelIndex, subHarmonicPercent, vocalPocketPercent, softKneeLimiter}` | `bool` |
| `runHyperCoreBenchmark` | `{sampleRateHz, frames}` | `{nativeCxx, abi, microsPer1024Frames, realtimeSpeedup, outputPeak}` |

---

## New in this build (headphone auto-pause, playlists, system EQ, karaoke lyrics, widgets)

1. **MainActivity** must forward the intent data: `MusicNative.onActivityResult(requestCode, resultCode, data)` (the 2-argument form still compiles, but PLS/M3U8 import and Save-As need `data`).
2. **AndroidManifest**: paste the updated `AndroidManifest.music.xml.snippet` (it now declares four widget receivers). No new permissions are needed: playlist files use the system picker / Save dialog.
3. **New files to copy:** `lib/features/music/domain/services/playlist_import.dart`, `lib/features/music/ui/widgets/karaoke_lyrics_view.dart`, `android_overrides/.../MusicWidgetBase.kt` (delete the old `MusicWidgetProvider.kt`), the new `zeb_music_widget_{mini,square,large}.xml` layouts and `*_info.xml` files, and `test/music/playlist_import_test.dart`.
4. **Changed files:** `MusicNative.kt`, `music_channel.dart`, `music_player_controller.dart`, `lrc_parser.dart`, `now_playing_screen.dart`, `equalizer_screen.dart`, `library_tools_screen.dart`, `privacy_trust_screen.dart`, `lrc_parser_test.dart`.
5. **Still no new pubspec packages.**

