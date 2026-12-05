import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../engines/player_engine.dart';
import 'stream_models.dart';
import 'stream_prober.dart';
import '../../core/stability/ignored_error.dart';

/// What happened when an engine played a stream (reported by the player screen).
class EngineOutcome {
  const EngineOutcome({
    required this.started,
    this.startMs = 0,
    this.stalls = 0,
  });
  final bool started;
  final int startMs;
  final int stalls;
}

/// The "engine lab". Before a network stream plays, it decides which engine should go
/// first, using (1) what the link is (HLS, DASH, plain file, live), (2) what the first bytes
/// say (audio codecs), and (3) what really happened the last times a stream from the same
/// server played on each engine. It never plays the stream on several engines at once:
/// that would double the data use, heat the phone and could make servers refuse the link.
class EngineLab {
  EngineLab._();

  static const _prefix = 'streamlab.v1.';

  static String keyFor(Uri u) =>
      '$_prefix${u.scheme.toLowerCase()}://${u.host.toLowerCase()}';

  /// [base] is the order ZebEngine.plan already produced (it respects the HW/SW choice,
  /// battery, heat and which engines exist). The lab only re-orders it. Audio Studio
  /// effects need libmpv, so with [audioFxActive] nothing is changed.
  static Future<List<EngineKind>> order(
    StreamSource source,
    ProbeResult? probe,
    List<EngineKind> base, {
    bool audioFxActive = false,
  }) async {
    if (audioFxActive || base.length < 2) return base;
    final stats = await _load(source.uri);
    if (stats.isNotEmpty) return rankByMemory(base, stats);
    return rankByRules(base, source.kind, probe?.hls);
  }

  /// Pure, unit-tested.
  static List<EngineKind> rankByRules(
    List<EngineKind> base,
    StreamKind kind,
    HlsInfo? hls,
  ) {
    final preferred = switch (kind) {
      StreamKind.rtsp || StreamKind.rtmp || StreamKind.udp => [
        EngineKind.libvlc,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.zebff,
        EngineKind.media3,
      ],
      StreamKind.dash => [
        EngineKind.media3,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.libvlc,
      ],
      StreamKind.hls when hls != null && hls.hasSoftAudio => [
        EngineKind.zebff,
        EngineKind.ffmpeg,
        EngineKind.libvlc,
        EngineKind.media3,
        EngineKind.mpv,
      ],
      StreamKind.hls => [
        EngineKind.media3,
        EngineKind.libvlc,
        EngineKind.ffmpeg,
        EngineKind.mpv,
      ],
      _ => [
        EngineKind.media3,
        EngineKind.libvlc,
        EngineKind.ffmpeg,
        EngineKind.mpv,
      ],
    };
    int rank(EngineKind k) {
      final i = preferred.indexOf(k);
      return i < 0 ? 100 : i;
    }

    final indexed = [for (var i = 0; i < base.length; i++) (i, base[i])];
    indexed.sort((a, b) {
      final c = rank(a.$2).compareTo(rank(b.$2));
      return c != 0 ? c : a.$1.compareTo(b.$1); // stable
    });
    return [for (final e in indexed) e.$2];
  }

  /// Pure, unit-tested. [stats] maps engine name -> {ok, fail, stalls, startMs(avg)}.
  static List<EngineKind> rankByMemory(
    List<EngineKind> base,
    Map<String, Map<String, num>> stats,
  ) {
    double score(EngineKind k) {
      final s = stats[k.name];
      if (s == null) return 0;
      return (s['ok'] ?? 0) * 3 -
          (s['fail'] ?? 0) * 4 -
          (s['stalls'] ?? 0) * 1.5 -
          (s['startMs'] ?? 0) / 1500;
    }

    final indexed = [for (var i = 0; i < base.length; i++) (i, base[i])];
    indexed.sort((a, b) {
      final d = score(b.$2) - score(a.$2);
      if (d.abs() >= 2) return d > 0 ? 1 : -1;
      return a.$1.compareTo(b.$1);
    });
    return [for (final e in indexed) e.$2];
  }

  static Future<void> record(Uri u, EngineKind k, EngineOutcome o) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = keyFor(u);
      final all = _decode(prefs.getString(key));
      final s = Map<String, num>.from(
        all[k.name] ?? const {'ok': 0, 'fail': 0, 'stalls': 0, 'startMs': 0},
      );
      if (o.started) {
        final ok = (s['ok'] ?? 0).toInt();
        s['startMs'] = (((s['startMs'] ?? 0) * ok) + o.startMs) / (ok + 1);
        s['ok'] = ok + 1;
        s['stalls'] = (s['stalls'] ?? 0) + o.stalls;
      } else {
        s['fail'] = (s['fail'] ?? 0) + 1;
      }
      all[k.name] = s;
      await prefs.setString(key, jsonEncode(all));
    } on Object catch (caught) {
      ignoredError('engine_lab.record', caught);
    }
  }

  static Future<Map<String, Map<String, num>>> _load(Uri u) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _decode(prefs.getString(keyFor(u)));
    } on Object catch (_) {
      return {};
    }
  }

  static Map<String, Map<String, num>> _decode(String? raw) {
    if (raw == null) return {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m.map(
        (k, v) => MapEntry(
          k,
          (v as Map).map((a, b) => MapEntry(a as String, b as num)),
        ),
      );
    } on Object catch (_) {
      return {};
    }
  }

  static Future<void> forgetAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k
        in prefs.getKeys().where((e) => e.startsWith(_prefix)).toList()) {
      await prefs.remove(k);
    }
  }
}
