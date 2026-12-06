import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/share/share_models.dart';
import 'package:zeb_player/features/share/zsp_protocol.dart';

void main() {
  group('Crc32', () {
    test('matches the standard check values', () {
      expect(Crc32.of(Uint8List.fromList(utf8.encode('123456789'))),
          equals(0xCBF43926));
      expect(Crc32.of(Uint8List(0)), equals(0));
      expect(
          Crc32.of(Uint8List.fromList(
              utf8.encode('The quick brown fox jumps over the lazy dog'))),
          equals(0x414FA339));
    });

    test('fast path equals the byte-wise reference for every length and offset',
        () {
      int ref(Uint8List d, int s, int e) {
        int c = 0xFFFFFFFF;
        for (int i = s; i < e; i++) {
          c ^= d[i];
          for (int k = 0; k < 8; k++) {
            c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
          }
        }
        return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
      }

      final Uint8List d = Uint8List.fromList(
          List<int>.generate(300, (int i) => (i * 37 + 11) & 0xFF));
      for (int s = 0; s < 9; s++) {
        for (int e = s; e < 70; e++) {
          expect(Crc32.of(d, s, e), equals(ref(d, s, e)),
              reason: 'start $s end $e');
        }
      }
      expect(Crc32.of(d), equals(ref(d, 0, d.length)));
    });
  });

  group('ZspAuth', () {
    test('both sides derive the same proofs only when the PIN matches', () {
      final Uint8List k1 = ZspAuth.pinKey('123456');
      final Uint8List k2 = ZspAuth.pinKey('123456');
      final Uint8List bad = ZspAuth.pinKey('123457');
      final Uint8List nc = ZspAuth.nonce(), ns = ZspAuth.nonce();
      expect(
          ZspAuth.same(ZspAuth.clientProof(k1, nc, ns, 'a', 'b'),
              ZspAuth.clientProof(k2, nc, ns, 'a', 'b')),
          isTrue);
      expect(
          ZspAuth.same(ZspAuth.clientProof(k1, nc, ns, 'a', 'b'),
              ZspAuth.clientProof(bad, nc, ns, 'a', 'b')),
          isFalse);
      // A client proof can never be replayed as a server proof.
      expect(
          ZspAuth.same(ZspAuth.clientProof(k1, nc, ns, 'a', 'b'),
              ZspAuth.serverProof(k1, nc, ns, 'a', 'b')),
          isFalse);
      // A different nonce gives a different proof (no replay).
      expect(
          ZspAuth.same(ZspAuth.clientProof(k1, nc, ns, 'a', 'b'),
              ZspAuth.clientProof(k1, ZspAuth.nonce(), ns, 'a', 'b')),
          isFalse);
    });

    test('PIN is six digits', () {
      for (int i = 0; i < 200; i++) {
        final String p = ZspAuth.newPin();
        expect(p.length, equals(6));
        expect(int.parse(p) >= 100000, isTrue);
      }
    });
  });

  group('ZspNames', () {
    test('removes paths and dangerous characters', () {
      expect(ZspNames.safe('../../etc/passwd'), equals('passwd'));
      expect(ZspNames.safe(r'..\..\evil.exe'), equals('evil.exe'));
      expect(ZspNames.safe('/sdcard/Movies/a.mp4'), equals('a.mp4'));
      expect(ZspNames.safe('.hidden'), equals('hidden'));
      expect(
          ZspNames.safe('a<b>c:d"e|f?g*h.mp4'), equals('a_b_c_d_e_f_g_h.mp4'));
      expect(ZspNames.safe(''), equals('file'));
      expect(ZspNames.safe('...'), equals('file'));
      expect(ZspNames.safe('\u0000x\u0007.mkv'), equals('_x_.mkv'));
    });

    test('long names are shortened but keep the extension', () {
      final String n = ZspNames.safe('${'x' * 400}.mp4');
      expect(utf8.encode(n).length <= 180, isTrue);
      expect(n.endsWith('.mp4'), isTrue);
      final String u =
          ZspNames.safe('${'\u0935\u093F\u0921\u093F\u092F\u094B' * 40}.mkv');
      expect(utf8.encode(u).length <= 180, isTrue);
      expect(u.endsWith('.mkv'), isTrue);
    });

    test('numbered keeps the extension', () {
      expect(ZspNames.numbered('movie.mp4', 2), equals('movie (2).mp4'));
      expect(ZspNames.numbered('movie', 1), equals('movie (1)'));
    });
  });

  group('ChunkMap and ShareFile', () {
    test('tracks chunks and clears stray bits', () {
      final ChunkMap m = ChunkMap(10);
      expect(m.complete, isFalse);
      m.set(0);
      m.set(9);
      m.set(9);
      expect(m.have, equals(2));
      expect(m.missing().length, equals(8));
      for (int i = 0; i < 10; i++) {
        m.set(i);
      }
      expect(m.complete, isTrue);
      final ChunkMap back =
          ChunkMap.fromBytes(10, Uint8List.fromList(<int>[0xFF, 0xFF]));
      expect(back.have, equals(10));
    });

    test('chunk arithmetic', () {
      const int c = 1024 * 1024;
      const ShareFile f = ShareFile(id: 0, name: 'a', size: 2 * c + 5);
      expect(f.chunkCount(c), equals(3));
      expect(f.chunkLength(0, c), equals(c));
      expect(f.chunkLength(2, c), equals(5));
      expect(
          const ShareFile(id: 1, name: 'z', size: 0).chunkCount(c), equals(0));
      expect(
          const ShareFile(id: 1, name: 'z', size: c).chunkCount(c), equals(1));
    });

    test('hostile file entries are rejected', () {
      expect(
          () => ShareFile.fromJson(
              <String, dynamic>{'id': -1, 'name': 'a', 'size': 1}),
          throwsA(isA<ShareException>()));
      expect(
          () => ShareFile.fromJson(
              <String, dynamic>{'id': 1, 'name': 'a', 'size': -5}),
          throwsA(isA<ShareException>()));
      expect(
          () => ShareFile.fromJson(
              <String, dynamic>{'id': 1, 'name': 5, 'size': 5}),
          throwsA(isA<ShareException>()));
      expect(
          ShareFile.fromJson(
              <String, dynamic>{'id': 1, 'name': '../x.mp4', 'size': 5}).name,
          equals('x.mp4'));
    });
  });
}
