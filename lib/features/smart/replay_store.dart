import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'replay_tracker.dart';

class ReplayStore {
  ReplayStore._();

  static const String _storageKey = 'sm_replay_json';
  static const String _backupKey = 'sm_replay_json_bad';
  static const int _maxItems = 500;

  static Future<List<ReplayMoment>> list() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return _readMoments(prefs);
  }

  static Future<List<ReplayMoment>> forVideo(String videoKey) async {
    final List<ReplayMoment> moments = await list();

    return moments
        .where((ReplayMoment moment) => moment.videoKey == videoKey)
        .toList()
      ..sort(
        (ReplayMoment a, ReplayMoment b) => a.startMs.compareTo(b.startMs),
      );
  }

  static Future<void> add(ReplayMoment moment) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<ReplayMoment> moments = _readMoments(prefs);

    final int start = moment.startMs;
    final int end = moment.endMs;

    if (end <= start) return;

    final int existingIndex = moments.indexWhere(
      (ReplayMoment existing) =>
          existing.videoKey == moment.videoKey &&
          _rangesOverlap(existing.startMs, existing.endMs, start, end),
    );

    if (existingIndex >= 0) {
      final ReplayMoment existing = moments[existingIndex];

      moments[existingIndex] = ReplayMoment(
        id: existing.id,
        videoKey: existing.videoKey,
        videoName: existing.videoName.isNotEmpty
            ? existing.videoName
            : moment.videoName,
        videoUri: existing.videoUri.isNotEmpty
            ? existing.videoUri
            : moment.videoUri,
        startMs: existing.startMs < start ? existing.startMs : start,
        endMs: existing.endMs > end ? existing.endMs : end,
        title: existing.title,
        createdMs: existing.createdMs,
      );
    } else {
      final String id = moment.id.isNotEmpty
          ? moment.id
          : DateTime.now().microsecondsSinceEpoch.toString();

      moments.add(
        ReplayMoment(
          id: id,
          videoKey: moment.videoKey,
          videoName: moment.videoName,
          videoUri: moment.videoUri,
          startMs: moment.startMs,
          endMs: moment.endMs,
          title: moment.title,
          createdMs: moment.createdMs > 0
              ? moment.createdMs
              : DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }

    moments.sort(
      (ReplayMoment a, ReplayMoment b) => a.createdMs.compareTo(b.createdMs),
    );

    if (moments.length > _maxItems) {
      moments.removeRange(0, moments.length - _maxItems);
    }

    await _writeMoments(prefs, moments);
  }

  static Future<void> rename(String id, String title) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<ReplayMoment> moments = _readMoments(prefs);
    final int index = moments.indexWhere(
      (ReplayMoment moment) => moment.id == id,
    );

    if (index < 0) return;

    final ReplayMoment old = moments[index];

    moments[index] = ReplayMoment(
      id: old.id,
      videoKey: old.videoKey,
      videoName: old.videoName,
      videoUri: old.videoUri,
      startMs: old.startMs,
      endMs: old.endMs,
      title: title.trim().isEmpty ? old.title : title.trim(),
      createdMs: old.createdMs,
    );

    await _writeMoments(prefs, moments);
  }

  static Future<void> delete(String id) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<ReplayMoment> moments = _readMoments(prefs);

    moments.removeWhere((ReplayMoment moment) => moment.id == id);

    await _writeMoments(prefs, moments);
  }

  /// The damaged replay data that was set aside (null when nothing was ever damaged).
  /// Kept so the data can be recovered or inspected instead of being lost.
  static Future<String?> damagedBackup() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_backupKey);
  }

  static Future<void> clearAll() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    await prefs.remove(_backupKey);
  }

  static List<ReplayMoment> _readMoments(SharedPreferences prefs) {
    final String? raw = prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) return <ReplayMoment>[];

    try {
      final Object? decoded = jsonDecode(raw);

      if (decoded is! List) {
        throw const FormatException('Replay data is not a list');
      }

      final List<ReplayMoment> moments = <ReplayMoment>[];

      for (final Object? item in decoded) {
        if (item is! Map) {
          throw const FormatException('Invalid replay item');
        }

        final Map<String, dynamic> map = <String, dynamic>{};
        item.forEach((Object? key, Object? value) {
          if (key is String) map[key] = value;
        });

        final ReplayMoment moment = ReplayMoment.fromJson(map);

        if (moment.id.isEmpty || moment.endMs <= moment.startMs) {
          throw const FormatException('Invalid replay moment');
        }

        moments.add(moment);
      }

      moments.sort(
        (ReplayMoment a, ReplayMoment b) => a.createdMs.compareTo(b.createdMs),
      );

      if (moments.length > _maxItems) {
        moments.removeRange(0, moments.length - _maxItems);
      }

      return moments;
    } on Object catch (_) {
      // Keep damaged data for possible recovery.
      unawaited(prefs.setString(_backupKey, raw));
      unawaited(prefs.remove(_storageKey));
      return <ReplayMoment>[];
    }
  }

  static Future<void> _writeMoments(
    SharedPreferences prefs,
    List<ReplayMoment> moments,
  ) async {
    final String encoded = jsonEncode(
      moments.map((ReplayMoment moment) => moment.toJson()).toList(),
    );

    await prefs.setString(_storageKey, encoded);
  }

  static bool _rangesOverlap(
    int firstStart,
    int firstEnd,
    int secondStart,
    int secondEnd,
  ) {
    return firstStart < secondEnd && secondStart < firstEnd;
  }
}
