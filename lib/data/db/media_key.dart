import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Content-based identity for a media file, so history, resume positions and profiles
/// survive renames and moves.
///
/// key = "<size>:<sha1 of the first 1 MB + last 1 MB>"
/// Files that cannot be read directly (some content:// URIs) fall back to
/// "p:<size>:<path-or-uri>", which still works but does not survive a move.
class MediaKey {
  MediaKey._();

  static const _chunk = 1024 * 1024;

  /// Pure helper used by tests: builds the key from already-read bytes.
  static String fromParts(int size, List<int> head, List<int> tail) {
    final digest = sha1.convert(
      [...head, ...tail],
    ); // zeb-ignore: file-identity key, not security; changing it would orphan saved positions
    return '$size:${digest.toString()}';
  }

  static String fallback(String pathOrUri, int size) => 'p:$size:$pathOrUri';

  /// Reads at most 2 MB of the file. Never throws.
  static Future<String> forFile(String pathOrUri, {int? knownSize}) async {
    try {
      if (pathOrUri.startsWith('content://')) {
        return fallback(pathOrUri, knownSize ?? 0);
      }
      final f = File(pathOrUri);
      final raf = await f.open();
      try {
        final size = await raf.length();
        final head = await raf.read(size < _chunk ? size : _chunk);
        Uint8List tail = Uint8List(0);
        if (size > _chunk) {
          final tailStart = size - _chunk;
          await raf.setPosition(tailStart < _chunk ? _chunk : tailStart);
          tail = await raf.read(_chunk);
        }
        return fromParts(size, head, tail);
      } finally {
        await raf.close();
      }
    } on Object catch (_) {
      return fallback(pathOrUri, knownSize ?? 0);
    }
  }
}
