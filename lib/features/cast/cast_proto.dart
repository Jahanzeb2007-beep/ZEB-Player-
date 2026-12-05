import 'dart:convert';
import 'dart:typed_data';

/// One Cast v2 message ("CastMessage" in Google's cast_channel.proto), string payloads only.
class CastMessage {
  const CastMessage({
    required this.source,
    required this.destination,
    required this.namespace,
    required this.payload,
  });
  final String source, destination, namespace, payload;
}

/// Minimal protobuf reader/writer for CastMessage, so no extra package is needed.
/// Wire format on the socket: 4-byte big-endian length, then the protobuf bytes.
class CastProto {
  static const maxFrame =
      1 << 20; // 1 MB: anything bigger is not a Cast message.

  static Uint8List encodeFrame(CastMessage m) {
    final body = encode(m);
    final out = BytesBuilder(copy: false);
    final len = ByteData(4)..setUint32(0, body.length, Endian.big);
    out.add(len.buffer.asUint8List());
    out.add(body);
    return out.toBytes();
  }

  static Uint8List encode(CastMessage m) {
    final b = BytesBuilder(copy: false);
    _varintField(b, 1, 0); // protocol_version = CASTV2_1_0
    _stringField(b, 2, m.source);
    _stringField(b, 3, m.destination);
    _stringField(b, 4, m.namespace);
    _varintField(b, 5, 0); // payload_type = STRING
    _stringField(b, 6, m.payload);
    return b.toBytes();
  }

  /// Returns null when the bytes are not a usable string message.
  static CastMessage? decode(Uint8List d) {
    String source = '', dest = '', ns = '', payload = '';
    var type = 0;
    var i = 0;
    try {
      while (i < d.length) {
        final tag = _readVarint(d, i);
        i = tag.$2;
        final field = tag.$1 >> 3, wire = tag.$1 & 7;
        if (wire == 0) {
          final v = _readVarint(d, i);
          i = v.$2;
          if (field == 5) type = v.$1;
        } else if (wire == 2) {
          final l = _readVarint(d, i);
          i = l.$2;
          final end = i + l.$1;
          if (l.$1 < 0 || end > d.length) return null;
          final bytes = Uint8List.sublistView(d, i, end);
          i = end;
          switch (field) {
            case 2:
              source = utf8.decode(bytes, allowMalformed: true);
            case 3:
              dest = utf8.decode(bytes, allowMalformed: true);
            case 4:
              ns = utf8.decode(bytes, allowMalformed: true);
            case 6:
              payload = utf8.decode(bytes, allowMalformed: true);
          }
        } else if (wire == 1) {
          i += 8;
        } else if (wire == 5) {
          i += 4;
        } else {
          return null;
        }
      }
    } on RangeError {
      return null;
    }
    if (type != 0)
      return null; // binary payloads are not used by the media channel
    return CastMessage(
      source: source,
      destination: dest,
      namespace: ns,
      payload: payload,
    );
  }

  static void _varintField(BytesBuilder b, int field, int value) {
    _varint(b, (field << 3) | 0);
    _varint(b, value);
  }

  static void _stringField(BytesBuilder b, int field, String s) {
    final bytes = utf8.encode(s);
    _varint(b, (field << 3) | 2);
    _varint(b, bytes.length);
    b.add(bytes);
  }

  static void _varint(BytesBuilder b, int v) {
    while (v > 0x7f) {
      b.addByte((v & 0x7f) | 0x80);
      v >>= 7;
    }
    b.addByte(v);
  }

  static (int, int) _readVarint(Uint8List d, int i) {
    var shift = 0, result = 0;
    while (true) {
      final byte = d[i++]; // RangeError on truncated data is caught by decode()
      result |= (byte & 0x7f) << shift;
      if (byte & 0x80 == 0) return (result, i);
      shift += 7;
      if (shift > 35) throw RangeError('varint too long');
    }
  }
}

/// Puts the TCP byte stream back into whole frames (a frame may arrive in pieces,
/// or several frames in one piece).
class CastFrameReader {
  Uint8List _data = Uint8List(0);

  List<Uint8List> add(Uint8List chunk) {
    if (_data.isEmpty) {
      _data = chunk;
    } else {
      final n = Uint8List(_data.length + chunk.length)
        ..setRange(0, _data.length, _data)
        ..setRange(_data.length, _data.length + chunk.length, chunk);
      _data = n;
    }
    final out = <Uint8List>[];
    var off = 0;
    while (_data.length - off >= 4) {
      final n = ByteData.sublistView(
        _data,
        off,
        off + 4,
      ).getUint32(0, Endian.big);
      if (n > CastProto.maxFrame) {
        _data = Uint8List(0);
        throw const FormatException('cast frame too large');
      }
      if (_data.length - off - 4 < n) break;
      out.add(Uint8List.sublistView(_data, off + 4, off + 4 + n));
      off += 4 + n;
    }
    _data = off == 0 ? _data : Uint8List.sublistView(_data, off);
    return out;
  }
}
