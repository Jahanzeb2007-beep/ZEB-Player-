import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/l10n/ui_strings.dart';
import 'package:zeb_player/features/owner_info/authorship_record.dart';

void main() {
  test('Authorship record decodes and passes its checksum', () {
    final rows = AuthorshipRecord.read();
    expect(rows, isNotNull);
    final map = {for (final r in rows!) r[0]: r[1]};
    expect(map['Application'], 'ZEB Player');
    expect(map['Owner / Developer'], 'Muhammad Jahanzeb');
    expect(map['CNIC (masked)'], contains('xxxx'));
  });

  test('New M3 texts exist in every translated language', () {
    final en = UiStrings(const Locale('en'));
    expect(en.hideVault, 'Hide in Vault');
    for (final code in UiStrings.translatedCodes) {
      if (code == 'en') continue;
      final t = UiStrings(Locale(code));
      expect(t.hideVault, isNot(en.hideVault), reason: code);
      expect(t.privacy, isNot(en.privacy), reason: code);
      expect(t.appLocked, isNot(en.appLocked), reason: code);
    }
  });
}
