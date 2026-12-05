import 'package:flutter/foundation.dart';

import '../app_databases.dart';
import '../db/media_key.dart';

/// Connects the player to the User Data database: resume position, play count and history,
/// watched ranges, daily watch time and engine memory.
///
/// Every method swallows its own errors. A database problem must never stop a video.
class PlaybackRecorder {
  PlaybackRecorder({required this.uriOrPath, this.knownSize});

  final String uriOrPath;
  final int? knownSize;

  String? _key;
  int? _historyId;
  int _lastDuration = 0;
  Duration? _rangeStart;
  Duration? _lastPos;
  DateTime? _lastTick;
  int _unsavedWatchMs = 0;

  Future<String> _mediaKey() async =>
      _key ??= await MediaKey.forFile(uriOrPath, knownSize: knownSize);

  /// Where playback should continue, in milliseconds (null = start from the beginning).
  Future<int?> resumeMs() async {
    try {
      final r = await AppDatabases.instance.user.resumeFor(await _mediaKey());
      if (r == null || r.isFinished || r.positionMs < 3000) return null;
      return r.positionMs;
    } on Object catch (e) {
      debugPrint('PlaybackRecorder.resumeMs: $e');
      return null;
    }
  }

  Future<void> begin({String? engine}) async {
    try {
      _historyId = await AppDatabases.instance.user.recordPlayStart(
        await _mediaKey(),
        engine: engine,
      );
    } on Object catch (e) {
      debugPrint('PlaybackRecorder.begin: $e');
    }
  }

  /// Call about every 10 seconds while playing (the player's timer does the throttling).
  Future<void> tick(
    Duration position,
    Duration duration, {
    required bool playing,
  }) async {
    try {
      _lastDuration = duration.inMilliseconds;
      final now = DateTime.now();
      if (playing) {
        _rangeStart ??= position;
        final last = _lastTick;
        if (last != null) {
          final dt = now.difference(last).inMilliseconds;
          if (dt > 0 && dt < 30000) _unsavedWatchMs += dt;
        }
      } else {
        await _closeRange(position);
      }
      _lastTick = now;
      _lastPos = position;
      // A jump (seek) ends the current watched range.
      await AppDatabases.instance.user.saveResume(
        await _mediaKey(),
        position.inMilliseconds,
        _lastDuration,
      );
    } on Object catch (e) {
      debugPrint('PlaybackRecorder.tick: $e');
    }
  }

  Future<void> _closeRange(Duration end) async {
    final s = _rangeStart;
    _rangeStart = null;
    if (s != null && end > s) {
      await AppDatabases.instance.user.addWatchedRange(
        await _mediaKey(),
        s.inMilliseconds,
        end.inMilliseconds,
      );
    }
  }

  /// Pause, seek or leaving the player: store the watched part and the watch time.
  Future<void> pausedOrSeeked(Duration position) async {
    try {
      await _closeRange(_lastPos ?? position);
      _lastPos = position;
      await _flushWatchTime();
    } on Object catch (e) {
      debugPrint('PlaybackRecorder.pausedOrSeeked: $e');
    }
  }

  Future<void> _flushWatchTime({bool audio = false}) async {
    if (_unsavedWatchMs > 0) {
      final ms = _unsavedWatchMs;
      _unsavedWatchMs = 0;
      await AppDatabases.instance.user.addWatchTime(ms, audio: audio);
    }
  }

  Future<void> end(Duration position) async {
    try {
      await _closeRange(position);
      await _flushWatchTime();
      final key = await _mediaKey();
      await AppDatabases.instance.user.saveResume(
        key,
        position.inMilliseconds,
        _lastDuration,
      );
      final id = _historyId;
      if (id != null) {
        final done =
            _lastDuration > 0 &&
            position.inMilliseconds >= _lastDuration * 0.95;
        await AppDatabases.instance.user.recordPlayEnd(
          id,
          position.inMilliseconds,
          completed: done,
        );
      }
    } on Object catch (e) {
      debugPrint('PlaybackRecorder.end: $e');
    }
  }

  /// Engine memory: which engine worked or failed for this file and for this codec mix.
  Future<void> engineResult(
    String engine,
    bool ok, {
    String? codecSignature,
    String? errorCode,
  }) async {
    try {
      final db = AppDatabases.instance.user;
      await db.recordEngineResult(
        'file',
        await _mediaKey(),
        engine,
        ok,
        errorCode: errorCode,
      );
      if (codecSignature != null && codecSignature.isNotEmpty) {
        await db.recordEngineResult(
          'codec',
          codecSignature,
          engine,
          ok,
          errorCode: errorCode,
        );
      }
    } on Object catch (e) {
      debugPrint('PlaybackRecorder.engineResult: $e');
    }
  }
}
