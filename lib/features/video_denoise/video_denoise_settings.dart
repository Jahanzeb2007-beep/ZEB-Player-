import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum VideoDenoiseQuality { performance, balanced, detail }

/// Live FFmpeg hqdn3d noise reduction settings. Disabled by default.
class VideoDenoiseSettings {
  const VideoDenoiseSettings({
    this.enabled = false,
    this.strength = 45,
    this.quality = VideoDenoiseQuality.balanced,
  });

  static const String _storageKey = 'zeb_video_denoise_v1';
  final bool enabled;
  final double strength;
  final VideoDenoiseQuality quality;

  VideoDenoiseSettings copyWith({
    bool? enabled,
    double? strength,
    VideoDenoiseQuality? quality,
  }) =>
      VideoDenoiseSettings(
        enabled: enabled ?? this.enabled,
        strength: strength ?? this.strength,
        quality: quality ?? this.quality,
      );

  /// FFmpeg hqdn3d parameters: luma/chroma spatial and temporal strengths.
  /// Conservative limits help avoid excessive loss of fine texture.
  String get mpvFilter {
    final level = (strength.clamp(0.0, 100.0) / 100.0) *
        switch (quality) {
          VideoDenoiseQuality.performance => 0.75,
          VideoDenoiseQuality.balanced => 1.0,
          VideoDenoiseQuality.detail => 1.20,
        };
    final lumaSpatial = (1.0 + 3.0 * level).clamp(1.0, 4.6);
    final chromaSpatial = (1.5 + 4.0 * level).clamp(1.5, 6.3);
    final lumaTemporal = (2.0 + 6.0 * level).clamp(2.0, 9.2);
    final chromaTemporal = (3.0 + 9.0 * level).clamp(3.0, 13.5);
    return 'lavfi=[hqdn3d=${lumaSpatial.toStringAsFixed(2)}:${chromaSpatial.toStringAsFixed(2)}:${lumaTemporal.toStringAsFixed(2)}:${chromaTemporal.toStringAsFixed(2)}]';
  }

  Map<String, Object> toJson() => {
        'enabled': enabled,
        'strength': strength,
        'quality': quality.name,
      };

  static Future<VideoDenoiseSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return const VideoDenoiseSettings();
      final map = jsonDecode(raw);
      if (map is! Map) return const VideoDenoiseSettings();
      final name = map['quality'] as String?;
      final quality = VideoDenoiseQuality.values.firstWhere(
        (item) => item.name == name,
        orElse: () => VideoDenoiseQuality.balanced,
      );
      return VideoDenoiseSettings(
        enabled: map['enabled'] == true,
        strength: ((map['strength'] as num?)?.toDouble() ?? 45.0)
            .clamp(0.0, 100.0)
            .toDouble(),
        quality: quality,
      );
    } catch (_) {
      return const VideoDenoiseSettings();
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(toJson()));
  }
}
