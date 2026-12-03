// =============================================================================
// ZEB Music Module — Domain Models (Pure Dart, zero Flutter dependency)
// =============================================================================

import 'package:zeb_player/engines/audio_fx.dart';
import 'dart:convert';
import 'package:zeb_player/engines/player_engine.dart';

enum DecodePref { auto, preferHardware, preferSoftware }

enum AlbumMergeStrategy { albumAndArtist, albumTitleOnly, folder }

enum RepeatModeAdvanced {
  off,
  repeatAll,
  repeatOne,
  repeatQueueOnce,
  stopAfterTrack,
  abLoop,
}

enum SpeedModeAdvanced { global, perTrack, audiobook }

enum CrossfadeCurve { linear, equalPower, exponential }

enum OutputRouteType { speaker, wiredHeadset, bluetooth }

enum ReplayGainMode { off, track, album }

enum MusicSortField {
  title,
  artist,
  album,
  year,
  dateAdded,
  duration,
  playCount,
  trackNumber,
}

class SongItem {
  final String mediaKey;
  final String uri;
  final String path;
  final String fileName;
  final String folderPath;
  final String folderName;
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final String genre;
  final String composer;
  final String comment;
  final int trackNo;
  final int discNo;
  final int year;
  final int durationMs;
  final int sizeBytes;
  final int bitrateKbps;
  final int sampleRateHz;
  final int bitDepth;
  final int channels;
  final String container;
  final String codec;
  final bool isLossless;
  final bool isPlayable;
  final String playabilityReason;
  final String artworkPath;
  final String lyricsPath;
  final String embeddedLyrics;
  final int addedAtMs;
  final int modifiedAtMs;
  final int playCount;
  final int skipCount;
  final int lastPlayedAtMs;
  final double rating; // 0.0 .. 5.0 (half-star steps)
  final bool isFavorite;
  final bool isHidden;
  final bool isInVault;
  final double? replayGainTrackDb;
  final double? replayGainAlbumDb;
  final double? replayGainPeak;
  final String fingerprintLite;
  final String mojibakeHint;
  final int lastPositionMs;

  const SongItem({
    required this.mediaKey,
    required this.uri,
    required this.path,
    required this.fileName,
    required this.folderPath,
    required this.folderName,
    required this.title,
    this.artist = 'Unknown Artist',
    this.album = 'Unknown Album',
    this.albumArtist = '',
    this.genre = 'Unknown Genre',
    this.composer = '',
    this.comment = '',
    this.trackNo = 0,
    this.discNo = 1,
    this.year = 0,
    this.durationMs = 0,
    this.sizeBytes = 0,
    this.bitrateKbps = 0,
    this.sampleRateHz = 44100,
    this.bitDepth = 16,
    this.channels = 2,
    this.container = 'mp3',
    this.codec = 'mp3',
    this.isLossless = false,
    this.isPlayable = true,
    this.playabilityReason = '',
    this.artworkPath = '',
    this.lyricsPath = '',
    this.embeddedLyrics = '',
    this.addedAtMs = 0,
    this.modifiedAtMs = 0,
    this.playCount = 0,
    this.skipCount = 0,
    this.lastPlayedAtMs = 0,
    this.rating = 0.0,
    this.isFavorite = false,
    this.isHidden = false,
    this.isInVault = false,
    this.replayGainTrackDb,
    this.replayGainAlbumDb,
    this.replayGainPeak,
    this.fingerprintLite = '',
    this.mojibakeHint = '',
    this.lastPositionMs = 0,
  });

  bool get hasLyrics =>
      embeddedLyrics.trim().isNotEmpty || lyricsPath.trim().isNotEmpty;

  String get extension {
    final int dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return container.toLowerCase();
    return fileName.substring(dot + 1).toLowerCase();
  }

  Video toVideo() => Video(<String, dynamic>{
        'name': title.isNotEmpty ? title : fileName,
        'uri': uri,
        'path': path,
        'duration': durationMs,
        'size': sizeBytes,
        'modifiedAt': modifiedAtMs,
        'bucket': folderName,
        'width': 0,
        'height': 0,
      });

  SongItem copyWith({
    String? mediaKey,
    String? uri,
    String? path,
    String? fileName,
    String? folderPath,
    String? folderName,
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    String? genre,
    String? composer,
    String? comment,
    int? trackNo,
    int? discNo,
    int? year,
    int? durationMs,
    int? sizeBytes,
    int? bitrateKbps,
    int? sampleRateHz,
    int? bitDepth,
    int? channels,
    String? container,
    String? codec,
    bool? isLossless,
    bool? isPlayable,
    String? playabilityReason,
    String? artworkPath,
    String? lyricsPath,
    String? embeddedLyrics,
    int? addedAtMs,
    int? modifiedAtMs,
    int? playCount,
    int? skipCount,
    int? lastPlayedAtMs,
    double? rating,
    bool? isFavorite,
    bool? isHidden,
    bool? isInVault,
    double? replayGainTrackDb,
    double? replayGainAlbumDb,
    double? replayGainPeak,
    String? fingerprintLite,
    String? mojibakeHint,
    int? lastPositionMs,
  }) {
    return SongItem(
      mediaKey: mediaKey ?? this.mediaKey,
      uri: uri ?? this.uri,
      path: path ?? this.path,
      fileName: fileName ?? this.fileName,
      folderPath: folderPath ?? this.folderPath,
      folderName: folderName ?? this.folderName,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArtist: albumArtist ?? this.albumArtist,
      genre: genre ?? this.genre,
      composer: composer ?? this.composer,
      comment: comment ?? this.comment,
      trackNo: trackNo ?? this.trackNo,
      discNo: discNo ?? this.discNo,
      year: year ?? this.year,
      durationMs: durationMs ?? this.durationMs,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      bitrateKbps: bitrateKbps ?? this.bitrateKbps,
      sampleRateHz: sampleRateHz ?? this.sampleRateHz,
      bitDepth: bitDepth ?? this.bitDepth,
      channels: channels ?? this.channels,
      container: container ?? this.container,
      codec: codec ?? this.codec,
      isLossless: isLossless ?? this.isLossless,
      isPlayable: isPlayable ?? this.isPlayable,
      playabilityReason: playabilityReason ?? this.playabilityReason,
      artworkPath: artworkPath ?? this.artworkPath,
      lyricsPath: lyricsPath ?? this.lyricsPath,
      embeddedLyrics: embeddedLyrics ?? this.embeddedLyrics,
      addedAtMs: addedAtMs ?? this.addedAtMs,
      modifiedAtMs: modifiedAtMs ?? this.modifiedAtMs,
      playCount: playCount ?? this.playCount,
      skipCount: skipCount ?? this.skipCount,
      lastPlayedAtMs: lastPlayedAtMs ?? this.lastPlayedAtMs,
      rating: rating ?? this.rating,
      isFavorite: isFavorite ?? this.isFavorite,
      isHidden: isHidden ?? this.isHidden,
      isInVault: isInVault ?? this.isInVault,
      replayGainTrackDb: replayGainTrackDb ?? this.replayGainTrackDb,
      replayGainAlbumDb: replayGainAlbumDb ?? this.replayGainAlbumDb,
      replayGainPeak: replayGainPeak ?? this.replayGainPeak,
      fingerprintLite: fingerprintLite ?? this.fingerprintLite,
      mojibakeHint: mojibakeHint ?? this.mojibakeHint,
      lastPositionMs: lastPositionMs ?? this.lastPositionMs,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mediaKey': mediaKey,
        'uri': uri,
        'path': path,
        'fileName': fileName,
        'folderPath': folderPath,
        'folderName': folderName,
        'title': title,
        'artist': artist,
        'album': album,
        'albumArtist': albumArtist,
        'genre': genre,
        'composer': composer,
        'comment': comment,
        'trackNo': trackNo,
        'discNo': discNo,
        'year': year,
        'durationMs': durationMs,
        'sizeBytes': sizeBytes,
        'bitrateKbps': bitrateKbps,
        'sampleRateHz': sampleRateHz,
        'bitDepth': bitDepth,
        'channels': channels,
        'container': container,
        'codec': codec,
        'isLossless': isLossless,
        'isPlayable': isPlayable,
        'playabilityReason': playabilityReason,
        'artworkPath': artworkPath,
        'lyricsPath': lyricsPath,
        'embeddedLyrics': embeddedLyrics,
        'addedAtMs': addedAtMs,
        'modifiedAtMs': modifiedAtMs,
        'playCount': playCount,
        'skipCount': skipCount,
        'lastPlayedAtMs': lastPlayedAtMs,
        'rating': rating,
        'isFavorite': isFavorite,
        'isHidden': isHidden,
        'isInVault': isInVault,
        'replayGainTrackDb': replayGainTrackDb,
        'replayGainAlbumDb': replayGainAlbumDb,
        'replayGainPeak': replayGainPeak,
        'fingerprintLite': fingerprintLite,
        'mojibakeHint': mojibakeHint,
        'lastPositionMs': lastPositionMs,
      };

  factory SongItem.fromJson(Map<String, dynamic> m) => SongItem(
        mediaKey: (m['mediaKey'] ?? '') as String,
        uri: (m['uri'] ?? '') as String,
        path: (m['path'] ?? '') as String,
        fileName: (m['fileName'] ?? '') as String,
        folderPath: (m['folderPath'] ?? '') as String,
        folderName: (m['folderName'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        artist: (m['artist'] ?? 'Unknown Artist') as String,
        album: (m['album'] ?? 'Unknown Album') as String,
        albumArtist: (m['albumArtist'] ?? '') as String,
        genre: (m['genre'] ?? 'Unknown Genre') as String,
        composer: (m['composer'] ?? '') as String,
        comment: (m['comment'] ?? '') as String,
        trackNo: (m['trackNo'] as num?)?.toInt() ?? 0,
        discNo: (m['discNo'] as num?)?.toInt() ?? 1,
        year: (m['year'] as num?)?.toInt() ?? 0,
        durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
        sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
        bitrateKbps: (m['bitrateKbps'] as num?)?.toInt() ?? 0,
        sampleRateHz: (m['sampleRateHz'] as num?)?.toInt() ?? 44100,
        bitDepth: (m['bitDepth'] as num?)?.toInt() ?? 16,
        channels: (m['channels'] as num?)?.toInt() ?? 2,
        container: (m['container'] ?? 'mp3') as String,
        codec: (m['codec'] ?? 'mp3') as String,
        isLossless: (m['isLossless'] as bool?) ?? false,
        isPlayable: (m['isPlayable'] as bool?) ?? true,
        playabilityReason: (m['playabilityReason'] ?? '') as String,
        artworkPath: (m['artworkPath'] ?? '') as String,
        lyricsPath: (m['lyricsPath'] ?? '') as String,
        embeddedLyrics: (m['embeddedLyrics'] ?? '') as String,
        addedAtMs: (m['addedAtMs'] as num?)?.toInt() ?? 0,
        modifiedAtMs: (m['modifiedAtMs'] as num?)?.toInt() ?? 0,
        playCount: (m['playCount'] as num?)?.toInt() ?? 0,
        skipCount: (m['skipCount'] as num?)?.toInt() ?? 0,
        lastPlayedAtMs: (m['lastPlayedAtMs'] as num?)?.toInt() ?? 0,
        rating: (m['rating'] as num?)?.toDouble() ?? 0.0,
        isFavorite: (m['isFavorite'] as bool?) ?? false,
        isHidden: (m['isHidden'] as bool?) ?? false,
        isInVault: (m['isInVault'] as bool?) ?? false,
        replayGainTrackDb: (m['replayGainTrackDb'] as num?)?.toDouble(),
        replayGainAlbumDb: (m['replayGainAlbumDb'] as num?)?.toDouble(),
        replayGainPeak: (m['replayGainPeak'] as num?)?.toDouble(),
        fingerprintLite: (m['fingerprintLite'] ?? '') as String,
        mojibakeHint: (m['mojibakeHint'] ?? '') as String,
        lastPositionMs: (m['lastPositionMs'] as num?)?.toInt() ?? 0,
      );
}

class AlbumGroup {
  final String key;
  final String title;
  final String artist;
  final int year;
  final String artworkPath;
  final List<SongItem> songs;

  const AlbumGroup({
    required this.key,
    required this.title,
    required this.artist,
    required this.year,
    required this.artworkPath,
    required this.songs,
  });

  int get totalDurationMs =>
      songs.fold<int>(0, (int sum, SongItem s) => sum + s.durationMs);
}

class ArtistGroup {
  final String name;
  final List<SongItem> songs;
  const ArtistGroup({required this.name, required this.songs});
}

class GenreGroup {
  final String name;
  final List<SongItem> songs;
  const GenreGroup({required this.name, required this.songs});
}

class FolderNode {
  final String path;
  final String name;
  final List<FolderNode> children;
  final List<SongItem> songs;

  const FolderNode({
    required this.path,
    required this.name,
    this.children = const <FolderNode>[],
    this.songs = const <SongItem>[],
  });

  int get totalSongCount {
    int count = songs.length;
    for (final FolderNode child in children) {
      count += child.totalSongCount;
    }
    return count;
  }
}

class MusicPlaylist {
  final String id;
  final String name;
  final List<String> mediaKeys;
  final int createdAtMs;

  const MusicPlaylist({
    required this.id,
    required this.name,
    required this.mediaKeys,
    required this.createdAtMs,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'mediaKeys': mediaKeys,
        'createdAtMs': createdAtMs,
      };

  factory MusicPlaylist.fromJson(Map<String, dynamic> m) => MusicPlaylist(
        id: (m['id'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        mediaKeys: ((m['mediaKeys'] as List<dynamic>?) ?? <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(),
        createdAtMs: (m['createdAtMs'] as num?)?.toInt() ?? 0,
      );
}

class SongBookmark {
  final String id;
  final String mediaKey;
  final int positionMs;
  final String label;
  final int createdAtMs;

  const SongBookmark({
    required this.id,
    required this.mediaKey,
    required this.positionMs,
    required this.label,
    required this.createdAtMs,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'mediaKey': mediaKey,
        'positionMs': positionMs,
        'label': label,
        'createdAtMs': createdAtMs,
      };

  factory SongBookmark.fromJson(Map<String, dynamic> m) => SongBookmark(
        id: (m['id'] ?? '') as String,
        mediaKey: (m['mediaKey'] ?? '') as String,
        positionMs: (m['positionMs'] as num?)?.toInt() ?? 0,
        label: (m['label'] ?? '') as String,
        createdAtMs: (m['createdAtMs'] as num?)?.toInt() ?? 0,
      );
}

class CrossfadeConfig {
  final bool enabled;
  final int durationSeconds; // 0..12
  final CrossfadeCurve curve;
  final bool skipSameAlbumConsecutive;
  final bool skipGaplessAlbums;

  const CrossfadeConfig({
    this.enabled = true,
    this.durationSeconds = 4,
    this.curve = CrossfadeCurve.equalPower,
    this.skipSameAlbumConsecutive = true,
    this.skipGaplessAlbums = true,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'enabled': enabled,
        'durationSeconds': durationSeconds,
        'curve': curve.name,
        'skipSameAlbumConsecutive': skipSameAlbumConsecutive,
        'skipGaplessAlbums': skipGaplessAlbums,
      };

  factory CrossfadeConfig.fromJson(Map<String, dynamic> m) => CrossfadeConfig(
        enabled: (m['enabled'] as bool?) ?? true,
        durationSeconds:
            ((m['durationSeconds'] as num?)?.toInt() ?? 4).clamp(0, 12),
        curve: CrossfadeCurve.values.firstWhere(
          (CrossfadeCurve c) => c.name == m['curve'],
          orElse: () => CrossfadeCurve.equalPower,
        ),
        skipSameAlbumConsecutive:
            (m['skipSameAlbumConsecutive'] as bool?) ?? true,
        skipGaplessAlbums: (m['skipGaplessAlbums'] as bool?) ?? true,
      );
}

class DeviceEqProfile {
  final String deviceKey;
  final String deviceLabel;
  final OutputRouteType routeType;
  final String presetName;
  final List<double> bands; // 5 bands (-12..12 dB)
  final List<double> bands10; // 10 ISO bands (-12..12 dB)
  final bool use10Band;
  final int bass;
  final int virtualizer;
  final int crossfeed;
  final int warmth;
  final int reverb;
  final double pitchSemitones;
  final bool preservePitchOnSpeed;
  final VocalDspMode vocalMode;
  final int boost;
  final bool limiter;
  final bool autoLevel;
  final bool denoise;
  final bool mono;
  final double balance;
  final bool swapChannels;
  final bool trimSilence;

  const DeviceEqProfile({
    required this.deviceKey,
    required this.deviceLabel,
    required this.routeType,
    this.presetName = 'Flat',
    this.bands = const <double>[0, 0, 0, 0, 0],
    this.bands10 = const <double>[0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    this.use10Band = false,
    this.bass = 0,
    this.virtualizer = 0,
    this.crossfeed = 0,
    this.warmth = 0,
    this.reverb = 0,
    this.pitchSemitones = 0.0,
    this.preservePitchOnSpeed = true,
    this.vocalMode = VocalDspMode.off,
    this.boost = 100,
    this.limiter = true,
    this.autoLevel = false,
    this.denoise = false,
    this.mono = false,
    this.balance = 0.0,
    this.swapChannels = false,
    this.trimSilence = false,
  });

  /// The sound every song gets by default: a BASIC bass-rich "boombox" feel that needs no
  /// setting. Deliberately light (5-band lift, bass and the limiter only; no reverb,
  /// virtualizer, warmth, crossfeed or auto-level) so the battery lasts. Gain is never raised.
  factory DeviceEqProfile.boombox({
    required String deviceKey,
    required String deviceLabel,
    required OutputRouteType routeType,
  }) {
    return DeviceEqProfile(
      deviceKey: deviceKey,
      deviceLabel: deviceLabel,
      routeType: routeType,
      presetName: 'ZEB Boombox',
      bands: const <double>[4, 2, 0, 1, 3],
      bass: routeType == OutputRouteType.speaker ? 40 : 30,
      limiter: true,
    );
  }

  AudioFx toAudioFx({
    double replayGainDb = 0.0,
    double preampDb = 0.0,
    bool preventClipping = true,
    bool speechMode = false,
    bool bypassAll = false,
  }) {
    return AudioFx(
      // Only speech mode picks a main-app profile; "off" keeps normal songs on the cheap
      // hardware path unless a real effect is on (autoLevel has its own filter).
      profile: speechMode ? 'voice' : 'off',
      boost: speechMode ? (boost < 130 ? 130 : boost) : boost,
      bands: List<double>.from(bands),
      bands10: List<double>.from(bands10),
      use10Band: use10Band,
      limiter: limiter,
      bass: bass,
      virtualizer: virtualizer,
      crossfeed: crossfeed,
      warmth: warmth,
      reverb: reverb,
      pitchSemitones: pitchSemitones,
      preservePitchOnSpeed: preservePitchOnSpeed,
      vocalMode: vocalMode,
      autoLevel: autoLevel,
      denoise: denoise || speechMode,
      replayGainDb: replayGainDb,
      preampDb: preampDb,
      preventClipping: preventClipping,
      mono: mono,
      balance: balance,
      swapChannels: swapChannels,
      trimSilence: trimSilence || speechMode,
      bypassAll: bypassAll,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'deviceKey': deviceKey,
        'deviceLabel': deviceLabel,
        'routeType': routeType.name,
        'presetName': presetName,
        'bands': bands,
        'bands10': bands10,
        'use10Band': use10Band,
        'bass': bass,
        'virtualizer': virtualizer,
        'crossfeed': crossfeed,
        'warmth': warmth,
        'reverb': reverb,
        'pitchSemitones': pitchSemitones,
        'preservePitchOnSpeed': preservePitchOnSpeed,
        'vocalMode': vocalMode.name,
        'boost': boost,
        'limiter': limiter,
        'autoLevel': autoLevel,
        'denoise': denoise,
        'mono': mono,
        'balance': balance,
        'swapChannels': swapChannels,
        'trimSilence': trimSilence,
      };

  factory DeviceEqProfile.fromJson(Map<String, dynamic> m) => DeviceEqProfile(
        deviceKey: (m['deviceKey'] ?? 'speaker') as String,
        deviceLabel: (m['deviceLabel'] ?? 'Phone Speaker') as String,
        routeType: OutputRouteType.values.firstWhere(
          (OutputRouteType r) => r.name == m['routeType'],
          orElse: () => OutputRouteType.speaker,
        ),
        presetName: (m['presetName'] ?? 'Flat') as String,
        bands: ((m['bands'] as List<dynamic>?) ?? <dynamic>[0, 0, 0, 0, 0])
            .map((dynamic e) => (e as num).toDouble())
            .toList(),
        bands10: ((m['bands10'] as List<dynamic>?) ??
                <dynamic>[0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
            .map((dynamic e) => (e as num).toDouble())
            .toList(),
        use10Band: (m['use10Band'] as bool?) ?? false,
        bass: (m['bass'] as num?)?.toInt() ?? 0,
        virtualizer: (m['virtualizer'] as num?)?.toInt() ?? 0,
        crossfeed: (m['crossfeed'] as num?)?.toInt() ?? 0,
        warmth: (m['warmth'] as num?)?.toInt() ?? 0,
        reverb: (m['reverb'] as num?)?.toInt() ?? 0,
        pitchSemitones: (m['pitchSemitones'] as num?)?.toDouble() ?? 0.0,
        preservePitchOnSpeed: (m['preservePitchOnSpeed'] as bool?) ?? true,
        vocalMode: VocalDspMode.values.firstWhere(
          (VocalDspMode v) => v.name == m['vocalMode'],
          orElse: () => VocalDspMode.off,
        ),
        boost: (m['boost'] as num?)?.toInt() ?? 100,
        limiter: (m['limiter'] as bool?) ?? true,
        autoLevel: (m['autoLevel'] as bool?) ?? false,
        denoise: (m['denoise'] as bool?) ?? false,
        mono: (m['mono'] as bool?) ?? false,
        balance: (m['balance'] as num?)?.toDouble() ?? 0.0,
        swapChannels: (m['swapChannels'] as bool?) ?? false,
        trimSilence: (m['trimSilence'] as bool?) ?? false,
      );
}

/// On-device Acoustic DNA computed locally from decoded PCM (zero network).
class AudioDnaProfile {
  final String mediaKey;
  final int estimatedBpm;
  final double dynamicRangeDb; // Crest factor DR score
  final int energyPercent; // 0..100
  final int bassWeightPercent; // 0..100
  final int brightnessPercent; // 0..100
  final String moodLabel;

  const AudioDnaProfile({
    required this.mediaKey,
    required this.estimatedBpm,
    required this.dynamicRangeDb,
    required this.energyPercent,
    required this.bassWeightPercent,
    required this.brightnessPercent,
    required this.moodLabel,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mediaKey': mediaKey,
        'estimatedBpm': estimatedBpm,
        'dynamicRangeDb': dynamicRangeDb,
        'energyPercent': energyPercent,
        'bassWeightPercent': bassWeightPercent,
        'brightnessPercent': brightnessPercent,
        'moodLabel': moodLabel,
      };

  factory AudioDnaProfile.fromJson(Map<String, dynamic> m) => AudioDnaProfile(
        mediaKey: (m['mediaKey'] ?? '') as String,
        estimatedBpm: (m['estimatedBpm'] as num?)?.toInt() ?? 0,
        dynamicRangeDb: (m['dynamicRangeDb'] as num?)?.toDouble() ?? 0.0,
        energyPercent: (m['energyPercent'] as num?)?.toInt() ?? 50,
        bassWeightPercent: (m['bassWeightPercent'] as num?)?.toInt() ?? 50,
        brightnessPercent: (m['brightnessPercent'] as num?)?.toInt() ?? 50,
        moodLabel: (m['moodLabel'] ?? 'Balanced') as String,
      );
}

/// Spectral Cutoff Heuristic result to help spot fake upsampled lossless files.
class SpectrumCheckResult {
  final double ratio16kHz;
  final double ratio19kHz;
  final int sampleRateHz;
  final String verdict;
  final bool possibleTranscode;

  const SpectrumCheckResult({
    required this.ratio16kHz,
    required this.ratio19kHz,
    required this.sampleRateHz,
    required this.verdict,
    required this.possibleTranscode,
  });
}

class IntroOutroRule {
  final int skipIntroSeconds;
  final int skipOutroSeconds;
  const IntroOutroRule({this.skipIntroSeconds = 0, this.skipOutroSeconds = 0});
}

class TagSnapshot {
  final String mediaKey;
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final String genre;
  final String composer;
  final String comment;
  final int trackNo;
  final int discNo;
  final int year;
  final String lyrics;

  const TagSnapshot({
    required this.mediaKey,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.genre,
    required this.composer,
    required this.comment,
    required this.trackNo,
    required this.discNo,
    required this.year,
    required this.lyrics,
  });

  factory TagSnapshot.fromSong(SongItem s) => TagSnapshot(
        mediaKey: s.mediaKey,
        title: s.title,
        artist: s.artist,
        album: s.album,
        albumArtist: s.albumArtist,
        genre: s.genre,
        composer: s.composer,
        comment: s.comment,
        trackNo: s.trackNo,
        discNo: s.discNo,
        year: s.year,
        lyrics: s.embeddedLyrics,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mediaKey': mediaKey,
        'title': title,
        'artist': artist,
        'album': album,
        'albumArtist': albumArtist,
        'genre': genre,
        'composer': composer,
        'comment': comment,
        'trackNo': trackNo,
        'discNo': discNo,
        'year': year,
        'lyrics': lyrics,
      };

  factory TagSnapshot.fromJson(Map<String, dynamic> m) => TagSnapshot(
        mediaKey: (m['mediaKey'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        artist: (m['artist'] ?? '') as String,
        album: (m['album'] ?? '') as String,
        albumArtist: (m['albumArtist'] ?? '') as String,
        genre: (m['genre'] ?? '') as String,
        composer: (m['composer'] ?? '') as String,
        comment: (m['comment'] ?? '') as String,
        trackNo: (m['trackNo'] as num?)?.toInt() ?? 0,
        discNo: (m['discNo'] as num?)?.toInt() ?? 1,
        year: (m['year'] as num?)?.toInt() ?? 0,
        lyrics: (m['lyrics'] ?? '') as String,
      );

  String encode() => jsonEncode(toJson());
}

class TagHistoryEntry {
  final String id;
  final String mediaKey;
  final String filePath;
  final TagSnapshot before;
  final TagSnapshot after;
  final int editedAtMs;
  final bool reverted;

  const TagHistoryEntry({
    required this.id,
    required this.mediaKey,
    required this.filePath,
    required this.before,
    required this.after,
    required this.editedAtMs,
    this.reverted = false,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'mediaKey': mediaKey,
        'filePath': filePath,
        'before': before.toJson(),
        'after': after.toJson(),
        'editedAtMs': editedAtMs,
        'reverted': reverted,
      };

  factory TagHistoryEntry.fromJson(Map<String, dynamic> m) => TagHistoryEntry(
        id: (m['id'] ?? '') as String,
        mediaKey: (m['mediaKey'] ?? '') as String,
        filePath: (m['filePath'] ?? '') as String,
        before: TagSnapshot.fromJson((m['before'] as Map<String, dynamic>)),
        after: TagSnapshot.fromJson((m['after'] as Map<String, dynamic>)),
        editedAtMs: (m['editedAtMs'] as num?)?.toInt() ?? 0,
        reverted: (m['reverted'] as bool?) ?? false,
      );
}

class PlayLogEntry {
  final String mediaKey;
  final int playedAtMs;
  final int listenedMs;
  final bool completed;
  final bool skipped;

  const PlayLogEntry({
    required this.mediaKey,
    required this.playedAtMs,
    required this.listenedMs,
    this.completed = false,
    this.skipped = false,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mediaKey': mediaKey,
        'playedAtMs': playedAtMs,
        'listenedMs': listenedMs,
        'completed': completed,
        'skipped': skipped,
      };

  factory PlayLogEntry.fromJson(Map<String, dynamic> m) => PlayLogEntry(
        mediaKey: (m['mediaKey'] ?? '') as String,
        playedAtMs: (m['playedAtMs'] as num?)?.toInt() ?? 0,
        listenedMs: (m['listenedMs'] as num?)?.toInt() ?? 0,
        completed: (m['completed'] as bool?) ?? false,
        skipped: (m['skipped'] as bool?) ?? false,
      );
}

class DuplicateGroup {
  final String reason;
  final List<SongItem> songs;
  const DuplicateGroup({required this.reason, required this.songs});
}

class LibraryHealthIssueItem {
  final String mediaKey;
  final String filePath;
  final String issueType;
  final String detail;
  const LibraryHealthIssueItem({
    required this.mediaKey,
    required this.filePath,
    required this.issueType,
    required this.detail,
  });
}

class LibraryHealthReport {
  final int totalSongs;
  final int unplayableCount;
  final int missingArtCount;
  final int missingTagsCount;
  final int missingLyricsCount;
  final int mojibakeCount;
  final List<DuplicateGroup> duplicates;
  final List<LibraryHealthIssueItem> issues;

  const LibraryHealthReport({
    required this.totalSongs,
    required this.unplayableCount,
    required this.missingArtCount,
    required this.missingTagsCount,
    required this.missingLyricsCount,
    required this.mojibakeCount,
    required this.duplicates,
    required this.issues,
  });
}

class MusicEngineDecision {
  final List<EngineKind> order;
  final String reason;
  final bool crossfadeDegradedToGapless;
  final String? degradationNotice;

  const MusicEngineDecision({
    required this.order,
    required this.reason,
    this.crossfadeDegradedToGapless = false,
    this.degradationNotice,
  });
}

class HardwareTierProfile {
  final String tierId; // 'nanoButter' | 'balancedTurbo' | 'hyperFlagship'
  final String tierLabel;
  final int totalRamMb;
  final bool isLowRamDevice;
  final int cpuCores;
  final int sdkInt;
  final String abi;
  final bool nativeLibraryLoaded;
  final int nativeSampleRateHz;
  final int nativeBurstFrames;
  final int artCacheMb;
  final int artMaxEntries;
  final int waveformBars;
  final bool enableBackdropBlur;

  const HardwareTierProfile({
    required this.tierId,
    required this.tierLabel,
    required this.totalRamMb,
    required this.isLowRamDevice,
    required this.cpuCores,
    required this.sdkInt,
    required this.abi,
    required this.nativeLibraryLoaded,
    required this.nativeSampleRateHz,
    required this.nativeBurstFrames,
    required this.artCacheMb,
    required this.artMaxEntries,
    required this.waveformBars,
    required this.enableBackdropBlur,
  });

  factory HardwareTierProfile.balancedDefault() => const HardwareTierProfile(
        tierId: 'balancedTurbo',
        tierLabel: 'Balanced Turbo (60/120Hz Adaptive)',
        totalRamMb: 4096,
        isLowRamDevice: false,
        cpuCores: 8,
        sdkInt: 33,
        abi: 'arm64-v8a',
        nativeLibraryLoaded: false,
        nativeSampleRateHz: 48000,
        nativeBurstFrames: 256,
        artCacheMb: 12,
        artMaxEntries: 180,
        waveformBars: 96,
        enableBackdropBlur: true,
      );

  factory HardwareTierProfile.fromMap(Map<String, dynamic> m) =>
      HardwareTierProfile(
        tierId: (m['tierId'] ?? 'balancedTurbo') as String,
        tierLabel: (m['tierLabel'] ?? 'Balanced Turbo') as String,
        totalRamMb: (m['totalRamMb'] as num?)?.toInt() ?? 4096,
        isLowRamDevice: (m['isLowRamDevice'] as bool?) ?? false,
        cpuCores: (m['cpuCores'] as num?)?.toInt() ?? 4,
        sdkInt: (m['sdkInt'] as num?)?.toInt() ?? 29,
        abi: (m['abi'] ?? 'arm64-v8a') as String,
        nativeLibraryLoaded: (m['nativeLibraryLoaded'] as bool?) ?? false,
        nativeSampleRateHz: (m['nativeSampleRateHz'] as num?)?.toInt() ?? 48000,
        nativeBurstFrames: (m['nativeBurstFrames'] as num?)?.toInt() ?? 256,
        artCacheMb: (m['artCacheMb'] as num?)?.toInt() ?? 12,
        artMaxEntries: (m['artMaxEntries'] as num?)?.toInt() ?? 180,
        waveformBars: (m['waveformBars'] as num?)?.toInt() ?? 96,
        enableBackdropBlur: (m['enableBackdropBlur'] as bool?) ?? true,
      );
}

class HyperCoreConfig {
  final int fletcherMunsonContour; // 0..100
  final int subHarmonicBass; // 0..100
  final int vocalPocketClarity; // 0..100
  final bool softKneeLimiter;
  final bool adaptiveZeroJankUi;

  const HyperCoreConfig({
    this.fletcherMunsonContour = 45,
    this.subHarmonicBass = 35,
    this.vocalPocketClarity = 25,
    this.softKneeLimiter = true,
    this.adaptiveZeroJankUi = true,
  });

  HyperCoreConfig copyWith({
    int? fletcherMunsonContour,
    int? subHarmonicBass,
    int? vocalPocketClarity,
    bool? softKneeLimiter,
    bool? adaptiveZeroJankUi,
  }) {
    return HyperCoreConfig(
      fletcherMunsonContour:
          (fletcherMunsonContour ?? this.fletcherMunsonContour).clamp(0, 100),
      subHarmonicBass: (subHarmonicBass ?? this.subHarmonicBass).clamp(0, 100),
      vocalPocketClarity:
          (vocalPocketClarity ?? this.vocalPocketClarity).clamp(0, 100),
      softKneeLimiter: softKneeLimiter ?? this.softKneeLimiter,
      adaptiveZeroJankUi: adaptiveZeroJankUi ?? this.adaptiveZeroJankUi,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fletcherMunsonContour': fletcherMunsonContour,
        'subHarmonicBass': subHarmonicBass,
        'vocalPocketClarity': vocalPocketClarity,
        'softKneeLimiter': softKneeLimiter,
        'adaptiveZeroJankUi': adaptiveZeroJankUi,
      };

  factory HyperCoreConfig.fromJson(Map<String, dynamic> m) => HyperCoreConfig(
        fletcherMunsonContour:
            ((m['fletcherMunsonContour'] as num?)?.toInt() ?? 45).clamp(0, 100),
        subHarmonicBass:
            ((m['subHarmonicBass'] as num?)?.toInt() ?? 35).clamp(0, 100),
        vocalPocketClarity:
            ((m['vocalPocketClarity'] as num?)?.toInt() ?? 25).clamp(0, 100),
        softKneeLimiter: (m['softKneeLimiter'] as bool?) ?? true,
        adaptiveZeroJankUi: (m['adaptiveZeroJankUi'] as bool?) ?? true,
      );
}

class HyperBenchmarkResult {
  final bool nativeCxx;
  final String abi;
  final double microsPer1024Frames;
  final double realtimeSpeedup;
  final double outputPeak;

  const HyperBenchmarkResult({
    required this.nativeCxx,
    required this.abi,
    required this.microsPer1024Frames,
    required this.realtimeSpeedup,
    required this.outputPeak,
  });
}
