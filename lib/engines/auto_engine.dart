import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio_fx.dart';
import 'player_engine.dart';
import '../core/stability/stability_runtime.dart';

/// What the analyzer learned about a video (all read on-device, offline).
class VideoProfile {
  VideoProfile(this.m);
  final Map<dynamic, dynamic> m;
  static VideoProfile empty() => VideoProfile({});

  String get videoMime => (m['videoMime'] as String?) ?? '';
  String get audioMime => (m['audioMime'] as String?) ?? '';
  String get container => (m['container'] as String?) ?? '';
  String get hdr => (m['hdr'] as String?) ?? 'SDR';
  int get width => (m['width'] as num?)?.toInt() ?? 0;
  int get height => (m['height'] as num?)?.toInt() ?? 0;
  int get rotation => (m['rotation'] as num?)?.toInt() ?? 0;
  double get fps => (m['fps'] as num?)?.toDouble() ?? 0;
  int get bitrate => (m['bitrate'] as num?)?.toInt() ?? 0;
  int get durationMs => (m['durationMs'] as num?)?.toInt() ?? 0;
  int get subtitleTracks => (m['subtitleTracks'] as num?)?.toInt() ?? 0;
  int get audioTracks => (m['audioTracks'] as num?)?.toInt() ?? 0;
  bool get hwDecoder => m['hwDecoder'] == true;
  bool get known => videoMime.isNotEmpty;

  /// Shown size after rotation.
  double get displayAspect {
    if (width <= 0 || height <= 0) return 16 / 9;
    final swap = rotation == 90 || rotation == 270;
    return swap ? height / width : width / height;
  }
}

/// Picks the playback engine by itself. The user never chooses or sees it.
/// 1. Analyze the file (codec, size, bitrate, HDR, hardware decoder).
/// 2. Build an ordered list of engines; the engine that worked last time
///    for this exact video goes first.
/// 3. If an engine fails or stalls, the player moves to the next one and
///    the result is remembered, so the next play starts on a working engine.
class AutoEngine {
  // Music libraries are big: 128 was too few, older songs were forgotten and lost their engine.
  static const int _maxRememberedFiles = 2000;
  static const _legacyMime = [
    'mp4v',
    'wmv',
    'vc1',
    'rv',
    'h263',
    'flv',
    'msmpeg',
    'divx',
    'xvid',
    'mpeg2video',
    'mpegts',
    'mp2t',
  ];
  static const _legacyExt = [
    'avi',
    'flv',
    'wmv',
    'asf',
    'rm',
    'rmvb',
    'mpg',
    'mpeg',
    'vob',
    'divx',
    '3gp',
    'ts',
    'm2ts',
    'mts',
  ];

  /// Audio formats that many phones cannot decode (no licence for AC3/DTS in Android).
  /// Plain Media3/ExoPlayer would play such a film WITHOUT SOUND, so these videos
  /// start on an engine that can decode the audio (zebff = our FFmpeg, then media_kit, libVLC).
  static const _softAudio = [
    'ac3',
    'eac3',
    'e-ac3',
    'dts',
    'truehd',
    'true-hd',
    'mlp',
  ];

  static bool needsSoftAudio(String audioMime) {
    final m = audioMime.toLowerCase();
    return _softAudio.any(m.contains);
  }

  /// Network sources that are live or need a streaming stack (RTSP, RTMP, UDP, SRT ...).
  /// libVLC is strongest for these, so it goes first. Plain http(s) files keep the normal order.
  static bool isLiveStream(String uri) => RegExp(
    r'^(rtsps?|rtmps?|rtmpt|rtp|udp|srt|mms|mmsh|tcp)://',
    caseSensitive: false,
  ).hasMatch(uri.trim());

  /// The base engine order (before "what worked last time" is applied). Pure, so it is unit-tested.
  /// Android's weak system player is always last. Audio effects need libmpv (FFmpeg / mpv engines).
  static List<EngineKind> preference({
    required bool fxActive,
    bool softAudio = false,
    bool legacy = false,
    bool softwareOnly = false,
    bool liveStream = false,
    bool rotated = false,
  }) {
    final List<EngineKind> pref;
    if (fxActive) {
      pref = [
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.libvlc,
        EngineKind.media3,
      ];
    } else if (liveStream) {
      pref = [
        EngineKind.libvlc,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.zebff,
        EngineKind.media3,
        EngineKind.system,
      ];
    } else if (softAudio) {
      pref = [
        EngineKind.zebff,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.libvlc,
        EngineKind.media3,
        EngineKind.system,
      ];
    } else if (legacy) {
      pref = [
        EngineKind.libvlc,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.zebff,
        EngineKind.media3,
        EngineKind.system,
      ];
    } else if (softwareOnly) {
      pref = [
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.libvlc,
        EngineKind.zebff,
        EngineKind.media3,
        EngineKind.system,
      ];
    } else {
      pref = [
        EngineKind.media3,
        EngineKind.zebff,
        EngineKind.libvlc,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.system,
      ];
    }
    for (final k in EngineKind.values) {
      if (!pref.contains(k)) pref.add(k);
    }
    return pref;
  }

  static Future<VideoProfile> analyze(Video v) async {
    final cached = StabilityCaches.metadata.get(v.uri);
    if (cached is Map) return VideoProfile(cached);
    try {
      final r = await const MethodChannel('zeb/media')
          .invokeMethod<Map<dynamic, dynamic>>('analyze', {
            'uri': v.uri,
            'name': v.name,
          })
          .timeout(const Duration(milliseconds: 1500));
      final metadata = Map.from(r ?? {});
      StabilityCaches.metadata.put(v.uri, metadata);
      return VideoProfile(metadata);
    } on Object catch (_) {
      return VideoProfile.empty();
    }
  }

  static Future<List<EngineKind>> plan(
    Video v,
    VideoProfile p,
    AudioFx fx,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final avail = await PlayerEngine.available();
    final learned = prefs.getString('auto:${v.uri}');
    final bad = prefs.getStringList('autobad:${v.uri}') ?? const <String>[];
    await _touchRememberedFile(prefs, v.uri);

    final container = p.container.toLowerCase();
    final sourcePath = (Uri.tryParse(v.uri)?.path ?? v.uri).toLowerCase();
    final legacy =
        _legacyMime.any(p.videoMime.toLowerCase().contains) ||
        _legacyExt.any(
          (ext) => container.contains(ext) || sourcePath.endsWith('.$ext'),
        );
    final pref = preference(
      fxActive: fx.active,
      softAudio: needsSoftAudio(p.audioMime),
      legacy: legacy,
      softwareOnly: p.known && !p.hwDecoder,
      liveStream: isLiveStream(v.uri),
      rotated: p.rotation != 0,
    );
    for (final k in EngineKind.values) {
      if (!pref.contains(k)) pref.add(k);
    }

    final order = <EngineKind>[];
    final learnedKind = EngineKind.values
        .where((k) => k.name == learned)
        .firstOrNull;
    if (learnedKind != null &&
        !bad.contains(learnedKind.name) &&
        !(fx.active &&
            learnedKind != EngineKind.ffmpeg &&
            learnedKind != EngineKind.mpv)) {
      order.add(learnedKind);
    }
    order.addAll(
      pref.where((k) => !order.contains(k) && !bad.contains(k.name)),
    );
    order.addAll(pref.where((k) => !order.contains(k)));
    return order.where(avail.contains).toList();
  }

  static Future<void> remember(Video v, EngineKind k) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auto:${v.uri}', k.name);
    await _touchRememberedFile(prefs, v.uri);
    // An engine that works now is no longer "bad" (the earlier failure may have been temporary).
    final bad = prefs.getStringList('autobad:${v.uri}');
    if (bad != null && bad.contains(k.name)) {
      await prefs.setStringList(
        'autobad:${v.uri}',
        bad.where((n) => n != k.name).toList(),
      );
    }
  }

  static Future<void> markBad(Video v, EngineKind k) => markBadUri(v.uri, k);

  static Future<void> markBadUri(String uri, EngineKind k) async {
    final prefs = await SharedPreferences.getInstance();
    final bad = {
      ...(prefs.getStringList('autobad:$uri') ?? const <String>[]),
      k.name,
    };
    await prefs.setStringList('autobad:$uri', bad.toList());
    await _touchRememberedFile(prefs, uri);
    if (prefs.getString('auto:$uri') == k.name) await prefs.remove('auto:$uri');
  }

  static Future<void> _touchRememberedFile(
    SharedPreferences prefs,
    String uri,
  ) async {
    final key = 'autotime:$uri';
    await prefs.setInt(key, DateTime.now().millisecondsSinceEpoch);
    final tracked = prefs
        .getKeys()
        .where((k) => k.startsWith('autotime:'))
        .toList();
    if (tracked.length <= _maxRememberedFiles) return;
    tracked.sort(
      (a, b) => (prefs.getInt(a) ?? 0).compareTo(prefs.getInt(b) ?? 0),
    );
    for (final stale in tracked.take(tracked.length - _maxRememberedFiles)) {
      final oldUri = stale.substring('autotime:'.length);
      await prefs.remove(stale);
      await prefs.remove('auto:$oldUri');
      await prefs.remove('autobad:$oldUri');
    }
  }

  /// Forget everything learned (Settings > Player > Reset).
  static Future<void> forgetAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k
        in prefs
            .getKeys()
            .where(
              (k) =>
                  k.startsWith('auto:') ||
                  k.startsWith('autobad:') ||
                  k.startsWith('autotime:'),
            )
            .toList()) {
      await prefs.remove(k);
    }
  }
}
