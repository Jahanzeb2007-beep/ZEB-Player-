// =============================================================================
// ZEB Music Module — MethodChannel & EventChannel Bridge ('zeb/music')
// Single point of contact for all Kotlin/Android native calls.
// Every call is wrapped in try/catch with safe fallback defaults.
// =============================================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../features/music/domain/models/music_models.dart';
import '../../core/stability/ignored_error.dart';

class AudioRouteInfo {
  final OutputRouteType routeType;
  final String deviceKey;
  final String deviceLabel;
  final bool connected;

  const AudioRouteInfo({
    required this.routeType,
    required this.deviceKey,
    required this.deviceLabel,
    this.connected = true,
  });

  factory AudioRouteInfo.speaker() => const AudioRouteInfo(
    routeType: OutputRouteType.speaker,
    deviceKey: 'speaker',
    deviceLabel: 'Phone Speaker',
  );
}

class MusicChannel {
  static const MethodChannel _ch = MethodChannel('zeb/music');
  static const EventChannel _ev = EventChannel('zeb/music/events');

  static Stream<Map<String, dynamic>>? _eventStream;

  static Stream<Map<String, dynamic>> events() {
    _eventStream ??= _ev
        .receiveBroadcastStream()
        .map((dynamic event) {
          if (event is Map) {
            return Map<String, dynamic>.from(event);
          }
          return <String, dynamic>{};
        })
        .handleError((Object err) {
          debugPrint('zeb/music event error: $err');
        });
    return _eventStream!;
  }

  static Future<List<Map<String, dynamic>>> queryMediaStoreAudio() async {
    try {
      final List<dynamic>? raw = await _ch.invokeMethod<List<dynamic>>(
        'queryMediaStoreAudio',
      );
      if (raw == null) return const <Map<String, dynamic>>[];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> m) => Map<String, dynamic>.from(m))
          .toList();
    } on Object catch (e) {
      debugPrint('queryMediaStoreAudio failed: $e');
      return const <Map<String, dynamic>>[];
    }
  }

  static Future<Uint8List?> getAlbumArtBytes({
    required String uri,
    required String path,
    int maxSize = 256,
  }) async {
    try {
      return await _ch.invokeMethod<Uint8List>(
        'getAlbumArtBytes',
        <String, dynamic>{'uri': uri, 'path': path, 'maxSize': maxSize},
      );
    } on Object catch (_) {
      return null;
    }
  }

  static Future<bool> requestWritePermission(List<String> uris) async {
    try {
      final bool? ok = await _ch.invokeMethod<bool>(
        'requestWritePermission',
        <String, dynamic>{'uris': uris},
      );
      return ok ?? false;
    } on Object catch (e) {
      debugPrint('requestWritePermission failed: $e');
      return false;
    }
  }

  static Future<bool> requestDeletePermission(List<String> uris) async {
    try {
      final bool? ok = await _ch.invokeMethod<bool>(
        'requestDeletePermission',
        <String, dynamic>{'uris': uris},
      );
      return ok ?? false;
    } on Object catch (e) {
      debugPrint('requestDeletePermission failed: $e');
      return false;
    }
  }

  static Future<bool> replaceFileFromTemp({
    required String tempPath,
    required String targetPath,
    required String targetUri,
  }) async {
    try {
      final bool? ok = await _ch.invokeMethod<bool>(
        'replaceFileFromTemp',
        <String, dynamic>{
          'tempPath': tempPath,
          'targetPath': targetPath,
          'targetUri': targetUri,
        },
      );
      return ok ?? false;
    } on Object catch (e) {
      debugPrint('replaceFileFromTemp failed: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> moveOrRenameFile({
    required String sourcePath,
    required String sourceUri,
    required String destPath,
  }) async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>(
            'moveOrRenameFile',
            <String, dynamic>{
              'sourcePath': sourcePath,
              'sourceUri': sourceUri,
              'destPath': destPath,
            },
          );
      if (res != null) return Map<String, dynamic>.from(res);
    } on Object catch (e) {
      debugPrint('moveOrRenameFile failed: $e');
    }
    return <String, dynamic>{'ok': false, 'error': 'Native move failed'};
  }

  static Future<Map<String, dynamic>> renameFolder({
    required String folderPath,
    required String newName,
  }) async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>(
            'renameFolder',
            <String, dynamic>{'folderPath': folderPath, 'newName': newName},
          );
      if (res != null) return Map<String, dynamic>.from(res);
    } on Object catch (e) {
      debugPrint('renameFolder failed: $e');
    }
    return <String, dynamic>{'ok': false, 'error': 'Folder rename failed'};
  }

  static Future<({bool ok, double trackGainDb, double trackPeak})>
  computeReplayGain({required String path, required String uri}) async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>(
            'computeReplayGain',
            <String, dynamic>{'path': path, 'uri': uri},
          );
      if (res != null && res['ok'] == true) {
        return (
          ok: true,
          trackGainDb: (res['trackGainDb'] as num?)?.toDouble() ?? 0.0,
          trackPeak: (res['trackPeak'] as num?)?.toDouble() ?? 1.0,
        );
      }
    } on Object catch (e) {
      debugPrint('computeReplayGain failed: $e');
    }
    return (ok: false, trackGainDb: 0.0, trackPeak: 1.0);
  }

  static Future<void> cancelReplayGain() async {
    try {
      await _ch.invokeMethod<bool>('cancelReplayGain');
    } on Object catch (caught) {
      ignoredError('music_channel.cancelReplayGain', caught);
    }
  }

  static Future<List<double>> extractWaveformPeaks({
    required String path,
    required String uri,
    int bars = 96,
  }) async {
    try {
      final List<dynamic>? raw = await _ch.invokeMethod<List<dynamic>>(
        'extractWaveformPeaks',
        <String, dynamic>{'path': path, 'uri': uri, 'bars': bars},
      );
      if (raw != null && raw.isNotEmpty) {
        return raw
            .map((dynamic e) => (e as num).toDouble().clamp(0.05, 1.0))
            .toList();
      }
    } on Object catch (caught) {
      ignoredError('music_channel.extractWaveformPeaks', caught);
    }
    return const <double>[];
  }

  /// On-device Acoustic DNA analyzer (BPM via onset autocorrelation, Crest Factor DR, spectral balance).
  static Future<AudioDnaProfile?> analyzeAudioDna({
    required String mediaKey,
    required String path,
    required String uri,
  }) async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>(
            'analyzeAudioDna',
            <String, dynamic>{'path': path, 'uri': uri},
          );
      if (res != null && res['ok'] == true) {
        return AudioDnaProfile(
          mediaKey: mediaKey,
          estimatedBpm: (res['estimatedBpm'] as num?)?.toInt() ?? 100,
          dynamicRangeDb: (res['dynamicRangeDb'] as num?)?.toDouble() ?? 8.0,
          energyPercent: (res['energyPercent'] as num?)?.toInt() ?? 50,
          bassWeightPercent: (res['bassWeightPercent'] as num?)?.toInt() ?? 50,
          brightnessPercent: (res['brightnessPercent'] as num?)?.toInt() ?? 50,
          moodLabel: (res['moodLabel'] ?? 'Balanced') as String,
        );
      }
    } on Object catch (e) {
      debugPrint('analyzeAudioDna failed: $e');
    }
    return null;
  }

  /// On-device Goertzel DFT high-frequency cutoff heuristic (16 kHz / 19 kHz) to spot upsampled transcodes.
  static Future<SpectrumCheckResult?> verifyAudioSpectrum({
    required String path,
    required String uri,
  }) async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>(
            'verifyAudioSpectrum',
            <String, dynamic>{'path': path, 'uri': uri},
          );
      if (res != null && res['ok'] == true) {
        return SpectrumCheckResult(
          ratio16kHz: (res['ratio16kHz'] as num?)?.toDouble() ?? 0.0,
          ratio19kHz: (res['ratio19kHz'] as num?)?.toDouble() ?? 0.0,
          sampleRateHz: (res['sampleRateHz'] as num?)?.toInt() ?? 44100,
          verdict: (res['verdict'] ?? 'Unknown') as String,
          possibleTranscode: (res['possibleTranscode'] as bool?) ?? false,
        );
      }
    } on Object catch (e) {
      debugPrint('verifyAudioSpectrum failed: $e');
    }
    return null;
  }

  static Future<AudioRouteInfo> getAudioOutputRoute() async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>('getAudioOutputRoute');
      if (res != null) {
        final String rt = (res['routeType'] ?? 'speaker') as String;
        return AudioRouteInfo(
          routeType: OutputRouteType.values.firstWhere(
            (OutputRouteType r) => r.name == rt,
            orElse: () => OutputRouteType.speaker,
          ),
          deviceKey: (res['deviceKey'] ?? 'speaker') as String,
          deviceLabel: (res['deviceLabel'] ?? 'Phone Speaker') as String,
        );
      }
    } on Object catch (caught) {
      ignoredError('music_channel.getAudioOutputRoute', caught);
    }
    return AudioRouteInfo.speaker();
  }

  static Future<bool> checkPlatformAudioEffectSupport() async {
    try {
      final bool? ok = await _ch.invokeMethod<bool>(
        'checkPlatformAudioEffectSupport',
      );
      return ok ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  static Future<bool> applyPlatformAudioEffects({
    required int sessionId,
    required List<double> bands,
    required int bass,
    required int virtualizer,
    required int boost,
  }) async {
    try {
      final bool? ok = await _ch
          .invokeMethod<bool>('applyPlatformAudioEffects', <String, dynamic>{
            'sessionId': sessionId,
            'bands': bands,
            'bass': bass,
            'virtualizer': virtualizer,
            'boost': boost,
          });
      return ok ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  static Future<void> updatePlaybackMetadata({
    required String title,
    required String artist,
    required String album,
    required String artworkPath,
    required int durationMs,
    required int positionMs,
    required bool playing,
    required bool isFavorite,
    bool notifCompact = false,
  }) async {
    try {
      await _ch.invokeMethod<bool>('updatePlaybackMetadata', <String, dynamic>{
        'title': title,
        'artist': artist,
        'album': album,
        'artworkPath': artworkPath,
        'durationMs': durationMs,
        'positionMs': positionMs,
        'playing': playing,
        'isFavorite': isFavorite,
        'notifCompact': notifCompact,
      });
    } on Object catch (e) {
      debugPrint('updatePlaybackMetadata failed: $e');
    }
  }

  static Future<bool> createPinnedShortcut({
    required String id,
    required String label,
    required String kind,
    required String ref,
  }) async {
    try {
      final bool? ok = await _ch.invokeMethod<bool>(
        'createPinnedShortcut',
        <String, dynamic>{'id': id, 'label': label, 'kind': kind, 'ref': ref},
      );
      return ok ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  static Future<void> updateWidgetState({
    required String title,
    required String artist,
    required bool playing,
    required bool isFavorite,
    int bgColor = 0xFF0F172A,
    int alpha = 235,
    String? artworkPath,
  }) async {
    try {
      await _ch.invokeMethod<bool>('updateWidgetState', <String, dynamic>{
        'title': title,
        'artist': artist,
        'playing': playing,
        'isFavorite': isFavorite,
        'bgColor': bgColor,
        'alpha': alpha,
        if (artworkPath != null) 'artworkPath': artworkPath,
      });
    } on Object catch (caught) {
      ignoredError('music_channel.updateWidgetState', caught);
    }
  }

  static Future<bool> scheduleWakeAlarm({
    required int epochMs,
    required String queueId,
    required bool enabled,
  }) async {
    try {
      final bool? ok = await _ch.invokeMethod<bool>(
        'scheduleWakeAlarm',
        <String, dynamic>{
          'epochMs': epochMs,
          'queueId': queueId,
          'enabled': enabled,
        },
      );
      return ok ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  static Future<void> syncAutoLibrarySnapshot(String jsonSnapshot) async {
    try {
      await _ch.invokeMethod<bool>('syncAutoLibrarySnapshot', <String, dynamic>{
        'json': jsonSnapshot,
      });
    } on Object catch (caught) {
      ignoredError('music_channel.syncAutoLibrarySnapshot', caught);
    }
  }

  /// Opens the Android system equalizer (ACTION_DISPLAY_AUDIO_EFFECT_CONTROL_PANEL).
  /// Returns false when no system EQ app exists on the device.
  static Future<bool> openSystemEqualizer({int sessionId = 0}) async {
    try {
      final bool? ok = await _ch.invokeMethod<bool>(
        'openSystemEqualizer',
        <String, dynamic>{'sessionId': sessionId},
      );
      return ok ?? false;
    } on Object catch (e) {
      debugPrint('openSystemEqualizer failed: $e');
      return false;
    }
  }

  /// Lets the user pick a text-like file (.pls / .m3u / .m3u8 / .lrc) via the
  /// system file picker. Returns null if cancelled or unreadable.
  static Future<({String name, String text})?> pickTextFile({
    List<String> mimeTypes = const <String>['*/*'],
  }) async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>(
            'pickTextFile',
            <String, dynamic>{'mimeTypes': mimeTypes},
          );
      if (res != null && res['ok'] == true) {
        return (
          name: (res['name'] ?? '') as String,
          text: (res['text'] ?? '') as String,
        );
      }
    } on Object catch (e) {
      debugPrint('pickTextFile failed: $e');
    }
    return null;
  }

  /// Saves [text] to a user-chosen location (system "Save as" dialog).
  /// Returns the saved file's display name, or null if cancelled / failed.
  static Future<String?> saveTextFile({
    required String fileName,
    required String text,
    String mimeType = 'audio/x-mpegurl',
  }) async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>(
            'saveTextFile',
            <String, dynamic>{
              'fileName': fileName,
              'text': text,
              'mimeType': mimeType,
            },
          );
      if (res != null && res['ok'] == true) {
        return (res['name'] ?? fileName) as String;
      }
    } on Object catch (e) {
      debugPrint('saveTextFile failed: $e');
    }
    return null;
  }

  /// Widget look + artwork (artworkPath may be empty).
  static Future<void> updateWidgetArtwork({required String artworkPath}) async {
    try {
      await _ch.invokeMethod<bool>('updateWidgetArtwork', <String, dynamic>{
        'artworkPath': artworkPath,
      });
    } on Object catch (caught) {
      ignoredError('music_channel.updateWidgetArtwork', caught);
    }
  }

  static Future<HardwareTierProfile> getHardwareTierProfile() async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>('getHardwareTierProfile');
      if (res != null) {
        return HardwareTierProfile.fromMap(Map<String, dynamic>.from(res));
      }
    } on Object catch (caught) {
      ignoredError('music_channel.getHardwareTierProfile', caught);
    }
    return HardwareTierProfile.balancedDefault();
  }

  static Future<bool> configureHyperCore({
    required int sampleRateHz,
    required HyperCoreConfig config,
    int volumeLevelIndex = 6,
  }) async {
    try {
      final bool? ok = await _ch
          .invokeMethod<bool>('configureHyperCore', <String, dynamic>{
            'sampleRateHz': sampleRateHz,
            'contourPercent': config.fletcherMunsonContour,
            'volumeLevelIndex': volumeLevelIndex,
            'subHarmonicPercent': config.subHarmonicBass,
            'vocalPocketPercent': config.vocalPocketClarity,
            'softKneeLimiter': config.softKneeLimiter,
          });
      return ok ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  static Future<HyperBenchmarkResult> runHyperCoreBenchmark({
    int sampleRateHz = 48000,
    int frames = 16384,
  }) async {
    try {
      final Map<dynamic, dynamic>? res = await _ch
          .invokeMethod<Map<dynamic, dynamic>>(
            'runHyperCoreBenchmark',
            <String, dynamic>{'sampleRateHz': sampleRateHz, 'frames': frames},
          );
      if (res != null) {
        return HyperBenchmarkResult(
          nativeCxx: (res['nativeCxx'] as bool?) ?? false,
          abi: (res['abi'] ?? 'unknown') as String,
          microsPer1024Frames:
              (res['microsPer1024Frames'] as num?)?.toDouble() ?? 0.0,
          realtimeSpeedup: (res['realtimeSpeedup'] as num?)?.toDouble() ?? 1.0,
          outputPeak: (res['outputPeak'] as num?)?.toDouble() ?? 0.0,
        );
      }
    } on Object catch (caught) {
      ignoredError('music_channel.runHyperCoreBenchmark', caught);
    }
    return const HyperBenchmarkResult(
      nativeCxx: false,
      abi: 'unavailable',
      microsPer1024Frames: 0.0,
      realtimeSpeedup: 0.0,
      outputPeak: 0.0,
    );
  }
}
