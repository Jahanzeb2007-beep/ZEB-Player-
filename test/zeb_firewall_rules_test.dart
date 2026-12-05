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
      expect(
        ZebFwRules.checkUrl('https://good.com@evil.com/x'),
        FwCode.userInfo,
      );
      expect(ZebFwRules.checkUrl('http://169.254.169.254/'), FwCode.linkLocal);
      expect(
        ZebFwRules.checkUrl('http://127.0.0.1/', allowLan: true),
        FwCode.loopback,
      );
      expect(ZebFwRules.checkUrl('http://192.168.1.2/'), FwCode.privateLan);
      expect(
        ZebFwRules.checkUrl('http://192.168.1.2/', allowLan: true),
        FwCode.allowed,
      );
      expect(ZebFwRules.checkUrl('https://a.com:445/'), FwCode.dangerousPort);
      expect(ZebFwRules.checkUrl('https://a.com:99999/'), FwCode.badPort);
      expect(ZebFwRules.checkUrl('ftp://a.com/x'), FwCode.badScheme);
      expect(ZebFwRules.checkUrl(''), FwCode.badLength);
      expect(
        ZebFwRules.checkUrl('https://a.com/${'x' * 8300}'),
        FwCode.badLength,
      );
    });
  });

  group('ZebFwRules V6 - normal links must pass, real tricks must not', () {
    int c(String u, {bool lan = false}) =>
        ZebFwRules.checkUrl(u, allowLan: lan);

    test('links that used to break now pass', () {
      expect(c('https://example.com/my video.mp4'), FwCode.allowed);
      expect(c('rtsp://admin:pass@cam.example.com/stream'), FwCode.allowed);
      expect(c('http://user:p%40ss@example.com/live'), FwCode.allowed);
      expect(c('rtmpe://live.example.com/app/key'), FwCode.allowed);
      expect(
        c('https://cdn.example.com/a.m3u8?token=${'t' * 3000}'),
        FwCode.allowed,
      );
      expect(
        c('rtsp://admin:12345@192.168.1.10:554/s', lan: true),
        FwCode.allowed,
      );
    });

    test('the real host after the login part is still checked', () {
      expect(c('rtsp://admin:12345@192.168.1.10:554/s'), FwCode.privateLan);
      expect(c('http://user:pw@127.0.0.1/', lan: true), FwCode.loopback);
    });

    test('fake hosts and hidden addresses are blocked', () {
      expect(c('https://good.com:443@evil.com/x'), FwCode.userInfo);
      expect(c('https://a@b@evil.com/'), FwCode.userInfo);
      expect(c('http://127%2e0%2e0%2e1/'), FwCode.badHost);
      expect(c('https://a.com x/y'), FwCode.badChars);
      expect(c('http://[64:ff9b::7f00:1]/'), FwCode.loopback);
      expect(c('http://[2002:7f00:1::]/'), FwCode.loopback);
      expect(c('http://127.0.0.1.nip.io/'), FwCode.loopback);
      expect(c('http://localtest.me/'), FwCode.loopback);
      expect(c('https://a.com:6379/'), FwCode.dangerousPort);
      expect(c('http://[64:ff9b::808:808]/'), FwCode.allowed);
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
      expect(
        scan(<int>[
          0,
          0,
          0,
          0x18,
          0x66,
          0x74,
          0x79,
          0x70,
          0x6d,
          0x70,
          0x34,
          0x32,
        ]),
        0,
      );
      expect(scan(<int>[0x1a, 0x45, 0xdf, 0xa3, 0x9f]), 0);
      expect(scan(<int>[0x49, 0x44, 0x33, 3, 0, 0]), 0);
      expect(scan('#EXTM3U\n#EXTINF:-1,Channel'.codeUnits), 0);
      expect(scan(<int>[]), 0);
    });
  });
}
