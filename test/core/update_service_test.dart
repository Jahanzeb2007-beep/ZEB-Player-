import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/update/update_service.dart';
import 'package:zeb_player/core/update/update_ui.dart';

/// lib/core/update: the version.json reader (the only place a wrong file could send a user to a bad link)
/// and the "is there a newer build" rule. No network is used.
void main() {
  final String hash = 'a' * 64;
  Map<String, Object?> good({
    Object? notes = 'Faster start',
  }) => <String, Object?>{
    'versionName': '2.6.0',
    'buildNumber': 26,
    'apkUrl':
        '${kZebUpdateAllowedPrefix}zeb-player-info/releases/download/v2.6.0/zeb.apk',
    'sha256': hash,
    'notes': notes,
    'sizeBytes': 52428800,
  };

  group('ZebUpdateInfo.tryParse', () {
    test('reads a good version.json', () {
      final ZebUpdateInfo? i = ZebUpdateInfo.tryParse(good());
      expect(i, isNotNull);
      expect(i!.versionName, '2.6.0');
      expect(i.buildNumber, 26);
      expect(i.sha256, hash);
      expect(i.sizeBytes, 52428800);
      expect(i.notes, 'Faster start');
    });

    test('a list of notes becomes bullet lines', () {
      final ZebUpdateInfo? i = ZebUpdateInfo.tryParse(
        good(notes: <String>['one', 'two']),
      );
      expect(i!.notes, '• one\n• two');
    });

    test('the hash is lower-cased and numbers may arrive as text', () {
      final Map<String, Object?> m = good()
        ..['sha256'] = 'A' * 64
        ..['buildNumber'] = '27';
      final ZebUpdateInfo? i = ZebUpdateInfo.tryParse(m);
      expect(i!.sha256, hash);
      expect(i.buildNumber, 27);
    });

    test('an APK link outside the allowed account is refused', () {
      final Map<String, Object?> m = good()
        ..['apkUrl'] = 'https://evil.example.com/zeb.apk';
      expect(ZebUpdateInfo.tryParse(m), isNull);
    });

    test('a bad hash, missing name or build 0 is refused', () {
      expect(ZebUpdateInfo.tryParse(good()..['sha256'] = 'abc'), isNull);
      expect(ZebUpdateInfo.tryParse(good()..['versionName'] = ' '), isNull);
      expect(ZebUpdateInfo.tryParse(good()..['buildNumber'] = 0), isNull);
      expect(ZebUpdateInfo.tryParse(good()..['apkUrl'] = ''), isNull);
    });

    test('anything that is not a JSON object is refused', () {
      expect(ZebUpdateInfo.tryParse(null), isNull);
      expect(ZebUpdateInfo.tryParse('text'), isNull);
      expect(ZebUpdateInfo.tryParse(<int>[1, 2]), isNull);
    });
  });

  group('ZebUpdateService.hasUpdate', () {
    final ZebUpdateService s = ZebUpdateService.instance;
    tearDown(() {
      s.info = null;
      s.installedBuild = 0;
    });

    test(
      'true only when the published build is newer than the installed one',
      () {
        s.info = ZebUpdateInfo.tryParse(good());
        s.installedBuild = 25;
        expect(s.hasUpdate, isTrue);
        s.installedBuild = 26;
        expect(s.hasUpdate, isFalse);
        s.installedBuild = 30;
        expect(s.hasUpdate, isFalse);
      },
    );

    test('false when nothing was found', () {
      s.info = null;
      s.installedBuild = 1;
      expect(s.hasUpdate, isFalse);
    });

    test('starts idle and the Play build switch is off by default', () {
      expect(s.state, ZebUpdateState.idle);
      expect(kZebStoreBuild, isFalse);
      expect(kZebUpdateManifestUrl.startsWith(kZebUpdateAllowedPrefix), isTrue);
    });
  });

  test('the update panel widget can be created', () {
    expect(const ZebUpdatePanel(), isA<StatelessWidget>());
  });
}
