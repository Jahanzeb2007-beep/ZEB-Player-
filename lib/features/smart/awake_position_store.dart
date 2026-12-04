import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AwakePositionStore {
  static const String _indexKey = 'sm_awake_index';
  static const String _positionPrefix = 'sm_awake:';
  static const int _maxVideos = 200;

  static Future<void> _writeQueue = Future<void>.value();

  static Future<T> _serialized<T>(Future<T> Function() action) {
    final completer = _Completer<T>();

    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await action());
      } on Object catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });

    return completer.future;
  }

  static Future<void> save(String videoKey, Duration position) {
    return _serialized<void>(() async {
      final prefs = await SharedPreferences.getInstance();
      final key = _positionKey(videoKey);

      final index = await _readIndex(prefs);
      index.remove(videoKey);
      index.add(videoKey);

      await prefs.setInt(key, position.inMilliseconds);

      while (index.length > _maxVideos) {
        final oldest = index.removeAt(0);
        await prefs.remove(_positionKey(oldest));
      }

      await prefs.setString(_indexKey, jsonEncode(index));
    });
  }

  static Future<Duration?> load(String videoKey) async {
    final prefs = await SharedPreferences.getInstance();
    final milliseconds = prefs.getInt(_positionKey(videoKey));

    if (milliseconds == null) return null;

    return Duration(milliseconds: milliseconds);
  }

  static Future<void> clear(String videoKey) {
    return _serialized<void>(() async {
      final prefs = await SharedPreferences.getInstance();
      final index = await _readIndex(prefs);

      index.remove(videoKey);

      await prefs.remove(_positionKey(videoKey));
      await prefs.setString(_indexKey, jsonEncode(index));
    });
  }

  static String _positionKey(String videoKey) {
    return '$_positionPrefix$videoKey';
  }

  static Future<List<String>> _readIndex(
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString(_indexKey);

    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);

        if (decoded is List) {
          return decoded.whereType<String>().toSet().toList();
        }
      } on Object catch (_) {
        // Rebuild the index if its stored JSON is invalid.
      }
    }

    final recovered = prefs
        .getKeys()
        .where((key) => key.startsWith(_positionPrefix))
        .map((key) => key.substring(_positionPrefix.length))
        .toList();

    return recovered;
  }
}

class _Completer<T> {
  final _completer = Completer<T>();

  Future<T> get future => _completer.future;

  void complete(T value) => _completer.complete(value);

  void completeError(Object error, StackTrace stackTrace) {
    _completer.completeError(error, stackTrace);
  }
}
