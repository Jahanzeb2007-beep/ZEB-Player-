// =============================================================================
// ZEB Music Module — Smart Playlist Rule Builder & Evaluator + Time Period Stats
// =============================================================================

import 'dart:convert';
import '../models/music_models.dart';

enum SmartField {
  rating,
  playCount,
  skipCount,
  lastPlayedDaysAgo,
  addedDaysAgo,
  year,
  genre,
  bitrateKbps,
  isLossless,
  hasLyrics,
  isFavorite,
  durationSeconds,
}

enum SmartOp {
  equals,
  notEquals,
  greaterThan,
  lessThan,
  contains,
  isTrue,
  isFalse,
}

enum SmartCombine { and, or }

enum StatsPeriod { pastWeek, pastMonth, pastYear, allTime }

class SmartRuleCondition {
  final SmartField field;
  final SmartOp op;
  final String value;

  const SmartRuleCondition({
    required this.field,
    required this.op,
    this.value = '',
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'field': field.name,
    'op': op.name,
    'value': value,
  };

  factory SmartRuleCondition.fromJson(Map<String, dynamic> m) =>
      SmartRuleCondition(
        field: SmartField.values.firstWhere(
          (SmartField f) => f.name == m['field'],
          orElse: () => SmartField.playCount,
        ),
        op: SmartOp.values.firstWhere(
          (SmartOp o) => o.name == m['op'],
          orElse: () => SmartOp.greaterThan,
        ),
        value: (m['value'] ?? '') as String,
      );
}

class SmartRuleSet {
  final String id;
  final String name;
  final String
  presetType; // 'custom' | 'recently_added' | 'most_played' | 'never_played' | 'favorites' | 'forgotten_favorites' | 'on_this_day'
  final SmartCombine combine;
  final List<SmartRuleCondition> conditions;
  final int limit;

  const SmartRuleSet({
    required this.id,
    required this.name,
    this.presetType = 'custom',
    this.combine = SmartCombine.and,
    this.conditions = const <SmartRuleCondition>[],
    this.limit = 100,
  });

  String toRuleJson() => jsonEncode(<String, dynamic>{
    'type': presetType,
    'combine': combine.name,
    'limit': limit,
    'conditions': conditions.map((SmartRuleCondition c) => c.toJson()).toList(),
  });

  factory SmartRuleSet.fromRuleJson(String id, String name, String raw) {
    final Map<String, dynamic> m = jsonDecode(raw) as Map<String, dynamic>;
    return SmartRuleSet(
      id: id,
      name: name,
      presetType: (m['type'] ?? 'custom') as String,
      combine: m['combine'] == 'or' ? SmartCombine.or : SmartCombine.and,
      limit: (m['limit'] as num?)?.toInt() ?? 100,
      conditions: ((m['conditions'] as List<dynamic>?) ?? <dynamic>[])
          .map(
            (dynamic e) =>
                SmartRuleCondition.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class SmartPlaylistEvaluator {
  static List<SongItem> evaluate(
    SmartRuleSet rule,
    List<SongItem> library, {
    DateTime? now,
  }) {
    final DateTime clock = now ?? DateTime.now();
    final int nowMs = clock.millisecondsSinceEpoch;
    final List<SongItem> visible = library
        .where((SongItem s) => !s.isHidden && !s.isInVault)
        .toList();

    List<SongItem> matched;
    switch (rule.presetType) {
      case 'recently_added':
        matched = List<SongItem>.from(
          visible,
        )..sort((SongItem a, SongItem b) => b.addedAtMs.compareTo(a.addedAtMs));
        break;
      case 'most_played':
        matched = visible.where((SongItem s) => s.playCount > 0).toList()
          ..sort(
            (SongItem a, SongItem b) => b.playCount.compareTo(a.playCount),
          );
        break;
      case 'never_played':
        matched = visible.where((SongItem s) => s.playCount == 0).toList();
        break;
      case 'favorites':
        matched = visible
            .where((SongItem s) => s.isFavorite || s.rating >= 4.0)
            .toList();
        break;
      case 'forgotten_favorites':
        final int thirtyDaysAgo =
            nowMs - const Duration(days: 30).inMilliseconds;
        matched =
            visible
                .where(
                  (SongItem s) =>
                      (s.playCount >= 5 || s.isFavorite || s.rating >= 4.0) &&
                      s.lastPlayedAtMs > 0 &&
                      s.lastPlayedAtMs < thirtyDaysAgo,
                )
                .toList()
              ..sort(
                (SongItem a, SongItem b) => b.playCount.compareTo(a.playCount),
              );
        break;
      case 'on_this_day':
        matched = visible.where((SongItem s) {
          if (s.addedAtMs <= 0) return false;
          final DateTime added = DateTime.fromMillisecondsSinceEpoch(
            s.addedAtMs,
          );
          return added.month == clock.month &&
              added.day == clock.day &&
              added.year < clock.year;
        }).toList();
        break;
      default:
        matched = visible
            .where((SongItem s) => _matchesAllOrAny(s, rule, nowMs))
            .toList();
        break;
    }

    if (rule.limit > 0 && matched.length > rule.limit) {
      return matched.sublist(0, rule.limit);
    }
    return matched;
  }

  static bool _matchesAllOrAny(SongItem s, SmartRuleSet rule, int nowMs) {
    if (rule.conditions.isEmpty) return true;
    if (rule.combine == SmartCombine.and) {
      return rule.conditions.every(
        (SmartRuleCondition c) => _matches(s, c, nowMs),
      );
    }
    return rule.conditions.any((SmartRuleCondition c) => _matches(s, c, nowMs));
  }

  static bool _matches(SongItem s, SmartRuleCondition c, int nowMs) {
    switch (c.field) {
      case SmartField.rating:
        return _cmpNum(s.rating, c.op, double.tryParse(c.value) ?? 0);
      case SmartField.playCount:
        return _cmpNum(
          s.playCount.toDouble(),
          c.op,
          double.tryParse(c.value) ?? 0,
        );
      case SmartField.skipCount:
        return _cmpNum(
          s.skipCount.toDouble(),
          c.op,
          double.tryParse(c.value) ?? 0,
        );
      case SmartField.year:
        return _cmpNum(s.year.toDouble(), c.op, double.tryParse(c.value) ?? 0);
      case SmartField.bitrateKbps:
        return _cmpNum(
          s.bitrateKbps.toDouble(),
          c.op,
          double.tryParse(c.value) ?? 0,
        );
      case SmartField.durationSeconds:
        return _cmpNum(
          s.durationMs / 1000.0,
          c.op,
          double.tryParse(c.value) ?? 0,
        );
      case SmartField.lastPlayedDaysAgo:
        final double days = s.lastPlayedAtMs <= 0
            ? 99999.0
            : (nowMs - s.lastPlayedAtMs) / Duration.millisecondsPerDay;
        return _cmpNum(days, c.op, double.tryParse(c.value) ?? 0);
      case SmartField.addedDaysAgo:
        final double days = s.addedAtMs <= 0
            ? 99999.0
            : (nowMs - s.addedAtMs) / Duration.millisecondsPerDay;
        return _cmpNum(days, c.op, double.tryParse(c.value) ?? 0);
      case SmartField.genre:
        final String g = s.genre.toLowerCase();
        final String v = c.value.toLowerCase();
        if (c.op == SmartOp.equals) return g == v;
        if (c.op == SmartOp.notEquals) return g != v;
        return g.contains(v);
      case SmartField.isLossless:
        return c.op == SmartOp.isFalse ? !s.isLossless : s.isLossless;
      case SmartField.hasLyrics:
        return c.op == SmartOp.isFalse ? !s.hasLyrics : s.hasLyrics;
      case SmartField.isFavorite:
        return c.op == SmartOp.isFalse ? !s.isFavorite : s.isFavorite;
    }
  }

  static bool _cmpNum(double actual, SmartOp op, double target) {
    switch (op) {
      case SmartOp.equals:
        return (actual - target).abs() < 0.001;
      case SmartOp.notEquals:
        return (actual - target).abs() >= 0.001;
      case SmartOp.greaterThan:
        return actual > target;
      case SmartOp.lessThan:
        return actual < target;
      default:
        return actual >= target;
    }
  }

  /// Computes Most Played / Most Skipped / Listening Streaks for week/month/year/all-time.
  static List<MapEntry<String, int>> rankMediaKeysByPeriod({
    required List<PlayLogEntry> logs,
    required StatsPeriod period,
    bool bySkips = false,
    DateTime? now,
  }) {
    final DateTime clock = now ?? DateTime.now();
    final int cutoffMs = switch (period) {
      StatsPeriod.pastWeek =>
        clock.subtract(const Duration(days: 7)).millisecondsSinceEpoch,
      StatsPeriod.pastMonth =>
        clock.subtract(const Duration(days: 30)).millisecondsSinceEpoch,
      StatsPeriod.pastYear =>
        clock.subtract(const Duration(days: 365)).millisecondsSinceEpoch,
      StatsPeriod.allTime => 0,
    };

    final Map<String, int> counts = <String, int>{};
    for (final PlayLogEntry log in logs) {
      if (log.playedAtMs < cutoffMs) continue;
      if (bySkips) {
        if (log.skipped) {
          counts[log.mediaKey] = (counts[log.mediaKey] ?? 0) + 1;
        }
      } else {
        if (!log.skipped) {
          counts[log.mediaKey] = (counts[log.mediaKey] ?? 0) + 1;
        }
      }
    }

    final List<MapEntry<String, int>> sorted = counts.entries.toList()
      ..sort(
        (MapEntry<String, int> a, MapEntry<String, int> b) =>
            b.value.compareTo(a.value),
      );
    return sorted;
  }

  /// Calculates consecutive local listening days ending today or yesterday.
  static int calculateListeningStreakDays(
    List<PlayLogEntry> logs, {
    DateTime? now,
  }) {
    if (logs.isEmpty) return 0;
    final Set<String> days = <String>{};
    for (final PlayLogEntry log in logs) {
      if (log.listenedMs < 10000) continue;
      final DateTime d = DateTime.fromMillisecondsSinceEpoch(log.playedAtMs);
      days.add(
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      );
    }
    if (days.isEmpty) return 0;

    DateTime cursor = now ?? DateTime.now();
    String keyFor(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    if (!days.contains(keyFor(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(keyFor(cursor))) return 0;
    }

    int streak = 0;
    while (days.contains(keyFor(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}
