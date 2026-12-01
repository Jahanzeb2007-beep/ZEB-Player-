import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/core/stability/zeb_log.dart';
import 'package:zeb_player/features/owner_info/owner_gate.dart';
import 'package:zeb_player/features/owner_info/owner_gate_data.dart';

// Made by tool/make_owner_gate.py: password "test-pass-123", salt 0..15, 1000 iterations (test only).
const _parts = <String>['LoAfhfmEjwbOWD2d', 'ERCVA/EJYMZeiKf/', 'KvMFOhCTLeyNl9uO', 'WT9sB2gy9vtADWD5', '/A4Uj1//28DLSr5p'];
const _order = <int>[0, 2, 1, 3, 4];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('OwnerGateData', () {
    test('decodes a stored check', () {
      final c = OwnerGateData.decode(_parts, _order, 'zeb.g1:Kp3', '-wnx/e7Q', '#t9bR5');
      expect(c, isNotNull);
      expect(c!.iterations, 1000);
      expect(c.salt, Uint8List.fromList(List<int>.generate(16, (i) => i)));
      expect(c.hash.length, 32);
    });
    test('a damaged or empty record gives null', () {
      expect(OwnerGateData.decode(const [], const [], 'a', 'b', 'c'), isNull);
      final broken = [..._parts]..[1] = 'AAAAAAAAAAAAAAAA';
      expect(OwnerGateData.decode(broken, _order, 'zeb.g1:Kp3', '-wnx/e7Q', '#t9bR5'), isNull);
      expect(OwnerGateData.decode(_parts, _order, 'zeb.g1:Kp3', '-wnx/e7Q', 'wrong'), isNull);
    });
  });

  group('OwnerGate', () {
    final cfg = OwnerGateData.decode(_parts, _order, 'zeb.g1:Kp3', '-wnx/e7Q', '#t9bR5')!;
    test('right password passes, wrong ones do not', () async {
      expect(await OwnerGate.check(cfg, 'test-pass-123'), isTrue);
      expect(await OwnerGate.check(cfg, 'test-pass-124'), isFalse);
      expect(await OwnerGate.check(cfg, ''), isFalse);
    });
    test('door stays shut for everybody until it is configured', () async {
      // The committed owner_gate_data.dart is empty until tool/make_owner_gate.py is run.
      if (OwnerGateData.read() == null) {
        expect(await OwnerGate.verify('anything'), isFalse);
      }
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
