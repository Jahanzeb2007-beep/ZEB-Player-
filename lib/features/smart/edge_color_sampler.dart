
import 'package:flutter/services.dart';

class EdgeColorSampler {
  static const MethodChannel _channel = MethodChannel('zeb/smart');

  static const Duration _cooldownDuration = Duration(seconds: 30);

  static const MethodChannel _system = MethodChannel('zeb/system');

  /// Mood-Sync Edge Glow works on Android 10 (API 29) and newer only.
  static const int minimumSdk = 29;

  static int? _sdk;
  static int _unavailableCount = 0;
  static DateTime? _cooldownUntil;

  /// True on Android 10 or newer. Below that the feature is "not supported".
  static Future<bool> isSupported() async {
    var sdk = _sdk;

    if (sdk == null) {
      try {
        sdk = await _system.invokeMethod<int>('sdk');
      } on Object catch (_) {
        sdk = null;
      }

      // Unknown version: stay safe and treat it as not supported.
      _sdk = sdk;
    }

    return sdk != null && sdk >= minimumSdk;
  }

  /// [videoRectPx] must be in WINDOW PIXELS (logical pixels x devicePixelRatio).
  static Future<List<Color>?> sample(Rect videoRectPx) async {
    if (videoRectPx.isEmpty) {
      return null;
    }

    if (!await isSupported()) {
      return null;
    }

    final now = DateTime.now();
    final cooldown = _cooldownUntil;

    if (cooldown != null) {
      if (now.isBefore(cooldown)) {
        return null;
      }

      _cooldownUntil = null;
      _unavailableCount = 0;
    }

    final left = videoRectPx.left.round();
    final top = videoRectPx.top.round();
    final right = videoRectPx.right.round();
    final bottom = videoRectPx.bottom.round();

    if (right <= left || bottom <= top) {
      return null;
    }

    try {
      final values = await _channel.invokeMethod<List<dynamic>>(
        'captureEdges',
        <String, int>{
          'left': left,
          'top': top,
          'right': right,
          'bottom': bottom,
        },
      );

      if (values == null || values.length != 16) {
        _recordUnavailable();
        return null;
      }

      final colors = <Color>[];

      for (final value in values) {
        if (value is! int) {
          _recordUnavailable();
          return null;
        }

        colors.add(Color(value));
      }

      _unavailableCount = 0;
      _cooldownUntil = null;

      return colors;
    } on Object catch (_) {
      _recordUnavailable();
      return null;
    }
  }

  static void _recordUnavailable() {
    _unavailableCount++;

    if (_unavailableCount >= 3) {
      _cooldownUntil = DateTime.now().add(_cooldownDuration);
    }
  }
}
