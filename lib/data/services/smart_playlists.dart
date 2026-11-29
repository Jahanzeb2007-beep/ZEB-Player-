import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';

import '../db/library_database.dart';
import '../db/user_database.dart';

/// Evaluates a smart playlist rule into media keys. Rules (rule_json):
///   {"type":"most_played","limit":50}
///   {"type":"added_days","days":30}
///   {"type":"never_played"}
/// They update themselves because they are evaluated every time they are opened.
class SmartPlaylistService {
  SmartPlaylistService(this.library, this.user);
  final LibraryDatabase library;
  final UserDatabase user;

  Future<List<String>> evaluate(String ruleJson) async {
    final Map<String, dynamic> rule;
    try {
      rule = jsonDecode(ruleJson) as Map<String, dynamic>;
    } catch (_) {
      return [];
    }
    switch (rule['type']) {
      case 'most_played':
        return user.mostPlayedKeys(limit: (rule['limit'] as num?)?.toInt() ?? 50);
      case 'added_days':
        final days = (rule['days'] as num?)?.toInt() ?? 30;
        final since = DateTime.now().subtract(Duration(days: days));
        final rows = await (library.select(library.mediaItems)
              ..where((m) => m.addedAt.isBiggerOrEqualValue(since) & m.isMissing.equals(false))
              ..limit(500))
            .get();
        return compute(_copyMediaKeys, rows.map((r) => r.mediaKey).toList());
      case 'never_played':
        final played = await user.playedKeys();
        final rows = await (library.select(library.mediaItems)
              ..where((m) => m.isMissing.equals(false))
              ..limit(2000))
            .get();
        return compute(_filterUnplayedKeys, <List<String>>[rows.map((r) => r.mediaKey).toList(), played.toList()]);
      default:
        return [];
    }
  }
}

List<String> _copyMediaKeys(List<String> keys) => List<String>.unmodifiable(keys);

List<String> _filterUnplayedKeys(List<List<String>> input) {
  final all = input.isNotEmpty ? input.first : const <String>[];
  final played = input.length > 1 ? input[1].toSet() : <String>{};
  return all.where((key) => !played.contains(key)).take(500).toList();
}
