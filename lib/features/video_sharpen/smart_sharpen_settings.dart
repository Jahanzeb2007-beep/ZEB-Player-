import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum SmartSharpenQuality { performance, balanced, detail }

/// Settings for the live, luma-only FFmpeg unsharp filter.
class SmartSharpenSettings {
  const SmartSharpenSettings({
    this.enabled = false,
    this.amount = 0.65,
    this.quality = SmartSharpenQuality.balanced,
  });

  static const String _storageKey = 'zeb_smart_sharpen_v1';

  final bool enabled;
  /// Filter amount. Kept conservative to reduce ringing and halo artifacts.
  final double amount;
  final SmartSharpenQuality quality;

  SmartSharpenSettings copyWith({
    bool? enabled,
    double? amount,
    SmartSharpenQuality? quality,
  }) {
    return SmartSharpenSettings(
      enabled: enabled ?? this.enabled,
      amount: amount ?? this.amount,
      quality: quality ?? this.quality,
    );
  }

  int get kernelSize => switch (quality) {
        SmartSharpenQuality.performance => 3,
        SmartSharpenQuality.balanced => 5,
        SmartSharpenQuality.detail => 7,
      };

  String get mpvFilter {
    final value = amount.clamp(0.0, 1.5).toStringAsFixed(2);
    final size = kernelSize;
    // Sharpen luma only; chroma sharpening is disabled to avoid colored halos.
    return 'lavfi=[unsharp=lx=$size:ly=$size:la=$value:cx=$size:cy=$size:ca=0]';
  }

  Map<String, Object> toJson() => {
        'enabled': enabled,
        'amount': amount,
        'quality': quality.name,
      };

  static Future<SmartSharpenSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return const SmartSharpenSettings();
      final map = jsonDecode(raw);
      if (map is! Map) return const SmartSharpenSettings();
      final qualityName = map['quality'] as String?;
      final quality = SmartSharpenQuality.values.firstWhere(
        (item) => item.name == qualityName,
        orElse: () => SmartSharpenQuality.balanced,
      );
      return SmartSharpenSettings(
        enabled: map['enabled'] == true,
        amount: ((map['amount'] as num?)?.toDouble() ?? 0.65)
            .clamp(0.0, 1.5)
            .toDouble(),
        quality: quality,
      );
    } on Object catch (_) {
      return const SmartSharpenSettings();
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(toJson()));
  }
}
