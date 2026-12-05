import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/auto_engine.dart';
import '../../engines/player_engine.dart';
import 'zeb_log.dart';

/// What was found at start-up after the app died while a video was open.
class CrashReport {
  const CrashReport({
    required this.uri,
    required this.engine,
    required this.phase,
    required this.markedBad,
  });
  final String uri;
  final String engine;
  final String phase; // 'opening' or 'playing'
  final bool markedBad;
}

/// Protects the app from a crash loop caused by a NATIVE engine (libmpv, FFmpeg, libVLC ...).
///
/// A native crash kills the whole process, so no Dart try/catch can see it. The only way to
/// notice is on the next start. The player keeps a small note while a video is open:
///  - phase "opening": written before the engine opens the file.
///  - phase "playing": set once the video really plays (a few seconds in).
///  - removed when the player closes normally.
/// If the note is still there at the next start, the app died with that video open:
///  - died while "opening": that engine cannot open that file -> marked bad at once.
///  - died while "playing": could be a real crash, but also the user swiping the app away or
///    Android killing it for memory. So the pair gets a strike, and only 2 strikes in a row
///    (a normal close in between clears them) mark the engine bad for that file.
/// "Bad" only moves an engine to the back of the list for that one file; other videos are
/// not affected and the engine is still tried last. Offline, no new library, never throws.
class CrashBreaker {
  CrashBreaker._();

  static const _key = 'zeb_inflight';
  static const _strikesKey = 'zeb_strikes';
  static const strikesToMarkBad = 2;

  /// Call right before an engine opens [uri].
  static Future<void> begin(String uri, String engine) async {
    await _write({'uri': uri, 'engine': engine, 'phase': 'opening'});
  }

  /// Call once the video really plays.
  static Future<void> markPlaying() async {
    try {
      final p = await SharedPreferences.getInstance();
      final m = _decode(p.getString(_key));
      if (m == null) return;
      m['phase'] = 'playing';
      await p.setString(_key, jsonEncode(m));
    } on Object catch (e) {
      debugPrint('ZEB crash breaker playing: $e');
    }
  }

  /// Call when the player closes normally. Also forgets earlier strikes of that pair.
  static Future<void> clear() async {
    try {
      final p = await SharedPreferences.getInstance();
      final m = _decode(p.getString(_key));
      await p.remove(_key);
      if (m != null && m['phase'] == 'playing')
        await _setStrikes(p, '${m['uri']}|${m['engine']}', 0);
    } on Object catch (e) {
      debugPrint('ZEB crash breaker clear: $e');
    }
  }

  /// Call once at app start. Returns what was open when the app died, or null after a clean exit.
  static Future<CrashReport?> recover() async {
    try {
      final p = await SharedPreferences.getInstance();
      final m = _decode(p.getString(_key));
      await p.remove(_key);
      if (m == null) return null;
      final uri = m['uri'];
      final engine = m['engine'];
      final phase = m['phase'] == 'playing' ? 'playing' : 'opening';
      if (uri is! String || engine is! String) return null;
      final kind = EngineKind.values.where((k) => k.name == engine).firstOrNull;
      if (kind == null) return null;
      final pair = '$uri|$engine';
      var bad = false;
      if (phase == 'opening') {
        bad = true;
      } else {
        final strikes = _getStrikes(p, pair) + 1;
        if (strikes >= strikesToMarkBad) {
          bad = true;
        } else {
          await _setStrikes(p, pair, strikes);
        }
      }
      if (bad) {
        await AutoEngine.markBadUri(uri, kind);
        await _setStrikes(p, pair, 0);
      }
      unawaited(
        ZebLog.add(
          'app-died-$phase',
          engine: engine,
          detail: bad ? 'engine moved back for that file' : 'strike',
        ),
      );
      return CrashReport(
        uri: uri,
        engine: engine,
        phase: phase,
        markedBad: bad,
      );
    } on Object catch (e) {
      debugPrint('ZEB crash breaker recover: $e');
      return null;
    }
  }

  static Map<String, dynamic>? _decode(String? raw) {
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw);
      return m is Map ? Map<String, dynamic>.from(m) : null;
    } on Object catch (_) {
      return null;
    }
  }

  static Future<void> _write(Map<String, dynamic> m) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode(m));
    } on Object catch (e) {
      debugPrint('ZEB crash breaker write: $e');
    }
  }

  static Map<String, dynamic> _strikes(SharedPreferences p) =>
      _decode(p.getString(_strikesKey)) ?? <String, dynamic>{};

  static int _getStrikes(SharedPreferences p, String pair) =>
      (_strikes(p)[pair] as num?)?.toInt() ?? 0;

  static Future<void> _setStrikes(
    SharedPreferences p,
    String pair,
    int n,
  ) async {
    final all = _strikes(p);
    if (n <= 0) {
      all.remove(pair);
    } else {
      all[pair] = n;
      // Keep the note small: only the 20 newest pairs.
      while (all.length > 20) {
        all.remove(all.keys.first);
      }
    }
    await p.setString(_strikesKey, jsonEncode(all));
  }
}
