import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/core/stability/zeb_log.dart';
import 'package:zeb_player/features/owner_info/authorship_record.dart';
import 'package:zeb_player/features/owner_info/owner_info_config.dart';

/// OWNER INFO IS LOCKED. These values are the permanent default. If anyone edits the authorship
/// record or the copyright line, this test fails and the GitHub build stops, and the app itself
/// shows "could not be verified" instead of the changed text. Do not "fix" this test by editing
/// the numbers: restore the record instead.
const _lockedSeal =
    '6cdc533706395533321e5c1df6382ad13c4d4a1bd82b1ad9d1a02c290a6fde67';
const _lockedCopyright = '© 2026 Muhammad Jahanzeb. All rights reserved.';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Owner Info lock', () {
    test('the copyright line is unchanged', () {
      expect(kOwnerCopyrightLine, _lockedCopyright);
    });

    test('the seal in the code is unchanged', () {
      expect(AuthorshipRecord.seal, _lockedSeal);
    });

    test('the record decodes and matches its seal', () {
      final rows = AuthorshipRecord.read();
      expect(rows, isNotNull);
      expect(
        sha256
            .convert(utf8.encode(AuthorshipRecord.canonical(rows!)))
            .toString(),
        _lockedSeal,
      );
      final labels = [for (final r in rows) r.first];
      expect(labels, containsAll(<String>['Application', 'Owner / Developer']));
    });
  });

  group('ZebLog', () {
    test('keeps newest first, strips separators, caps the size', () async {
      await ZebLog.add('engine-fail', engine: 'mpv', detail: 'a|b\nc');
      final l = await ZebLog.lines();
      expect(l.length, 1);
      expect(l.first, contains('engine-fail  mpv  a/b c'));
      for (var i = 0; i < ZebLog.maxEntries + 20; i++) {
        await ZebLog.add('t$i');
      }
      final all = await ZebLog.lines();
      expect(all.length, ZebLog.maxEntries);
      expect(all.first, contains('t${ZebLog.maxEntries + 19}'));
      await ZebLog.clear();
      expect(await ZebLog.lines(), isEmpty);
    });
  });
}
