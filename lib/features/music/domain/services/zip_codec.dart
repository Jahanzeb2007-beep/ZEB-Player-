// =============================================================================
// ZEB Music Module — Pure-Dart ZIP Archive Codec (Zero external dependencies)
// Uses dart:io ZLibCodec (raw deflate) + standard IEEE 802.3 CRC32.
// =============================================================================

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class ZipEntryData {
  final String name;
  final Uint8List bytes;
  const ZipEntryData(this.name, this.bytes);
}

class PureZipCodec {
  static final List<int> _crcTable = _buildCrcTable();

  static List<int> _buildCrcTable() {
    final List<int> t = List<int>.filled(256, 0);
    for (int n = 0; n < 256; n++) {
      int c = n;
      for (int k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
      }
      t[n] = c;
    }
    return t;
  }

  static int crc32(Uint8List data) {
    int c = 0xFFFFFFFF;
    for (int i = 0; i < data.length; i++) {
      c = _crcTable[(c ^ data[i]) & 0xFF] ^ (c >>> 8);
    }
    return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  static Uint8List encode(List<ZipEntryData> entries) {
    final BytesBuilder out = BytesBuilder(copy: false);
    final BytesBuilder centralDir = BytesBuilder(copy: false);
    final ZLibCodec rawDeflate = ZLibCodec(raw: true, level: 6);

    for (final ZipEntryData entry in entries) {
      final Uint8List nameBytes = Uint8List.fromList(utf8.encode(entry.name));
      final int crc = crc32(entry.bytes);
      final Uint8List compressed = Uint8List.fromList(
        rawDeflate.encode(entry.bytes),
      );
      final bool useDeflate = compressed.length < entry.bytes.length;
      final Uint8List payload = useDeflate ? compressed : entry.bytes;
      final int method = useDeflate ? 8 : 0;

      final int localOffset = out.length;

      // Local file header (30 bytes + name)
      final ByteData lh = ByteData(30);
      lh.setUint32(0, 0x04034B50, Endian.little);
      lh.setUint16(4, 20, Endian.little); // version needed
      lh.setUint16(6, 0x0800, Endian.little); // UTF-8 filename flag
      lh.setUint16(8, method, Endian.little);
      lh.setUint16(10, 0, Endian.little);
      lh.setUint16(12, 0, Endian.little);
      lh.setUint32(14, crc, Endian.little);
      lh.setUint32(18, payload.length, Endian.little);
      lh.setUint32(22, entry.bytes.length, Endian.little);
      lh.setUint16(26, nameBytes.length, Endian.little);
      lh.setUint16(28, 0, Endian.little);

      out.add(lh.buffer.asUint8List());
      out.add(nameBytes);
      out.add(payload);

      // Central directory header (46 bytes + name)
      final ByteData ch = ByteData(46);
      ch.setUint32(0, 0x02014B50, Endian.little);
      ch.setUint16(4, 20, Endian.little);
      ch.setUint16(6, 20, Endian.little);
      ch.setUint16(8, 0x0800, Endian.little);
      ch.setUint16(10, method, Endian.little);
      ch.setUint16(12, 0, Endian.little);
      ch.setUint16(14, 0, Endian.little);
      ch.setUint32(16, crc, Endian.little);
      ch.setUint32(20, payload.length, Endian.little);
      ch.setUint32(24, entry.bytes.length, Endian.little);
      ch.setUint16(28, nameBytes.length, Endian.little);
      ch.setUint16(30, 0, Endian.little);
      ch.setUint16(32, 0, Endian.little);
      ch.setUint16(34, 0, Endian.little);
      ch.setUint16(36, 0, Endian.little);
      ch.setUint32(38, 0, Endian.little);
      ch.setUint32(42, localOffset, Endian.little);

      centralDir.add(ch.buffer.asUint8List());
      centralDir.add(nameBytes);
    }

    final int cdOffset = out.length;
    final Uint8List cdBytes = centralDir.toBytes();
    out.add(cdBytes);

    // End of Central Directory (22 bytes)
    final ByteData eocd = ByteData(22);
    eocd.setUint32(0, 0x06054B50, Endian.little);
    eocd.setUint16(4, 0, Endian.little);
    eocd.setUint16(6, 0, Endian.little);
    eocd.setUint16(8, entries.length, Endian.little);
    eocd.setUint16(10, entries.length, Endian.little);
    eocd.setUint32(12, cdBytes.length, Endian.little);
    eocd.setUint32(16, cdOffset, Endian.little);
    eocd.setUint16(20, 0, Endian.little);
    out.add(eocd.buffer.asUint8List());

    return out.toBytes();
  }

  static List<ZipEntryData> decode(Uint8List zipBytes) {
    final ByteData bd = ByteData.sublistView(zipBytes);
    int eocdPos = -1;
    for (
      int i = zipBytes.length - 22;
      i >= 0 && i >= zipBytes.length - 65557;
      i--
    ) {
      if (bd.getUint32(i, Endian.little) == 0x06054B50) {
        eocdPos = i;
        break;
      }
    }
    if (eocdPos < 0) {
      throw const FormatException('Invalid ZIP archive: EOCD header missing');
    }

    final int totalEntries = bd.getUint16(eocdPos + 10, Endian.little);
    int cursor = bd.getUint32(eocdPos + 16, Endian.little);
    final ZLibCodec rawInflate = ZLibCodec(raw: true);
    final List<ZipEntryData> out = <ZipEntryData>[];

    for (int idx = 0; idx < totalEntries; idx++) {
      if (bd.getUint32(cursor, Endian.little) != 0x02014B50) {
        throw const FormatException('Corrupt ZIP central directory');
      }
      final int method = bd.getUint16(cursor + 10, Endian.little);
      final int expectedCrc = bd.getUint32(cursor + 16, Endian.little);
      final int compSize = bd.getUint32(cursor + 20, Endian.little);
      final int nameLen = bd.getUint16(cursor + 28, Endian.little);
      final int extraLen = bd.getUint16(cursor + 30, Endian.little);
      final int commentLen = bd.getUint16(cursor + 32, Endian.little);
      final int localOffset = bd.getUint32(cursor + 42, Endian.little);

      final String name = utf8.decode(
        zipBytes.sublist(cursor + 46, cursor + 46 + nameLen),
        allowMalformed: true,
      );
      cursor += 46 + nameLen + extraLen + commentLen;

      final int lNameLen = bd.getUint16(localOffset + 26, Endian.little);
      final int lExtraLen = bd.getUint16(localOffset + 28, Endian.little);
      final int dataStart = localOffset + 30 + lNameLen + lExtraLen;
      final Uint8List rawPayload = zipBytes.sublist(
        dataStart,
        dataStart + compSize,
      );

      final Uint8List content = method == 0
          ? rawPayload
          : method == 8
          ? Uint8List.fromList(rawInflate.decode(rawPayload))
          : throw FormatException(
              'Unsupported ZIP compression method: $method',
            );

      if (crc32(content) != expectedCrc) {
        throw FormatException('Checksum mismatch for ZIP entry $name');
      }
      out.add(ZipEntryData(name, content));
    }

    return out;
  }
}
