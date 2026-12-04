import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum VideoEnhancePreset {
  natural,
  cinema,
  vivid,
  warm,
  custom,
}

enum VideoEnhanceQuality {
  low,
  balanced,
  high,
}

class VideoEnhanceSettings {
  const VideoEnhanceSettings({
    this.enabled = false,
    this.sharpness = 0,
    this.contrast = 50,
    this.brightness = 50,
    this.saturation = 50,
    this.preset = VideoEnhancePreset.natural,
    this.quality = VideoEnhanceQuality.balanced,
  });

  static const String _storageKey = 'zeb_video_enhance_v1';
  static const String filterName = 'zeb-enhance';

  final bool enabled;
  final double sharpness;
  final double contrast;
  final double brightness;
  final double saturation;
  final VideoEnhancePreset preset;
  final VideoEnhanceQuality quality;

  VideoEnhanceSettings copyWith({
    bool? enabled,
    double? sharpness,
    double? contrast,
    double? brightness,
    double? saturation,
    VideoEnhancePreset? preset,
    VideoEnhanceQuality? quality,
  }) {
    return VideoEnhanceSettings(
      enabled: enabled ?? this.enabled,
      sharpness: sharpness ?? this.sharpness,
      contrast: contrast ?? this.contrast,
      brightness: brightness ?? this.brightness,
      saturation: saturation ?? this.saturation,
      preset: preset ?? this.preset,
      quality: quality ?? this.quality,
    );
  }

  int get kernelSize => switch (quality) {
        VideoEnhanceQuality.low => 3,
        VideoEnhanceQuality.balanced => 5,
        VideoEnhanceQuality.high => 7,
      };

  /// Builds an mpv video-filter chain.
  ///
  /// mpv has no native `eq`/`unsharp` video filters, so both are run through
  /// the `lavfi` bridge (FFmpeg filters). Works on the mpv/FFmpeg engine only;
  /// it does not apply to Media3 or libVLC.
  String? toMpvFilter() {
    if (!enabled) return '';

    final contrastValue = (0.5 + (contrast / 100)).clamp(0.5, 1.5);
    final brightnessValue = ((brightness - 50) / 100).clamp(-0.5, 0.5);
    final saturationValue = (saturation / 50).clamp(0.0, 2.0);
    final sharpnessValue = (sharpness / 100 * 1.2).clamp(0.0, 1.2);

    final eqFilter = 'eq=contrast=${contrastValue.toStringAsFixed(2)}'
        ':brightness=${brightnessValue.toStringAsFixed(2)}'
        ':saturation=${saturationValue.toStringAsFixed(2)}';
    final filters = <String>[eqFilter];

    if (sharpnessValue > 0.01) {
      final size = kernelSize;
      filters.add(
        'unsharp=luma_msize_x=$size'
        ':luma_msize_y=$size'
        ':luma_amount=${sharpnessValue.toStringAsFixed(2)}'
        ':chroma_amount=0',
      );
    }

    return 'lavfi=[${filters.join(',')}]';
  }

  static VideoEnhanceSettings presetSettings(VideoEnhancePreset preset) {
    switch (preset) {
      case VideoEnhancePreset.natural:
        return const VideoEnhanceSettings(
          preset: VideoEnhancePreset.natural,
          sharpness: 12,
          contrast: 50,
          brightness: 50,
          saturation: 50,
        );

      case VideoEnhancePreset.cinema:
        return const VideoEnhanceSettings(
          preset: VideoEnhancePreset.cinema,
          sharpness: 18,
          contrast: 58,
          brightness: 48,
          saturation: 55,
        );

      case VideoEnhancePreset.vivid:
        return const VideoEnhanceSettings(
          preset: VideoEnhancePreset.vivid,
          sharpness: 25,
          contrast: 65,
          brightness: 52,
          saturation: 68,
        );

      case VideoEnhancePreset.warm:
        return const VideoEnhanceSettings(
          preset: VideoEnhancePreset.warm,
          sharpness: 12,
          contrast: 55,
          brightness: 53,
          saturation: 58,
        );

      case VideoEnhancePreset.custom:
        return const VideoEnhanceSettings(
          preset: VideoEnhancePreset.custom,
        );
    }
  }

  Map<String, Object> toJson() => {
        'enabled': enabled,
        'sharpness': sharpness,
        'contrast': contrast,
        'brightness': brightness,
        'saturation': saturation,
        'preset': preset.name,
        'quality': quality.name,
      };

  static Future<VideoEnhanceSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return const VideoEnhanceSettings();
      final map = jsonDecode(raw);
      if (map is! Map) return const VideoEnhanceSettings();
      double num0(String k, double d) =>
          ((map[k] as num?)?.toDouble() ?? d).clamp(0.0, 100.0).toDouble();
      return VideoEnhanceSettings(
        enabled: map['enabled'] == true,
        sharpness: num0('sharpness', 0),
        contrast: num0('contrast', 50),
        brightness: num0('brightness', 50),
        saturation: num0('saturation', 50),
        preset: VideoEnhancePreset.values.firstWhere(
          (e) => e.name == map['preset'],
          orElse: () => VideoEnhancePreset.natural,
        ),
        quality: VideoEnhanceQuality.values.firstWhere(
          (e) => e.name == map['quality'],
          orElse: () => VideoEnhanceQuality.balanced,
        ),
      );
    } on Object catch (_) {
      return const VideoEnhanceSettings();
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(toJson()));
  }
}
