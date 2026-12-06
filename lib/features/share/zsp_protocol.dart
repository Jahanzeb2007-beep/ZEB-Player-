// ZEB Share Protocol (ZSP v1) - the wire format of ZEB Share.
//
// Pure Dart (no Flutter import) so the whole protocol can be unit-tested on any computer.
//
// Layout (all integers big-endian):
//   connection start (client -> server):  "ZSP1" | role(1) | u32 jsonLength | json
//   role 1 = control connection (JSON messages, both directions, u32 length prefix each)
//   role 2 = data connection    (frames: 16-byte header + payload, client -> server only)
//   frame header: u32 fileId | u32 chunkIndex | u32 payloadLength | u32 crc32(payload)
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class Zsp {
  Zsp._();
  static const int version = 1;
  static const List<int> magic = <int>[0x5A, 0x53, 0x50, 0x31]; // "ZSP1"
  static const int roleControl = 1;
  static const int roleData = 2;
  static const int frameHeader = 16;

  /// Size of one transfer chunk. 1 MiB keeps per-chunk overhead tiny and still lets a damaged
  /// chunk be re-sent cheaply.
  static const int defaultChunk = 1024 * 1024;
  static const int minChunk = 16 * 1024;
  static const int maxChunk = 8 * 1024 * 1024;

  /// Parallel TCP connections used for file data. Several streams fill a Wi-Fi link better than one.
  static const int defaultStreams = 4;
  static const int maxStreams = 8;

  static const int port = 41727;
  static const int discoveryPort = 41728;

  /// Largest JSON message accepted (an offer with tens of thousands of files still fits).
  static const int maxJson = 8 * 1024 * 1024;
  static const int maxFiles = 20000;
}

/// Any protocol / transfer failure the UI can show. [code] is stable and machine readable.
class ShareException implements Exception {
  const ShareException(this.code, [this.message = '']);

  /// auth, rejected, busy, locked, network, cancelled, protocol, io, space, timeout
  final String code;
  final String message;

  bool get retryable => code == 'network' || code == 'timeout';

  @override
  String toString() =>
      'ShareException($code${message.isEmpty ? '' : ': $message'})';
}

class ZspEof implements Exception {
  const ZspEof();
  @override
  String toString() => 'ZspEof';
}

/// CRC-32 (IEEE, same as zlib) using slicing-by-8: roughly 4-6x faster than the byte-wise loop.
class Crc32 {
  Crc32._();

  static final List<Uint32List> _t = _build();

  static List<Uint32List> _build() {
    final List<Uint32List> t =
        List<Uint32List>.generate(8, (_) => Uint32List(256));
    for (int i = 0; i < 256; i++) {
      int c = i;
      for (int k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
      }
      t[0][i] = c;
    }
    for (int i = 0; i < 256; i++) {
      int c = t[0][i];
      for (int k = 1; k < 8; k++) {
        c = t[0][c & 0xFF] ^ (c >> 8);
        t[k][i] = c;
      }
    }
    return t;
  }

  static int of(Uint8List d, [int start = 0, int? end]) {
    final int stop = end ?? d.length;
    final Uint32List t0 = _t[0], t1 = _t[1], t2 = _t[2], t3 = _t[3];
    final Uint32List t4 = _t[4], t5 = _t[5], t6 = _t[6], t7 = _t[7];
    int crc = 0xFFFFFFFF;
    int i = start;
    final int fast = stop - ((stop - start) & 7);
    while (i < fast) {
      final int lo =
          crc ^ (d[i] | (d[i + 1] << 8) | (d[i + 2] << 16) | (d[i + 3] << 24));
      crc = t7[lo & 0xFF] ^
          t6[(lo >> 8) & 0xFF] ^
          t5[(lo >> 16) & 0xFF] ^
          t4[(lo >> 24) & 0xFF] ^
          t3[d[i + 4]] ^
          t2[d[i + 5]] ^
          t1[d[i + 6]] ^
          t0[d[i + 7]];
      i += 8;
    }
    while (i < stop) {
      crc = t0[(crc ^ d[i]) & 0xFF] ^ (crc >> 8);
      i++;
    }
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }
}

/// Reads exact byte counts from a socket stream with natural back-pressure
/// (the socket is only read when the caller asks for more).
class ZspReader {
  ZspReader(Stream<List<int>> stream) : _it = StreamIterator<List<int>>(stream);

  final StreamIterator<List<int>> _it;
  List<int>? _cur;
  int _pos = 0;

  Future<void> readInto(Uint8List dst, int offset, int n) async {
    int got = 0;
    while (got < n) {
      final List<int>? cur = _cur;
      if (cur == null || _pos >= cur.length) {
        if (!await _it.moveNext()) throw const ZspEof();
        _cur = _it.current;
        _pos = 0;
        continue;
      }
      final int take = min(n - got, cur.length - _pos);
      dst.setRange(offset + got, offset + got + take, cur, _pos);
      _pos += take;
      got += take;
    }
  }

  Future<Uint8List> readExact(int n) async {
    final Uint8List out = Uint8List(n);
    await readInto(out, 0, n);
    return out;
  }

  Future<int> readU8() async => (await readExact(1))[0];

  Future<int> readU32() async {
    final Uint8List b = await readExact(4);
    return (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3];
  }

  /// Reads one length-prefixed JSON object.
  Future<Map<String, dynamic>> readJson() async {
    final int len = await readU32();
    if (len <= 0 || len > Zsp.maxJson) {
      throw const ShareException('protocol', 'bad message length');
    }
    final Uint8List body = await readExact(len);
    final Object? v;
    try {
      v = jsonDecode(utf8.decode(body));
    } on FormatException {
      throw const ShareException('protocol', 'bad json');
    }
    if (v is! Map<String, dynamic>) {
      throw const ShareException('protocol', 'json is not an object');
    }
    return v;
  }

  Future<void> close() async {
    try {
      await _it.cancel();
    } on Object {
      // Already closed.
    }
  }
}

/// Builds one control message as a single buffer (so one `socket.add` can never interleave).
Uint8List zspJson(Map<String, Object?> m) {
  final Uint8List body = Uint8List.fromList(utf8.encode(jsonEncode(m)));
  final Uint8List out = Uint8List(4 + body.length);
  out[0] = body.length >> 24;
  out[1] = (body.length >> 16) & 0xFF;
  out[2] = (body.length >> 8) & 0xFF;
  out[3] = body.length & 0xFF;
  out.setRange(4, out.length, body);
  return out;
}

/// The opening bytes of every connection: magic + role + hello JSON.
Uint8List zspHello(int role, Map<String, Object?> hello) {
  final Uint8List j = zspJson(hello);
  final Uint8List out = Uint8List(5 + j.length);
  out.setRange(0, 4, Zsp.magic);
  out[4] = role;
  out.setRange(5, out.length, j);
  return out;
}

void putU32(Uint8List b, int o, int v) {
  b[o] = (v >> 24) & 0xFF;
  b[o + 1] = (v >> 16) & 0xFF;
  b[o + 2] = (v >> 8) & 0xFF;
  b[o + 3] = v & 0xFF;
}

int getU32(Uint8List b, int o) =>
    (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

/// PIN based mutual authentication. The PIN itself never travels; only HMACs of fresh nonces.
class ZspAuth {
  ZspAuth._();

  static String newPin([Random? rng]) {
    final Random r = rng ?? Random.secure();
    return (100000 + r.nextInt(900000)).toString();
  }

  static Uint8List nonce([Random? rng]) {
    final Random r = rng ?? Random.secure();
    return Uint8List.fromList(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static Uint8List pinKey(String pin) => Uint8List.fromList(
      sha256.convert(utf8.encode('zeb-share-v1|pin|${pin.trim()}')).bytes);

  static Uint8List _mac(Uint8List key, String tag, List<List<int>> parts) {
    final List<int> msg = <int>[...utf8.encode(tag)];
    for (final List<int> p in parts) {
      msg
        ..addAll(<int>[(p.length >> 8) & 0xFF, p.length & 0xFF])
        ..addAll(p);
    }
    return Uint8List.fromList(Hmac(sha256, key).convert(msg).bytes);
  }

  static Uint8List clientProof(Uint8List key, Uint8List nc, Uint8List ns,
          String clientId, String serverId) =>
      _mac(key, 'C',
          <List<int>>[nc, ns, utf8.encode(clientId), utf8.encode(serverId)]);

  static Uint8List serverProof(Uint8List key, Uint8List nc, Uint8List ns,
          String clientId, String serverId) =>
      _mac(key, 'S',
          <List<int>>[nc, ns, utf8.encode(clientId), utf8.encode(serverId)]);

  static Uint8List sessionKey(Uint8List key, Uint8List nc, Uint8List ns) =>
      _mac(key, 'K', <List<int>>[nc, ns]);

  static Uint8List dataProof(Uint8List sessionKey, String sid, int idx) =>
      _mac(sessionKey, 'D', <List<int>>[
        utf8.encode(sid),
        <int>[idx & 0xFF]
      ]);

  static bool same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int d = 0;
    for (int i = 0; i < a.length; i++) {
      d |= a[i] ^ b[i];
    }
    return d == 0;
  }

  static String b64(List<int> b) => base64Encode(b);
  static Uint8List unb64(Object? s) {
    try {
      return Uint8List.fromList(base64Decode(s as String));
    } on Object {
      throw const ShareException('protocol', 'bad base64');
    }
  }
}

/// Makes any received name safe to use as a file name on this phone.
class ZspNames {
  ZspNames._();

  static String safe(String raw) {
    String n = raw.replaceAll('\\', '/');
    final int slash = n.lastIndexOf('/');
    if (slash >= 0) n = n.substring(slash + 1);
    n = n.replaceAll(RegExp(r'[\u0000-\u001F\u007F<>:"|?*]'), '_').trim();
    while (n.startsWith('.')) {
      n = n.substring(1);
    }
    while (n.endsWith('.') || n.endsWith(' ')) {
      n = n.substring(0, n.length - 1);
    }
    if (n.isEmpty) n = 'file';
    // Keep the extension when shortening (255 bytes is the usual file-system limit).
    while (utf8.encode(n).length > 180) {
      final int dot = n.lastIndexOf('.');
      if (dot > 8 && n.length - dot <= 10) {
        n = n.substring(0, dot - 1) + n.substring(dot);
      } else {
        n = n.substring(0, n.length - 1);
      }
    }
    return n;
  }

  /// "movie.mp4" -> "movie (1).mp4"
  static String numbered(String name, int n) {
    final int dot = name.lastIndexOf('.');
    if (dot <= 0) return '$name ($n)';
    return '${name.substring(0, dot)} ($n)${name.substring(dot)}';
  }
}
