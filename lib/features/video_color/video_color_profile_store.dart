import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'video_color_settings.dart';
import '../../core/stability/ignored_error.dart';

/// Stores a separate color profile for each video URI on this device.
class VideoColorProfileStore {
  VideoColorProfileStore._();
  static const String _key = 'zeb_video_color_profiles_v1';

  static Future<Map<String, dynamic>> _read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return <String, dynamic>{};
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } on Object catch (caught) {
      ignoredError('video_color_profile_store._read', caught);
    }
    return <String, dynamic>{};
  }

  static Future<VideoColorSettings> load(String videoKey) async {
    final all = await _read();
    return VideoColorSettings.fromJson(all[videoKey]);
  }

  static Future<void> save(String videoKey, VideoColorSettings settings) async {
    final all = await _read();
    all[videoKey] = settings.toJson();
    // Keep storage bounded on devices with very large libraries.
    while (all.length > 200) {
      all.remove(all.keys.first);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(all));
  }

  static Future<void> clear(String videoKey) async {
    final all = await _read();
    all.remove(videoKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(all));
  }
}
