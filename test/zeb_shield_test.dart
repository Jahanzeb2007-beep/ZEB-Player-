import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/security/zeb_shield.dart';

void main() {
  late Directory tmp;
  late Directory cache;
  late Directory docs;
  late Directory quarantine;

  void write(String path, List<int> bytes) {
    final File f = File(path)..createSync(recursive: true);
    f.writeAsBytesSync(bytes);
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('zeb_shield_test');
    cache = Directory('${tmp.path}/cache')..createSync();
    docs = Directory('${tmp.path}/docs')..createSync();
    quarantine = Directory('${tmp.path}/quarantine');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<List<String>> noSignals() async => <String>[];

  test('24 hour rule', () {
    final DateTime now = DateTime(2026, 12, 3, 12);
    expect(ZebShield.shouldRun(null, now), isTrue);
    expect(
      ZebShield.shouldRun(
        now.subtract(const Duration(hours: 23, minutes: 59)),
        now,
      ),
      isFalse,
    );
    expect(
      ZebShield.shouldRun(now.subtract(const Duration(hours: 24)), now),
      isTrue,
    );
    expect(
      ZebShield.shouldRun(now.subtract(const Duration(days: 3)), now),
      isTrue,
    );
  });

  test(
    'programs in the cache folder are quarantined, normal files are left alone',
    () async {
      write('${cache.path}/dropped.bin', <int>[
        0x7F,
        0x45,
        0x4C,
        0x46,
        2,
        1,
        1,
        0,
      ]); // ELF
      write('${cache.path}/x.tmp', <int>[
        0x64,
        0x65,
        0x78,
        0x0A,
        0x30,
        0x33,
        0x35,
        0,
      ]); // DEX
      write(
        '${cache.path}/run.dat',
        '#!/system/bin/sh\nrm -rf /\n'.codeUnits,
      ); // shell script
      write('${cache.path}/movie.mp4', <int>[
        0,
        0,
        0,
        0x18,
        0x66,
        0x74,
        0x79,
        0x70,
        0x6D,
        0x70,
        0x34,
        0x32,
      ]);
      write('${cache.path}/notes.txt', 'hello'.codeUnits);

      final ShieldReport r = await ZebShield.scan(
        roots: <ShieldRoot>[ShieldRoot(cache, quarantine: true)],
        quarantine: quarantine,
        signals: noSignals,
      );
      expect(r.findings.length, 3);
      expect(
        r.findings.every((ShieldFinding f) => f.action == 'quarantined'),
        isTrue,
      );
      expect(File('${cache.path}/movie.mp4').existsSync(), isTrue);
      expect(File('${cache.path}/notes.txt').existsSync(), isTrue);
      expect(File('${cache.path}/dropped.bin').existsSync(), isFalse);
      expect(quarantine.listSync().length, 3);
      expect(r.scanned, 5);
      expect(r.clean, isFalse);
    },
  );

  test(
    'documents folder: suspicious files are only reported, never moved',
    () async {
      write('${docs.path}/plugin/libsomething.so', <int>[
        0x7F,
        0x45,
        0x4C,
        0x46,
        2,
        1,
        1,
        0,
      ]);
      final ShieldReport r = await ZebShield.scan(
        roots: <ShieldRoot>[ShieldRoot(docs, quarantine: false)],
        quarantine: quarantine,
        signals: noSignals,
      );
      expect(r.findings.single.action, 'reported');
      expect(File('${docs.path}/plugin/libsomething.so').existsSync(), isTrue);
      expect(quarantine.existsSync(), isFalse);
    },
  );

  test(
    'vault and hidden folders are never entered, even if a file looks like a program',
    () async {
      write('${cache.path}/vault/blob1', <int>[
        0x7F,
        0x45,
        0x4C,
        0x46,
        0,
        0,
        0,
        0,
      ]);
      write('${cache.path}/.hidden/blob2', <int>[
        0x7F,
        0x45,
        0x4C,
        0x46,
        0,
        0,
        0,
        0,
      ]);
      write('${docs.path}/Vault_files/blob3.sh', '#!/bin/sh'.codeUnits);
      final ShieldReport r = await ZebShield.scan(
        roots: <ShieldRoot>[
          ShieldRoot(cache, quarantine: true),
          ShieldRoot(docs, quarantine: true),
        ],
        quarantine: quarantine,
        signals: noSignals,
      );
      expect(r.findings, isEmpty);
      expect(r.scanned, 0);
      expect(File('${cache.path}/vault/blob1').existsSync(), isTrue);
      expect(File('${cache.path}/.hidden/blob2').existsSync(), isTrue);
      expect(File('${docs.path}/Vault_files/blob3.sh').existsSync(), isTrue);
    },
  );

  test('empty or missing folders are fine', () async {
    final ShieldReport r = await ZebShield.scan(
      roots: <ShieldRoot>[
        ShieldRoot(Directory('${tmp.path}/nope'), quarantine: true),
        ShieldRoot(cache, quarantine: true),
      ],
      quarantine: quarantine,
      signals: noSignals,
    );
    expect(r.clean, isTrue);
    expect(r.scanned, 0);
  });

  test('report survives JSON', () {
    final ShieldReport a = ShieldReport(
      at: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      scanned: 7,
      findings: const <ShieldFinding>[
        ShieldFinding('/a/b', 'DEX (Android code)', 'quarantined'),
      ],
      signals: const <String>['rooted device'],
      limited: false,
    );
    final ShieldReport b = ShieldReport.fromJson(a.toJson());
    expect(b.scanned, 7);
    expect(b.findings.single.kind, 'DEX (Android code)');
    expect(b.signals.single, 'rooted device');
  });
}
