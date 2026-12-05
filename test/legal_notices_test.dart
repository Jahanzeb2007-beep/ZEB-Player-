import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/legal/third_party_notices.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'native library notices (FFmpeg, libVLC, libmpv, Media3) are registered',
    () async {
      LicenseRegistry.reset();
      registerNativeNotices();
      final List<LicenseEntry> entries = await LicenseRegistry.licenses
          .toList();
      final List<String> names = <String>[
        for (final LicenseEntry e in entries) ...e.packages,
      ];
      expect(names.any((String n) => n.startsWith('FFmpeg')), isTrue);
      expect(names, contains('libVLC (VideoLAN)'));
      expect(names.any((String n) => n.contains('libmpv')), isTrue);
      expect(names.any((String n) => n.contains('Media3')), isTrue);
      expect(names, contains('GNU LGPL 2.1'));
      expect(names, contains('GNU LGPL 3.0'));
      expect(names, contains('SQLCipher (Zetetic LLC)'));
    },
  );
}
