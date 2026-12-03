import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/security/zeb_firewall_rules.dart';

void main() {
  group('ZebFwRules address gate', () {
    test('every self-test sample gives the expected answer', () {
      for (final v in ZebFwRules.vectors) {
        final code = ZebFwRules.checkUrl(v.url, allowLan: v.allowLan);
        expect(code == FwCode.allowed, v.mustAllow, reason: v.url);
      }
    });

    test('specific reasons', () {
      expect(ZebFwRules.checkUrl('https://good.com@evil.com/x'), FwCode.userInfo);
      expect(ZebFwRules.checkUrl('http://169.254.169.254/'), FwCode.linkLocal);
      expect(ZebFwRules.checkUrl('http://127.0.0.1/', allowLan: true), FwCode.loopback);
      expect(ZebFwRules.checkUrl('http://192.168.1.2/'), FwCode.privateLan);
      expect(ZebFwRules.checkUrl('http://192.168.1.2/', allowLan: true), FwCode.allowed);
      expect(ZebFwRules.checkUrl('https://a.com:445/'), FwCode.dangerousPort);
      expect(ZebFwRules.checkUrl('https://a.com:99999/'), FwCode.badPort);
      expect(ZebFwRules.checkUrl('ftp://a.com/x'), FwCode.badScheme);
      expect(ZebFwRules.checkUrl(''), FwCode.badLength);
      expect(ZebFwRules.checkUrl('https://a.com/${'x' * 2100}'), FwCode.badLength);
    });
  });

  group('ZebFwRules file header scan', () {
    int scan(List<int> b) => ZebFwRules.scanBytes(Uint8List.fromList(b));

    test('programs and scripts are found', () {
      expect(scan(<int>[0x7f, 0x45, 0x4c, 0x46, 2, 1, 1]), 1);
      expect(scan(<int>[0x64, 0x65, 0x78, 0x0a, 0x30, 0x33, 0x35]), 2);
      expect(scan(<int>[0x50, 0x4b, 3, 4, 0]), 3);
      expect(scan('#!/bin/sh\necho hi'.codeUnits), 4);
      expect(scan(<int>[0x4d, 0x5a, 0x90, 0]), 5);
      expect(scan('  \n<!DOCTYPE html><html>'.codeUnits), 7);
    });

    test('normal media and playlists are clean', () {
      expect(scan(<int>[0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70, 0x6d, 0x70, 0x34, 0x32]), 0);
      expect(scan(<int>[0x1a, 0x45, 0xdf, 0xa3, 0x9f]), 0);
      expect(scan(<int>[0x49, 0x44, 0x33, 3, 0, 0]), 0);
      expect(scan('#EXTM3U\n#EXTINF:-1,Channel'.codeUnits), 0);
      expect(scan(<int>[]), 0);
    });
  });
}
