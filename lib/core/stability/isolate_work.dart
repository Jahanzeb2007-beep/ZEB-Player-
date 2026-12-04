import 'dart:convert';
import 'package:flutter/foundation.dart';

/// For large local JSON payloads; malformed JSON returns null rather than throwing.
Future<Object?> decodeJsonOffThread(String raw) => compute(_decodeJson, raw);

Object? _decodeJson(String raw) {
  try {
    return jsonDecode(raw);
  } on Object catch (_) {
    return null;
  }
}
