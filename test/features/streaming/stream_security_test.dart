import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/stream_security.dart';

/// The bad and good samples live in tool/security_samples.json, made by
/// tool/streaming_security.py, so the Python check and this test judge the SAME samples.
void main() {
  final Map<String, dynamic> s =
      jsonDecode(File('tool/security_samples.json').readAsStringSync())
          as Map<String, dynamic>;
  List<String> strings(String k) => (s[k] as List).cast<String>();
  Uint8List bytes(String hex) => Uint8List.fromList(<int>[
    for (int i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ]);
  final Uri base = Uri.parse(s['playlistBase'] as String);

  group('links', () {
    test('every bad catalogue link is blocked', () {
      for (final String u in strings('mustBlockStrict')) {
        expect(
          StreamSecurity.vetUrl(u, strict: true).allowed,
          isFalse,
          reason: u.length > 80 ? u.substring(0, 80) : u,
        );
      }
    });
    test('every bad link a person pastes is blocked too', () {
      for (final String u in strings('mustBlockStandard')) {
        expect(StreamSecurity.vetUrl(u).allowed, isFalse, reason: u);
      }
    });
    test('good catalogue links are allowed', () {
      for (final String u in strings('mustAllowStrict')) {
        final SecurityVerdict v = StreamSecurity.vetUrl(u, strict: true);
        expect(v.allowed, isTrue, reason: '$u -> ${v.reason}');
      }
    });
    test('a home server or a radio link still works for the person', () {
      for (final String u in strings('mustAllowStandard')) {
        final SecurityVerdict v = StreamSecurity.vetUrl(u);
        expect(v.allowed, isTrue, reason: '$u -> ${v.reason}');
      }
    });
  });

  group('redirects', () {
    test('https to http is refused', () {
      expect(
        StreamSecurity.vetRedirect(
          Uri.parse('https://a.example.com/x'),
          Uri.parse('http://b.example.com/x'),
        ).allowed,
        isFalse,
      );
    });
    test('https to https is fine, to a program is not', () {
      expect(
        StreamSecurity.vetRedirect(
          Uri.parse('https://a.example.com/x'),
          Uri.parse('https://b.example.com/x'),
        ).allowed,
        isTrue,
      );
      expect(
        StreamSecurity.vetRedirect(
          Uri.parse('https://a.example.com/x'),
          Uri.parse('https://b.example.com/u.apk'),
        ).allowed,
        isFalse,
      );
    });
    test(
      'a public site can never send you to the phone itself, a same-host redirect is fine',
      () {
        expect(
          StreamSecurity.vetRedirect(
            Uri.parse('http://a.example.com/x'),
            Uri.parse('http://127.0.0.1:8080/x'),
          ).allowed,
          isFalse,
        );
        expect(
          StreamSecurity.vetRedirect(
            Uri.parse('http://a.example.com/x'),
            Uri.parse('http://169.254.1.1/x'),
          ).allowed,
          isFalse,
        );
        expect(
          StreamSecurity.vetRedirect(
            Uri.parse('http://127.0.0.1:8080/a'),
            Uri.parse('http://127.0.0.1:8080/b'),
          ).allowed,
          isTrue,
        );
        expect(
          StreamSecurity.vetRedirect(
            Uri.parse('http://127.0.0.1:8080/a'),
            Uri.parse('http://127.0.0.1:8080/b'),
            strict: true,
          ).allowed,
          isFalse,
        );
      },
    );
  });

  group('downloaded bytes', () {
    test('programs, archives, scripts and web pages are refused', () {
      for (final dynamic b in s['badBodies'] as List) {
        final Map<String, dynamic> m = b as Map<String, dynamic>;
        expect(
          StreamSecurity.vetResponse(
            m['mime'] as String?,
            bytes(m['hex'] as String),
          ).allowed,
          isFalse,
          reason: '${m['mime']} ${m['hex']}',
        );
      }
    });
    test('real media is accepted', () {
      for (final dynamic b in s['goodBodies'] as List) {
        final Map<String, dynamic> m = b as Map<String, dynamic>;
        final SecurityVerdict v = StreamSecurity.vetResponse(
          m['mime'] as String?,
          bytes(m['hex'] as String),
        );
        expect(
          v.allowed,
          isTrue,
          reason: '${m['mime']} ${m['hex']} -> ${v.reason}',
        );
      }
    });
  });

  group('playlists', () {
    test('every bad playlist is refused', () {
      for (final String t in strings('badPlaylists')) {
        expect(
          StreamSecurity.vetPlaylist(t, base, strict: true).allowed,
          isFalse,
          reason: t.length > 60 ? t.substring(0, 60) : t,
        );
      }
    });
    test('good playlists pass', () {
      for (final String t in strings('goodPlaylists')) {
        final SecurityVerdict v = StreamSecurity.vetPlaylist(
          t,
          base,
          strict: true,
        );
        expect(
          v.allowed,
          isTrue,
          reason: '${t.substring(0, 40)} -> ${v.reason}',
        );
      }
    });
    test('one bad link among many refuses the whole playlist', () {
      const String t =
          '#EXTM3U\n#EXTINF:6,\na.ts\n#EXTINF:6,\nb.ts\n#EXTINF:6,\nhttps://example.com/x.apk\n';
      expect(
        StreamSecurity.vetPlaylist(t, base, strict: true).allowed,
        isFalse,
      );
    });
    test('a huge playlist is refused', () {
      final String t = '#EXTM3U\n${'#EXTINF:1,\na.ts\n' * 200000}';
      expect(
        StreamSecurity.vetPlaylist(t, base, strict: true).allowed,
        isFalse,
      );
    });
  });
}
