import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ignored_error.dart';

/// A tiny offline "health log": the last [maxEntries] things the silent self-healing did
/// (an engine failed, a freeze was nudged, the app died while a video was open ...).
///
/// Only the owner sees it (inside the password-protected Owner Info page). Nothing is sent
/// anywhere. It never stores file names, paths or personal data: only time, event type,
/// engine name and the codec mix. It never throws and never slows playback.
class ZebLog {
  ZebLog._();

  static const _key = 'zeb_health_log';
  static const maxEntries = 80;
  static Future<void> _tail = Future<void>.value();

  /// Adds one line. Calls are queued so quick events never overwrite each other.
  static Future<void> add(
    String type, {
    String engine = '',
    String detail = '',
  }) {
    final line =
        '${DateTime.now().millisecondsSinceEpoch}|${_clean(type)}|${_clean(engine)}|${_clean(detail)}';
    _tail = _tail.then((_) => _append(line)).catchError((Object e) {
      debugPrint('ZEB log: $e');
    });
    return _tail;
  }

  static String _clean(String s) =>
      s.replaceAll('|', '/').replaceAll('\n', ' ').trim();

  static Future<void> _append(String line) async {
    final p = await SharedPreferences.getInstance();
    final all = <String>[...?p.getStringList(_key), line];
    while (all.length > maxEntries) {
      all.removeAt(0);
    }
    await p.setStringList(_key, all);
  }

  /// Newest first, ready to show: "2026-12-01 08:02  engine-fail  mpv  hevc|aac|mkv".
  static Future<List<String>> lines() async {
    try {
      final p = await SharedPreferences.getInstance();
      final out = <String>[];
      for (final raw in (p.getStringList(_key) ?? const <String>[]).reversed) {
        final f = raw.split('|');
        if (f.length < 4) continue;
        final ms = int.tryParse(f[0]);
        if (ms == null) continue;
        out.add(
          '${_stamp(DateTime.fromMillisecondsSinceEpoch(ms))}  ${f[1]}  ${f[2]}  ${f[3]}'
              .trimRight(),
        );
      }
      return out;
    } on Object catch (_) {
      return const <String>[];
    }
  }

  static Future<void> clear() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_key);
    } on Object catch (caught) {
      ignoredError('zeb_log.clear', caught);
    }
  }

  static String _stamp(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }
}
