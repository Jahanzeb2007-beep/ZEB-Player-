import 'dart:convert';

/// Per-video gamma and color-temperature controls for the mpv/FFmpeg pipeline.
/// All enhancements are disabled by default.
class VideoColorSettings {
  const VideoColorSettings({
    this.enabled = false,
    this.gamma = 1.0,
    this.temperature = 6500.0,
  });

  final bool enabled;

  /// Gamma multiplier. 1.0 is the untouched source.
  final double gamma;

  /// Approximate white-point temperature in Kelvin (2500K warm to 7500K cool).
  final double temperature;

  VideoColorSettings copyWith(
          {bool? enabled, double? gamma, double? temperature}) =>
      VideoColorSettings(
        enabled: enabled ?? this.enabled,
        gamma: gamma ?? this.gamma,
        temperature: temperature ?? this.temperature,
      );

  /// Returns an mpv lavfi filter. Temperature is a restrained RGB balance shift,
  /// not a physical display calibration or an ICC white-point transform.
  String get mpvFilter {
    final g = gamma.clamp(0.50, 2.00).toDouble();
    final warm = ((6500.0 - temperature.clamp(2500.0, 7500.0)) / 4000.0)
        .clamp(-0.375, 1.0)
        .toDouble();
    final red = (warm * 0.16).clamp(-0.06, 0.16);
    final green = (warm * 0.025).clamp(-0.01, 0.025);
    final blue = (-warm * 0.16).clamp(-0.16, 0.06);
    return 'lavfi=[eq=gamma=${g.toStringAsFixed(3)},colorbalance='
        'rs=${red.toStringAsFixed(3)}:gs=${green.toStringAsFixed(3)}:'
        'bs=${blue.toStringAsFixed(3)}]';
  }

  Map<String, Object> toJson() => {
        'enabled': enabled,
        'gamma': gamma,
        'temperature': temperature,
      };

  factory VideoColorSettings.fromJson(Object? value) {
    if (value is! Map) return const VideoColorSettings();
    return VideoColorSettings(
      enabled: value['enabled'] == true,
      gamma: ((value['gamma'] as num?)?.toDouble() ?? 1.0)
          .clamp(0.50, 2.00)
          .toDouble(),
      temperature: ((value['temperature'] as num?)?.toDouble() ?? 6500.0)
          .clamp(2500.0, 7500.0)
          .toDouble(),
    );
  }

  String encode() => jsonEncode(toJson());
}
