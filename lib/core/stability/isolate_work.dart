import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../features/player/subtitles.dart';

/// Runs subtitle parsing away from the UI isolate. Malformed input returns empty.
Future<List<Cue>> parseSubtitlesOffThread(String raw) =>
    compute(parseSubtitles, raw);

/// For large local JSON payloads; malformed JSON returns null rather than throwing.
Future<Object?> decodeJsonOffThread(String raw) => compute(_decodeJson, raw);

Object? _decodeJson(String raw) {
  try {
    return jsonDecode(raw);
  } catch (_) {
    return null;
  }
}
