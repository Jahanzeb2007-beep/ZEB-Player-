import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum VideoDebandingQuality { performance, balanced, detail }

/// Live mpv deband filter settings. Disabled by default.
class VideoDebandingSettings {
  const VideoDebandingSettings({
    this.enabled = false,
    this.strength = 45,
    this.quality = VideoDebandingQuality.balanced,
  });

  static const String _storageKey = 'zeb_video_debanding_v1';

  final bool enabled;
  /// Strength is mapped to mpv's deband range and threshold values.
  final double strength;
  final VideoDebandingQuality quality;

  VideoDebandingSettings copyWith({
    bool? enabled,
    double? strength,
    VideoDebandingQuality? quality,
  }) => VideoDebandingSettings(
        enabled: enabled ?? this.enabled,
        strength: strength ?? this.strength,
        quality: quality ?? this.quality,
      );

  /// mpv's native deband video filter. A larger range/threshold removes
  /// stronger gradient bands but can soften fine texture.
  String get mpvFilter {
    final level = strength.clamp(0.0, 100.0) / 100.0;
    final range = (8.0 + 24.0 * level).round();
    final threshold = 0.01 + 0.04 * level;
    final iterations = switch (quality) {
      VideoDebandingQuality.performance => 1,
      VideoDebandingQuality.balanced => 2,
      VideoDebandingQuality.detail => 4,
    };
    return 'deband=range=$range:threshold=${threshold.toStringAsFixed(3)}:iterations=$iterations:blur=no';
  }

  Map<String, Object> toJson() => {
        'enabled': enabled,
        'strength': strength,
        'quality': quality.name,
      };

  static Future<VideoDebandingSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return const VideoDebandingSettings();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const VideoDebandingSettings();
      final qualityName = decoded['quality'] as String?;
      final quality = VideoDebandingQuality.values.firstWhere(
        (item) => item.name == qualityName,
        orElse: () => VideoDebandingQuality.balanced,
      );
      return VideoDebandingSettings(
        enabled: decoded['enabled'] == true,
        strength: ((decoded['strength'] as num?)?.toDouble() ?? 45.0)
            .clamp(0.0, 100.0)
            .toDouble(),
        quality: quality,
      );
    } on Object catch (_) {
      return const VideoDebandingSettings();
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(toJson()));
  }
}
