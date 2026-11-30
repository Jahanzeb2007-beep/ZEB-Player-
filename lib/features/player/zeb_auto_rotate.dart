import 'package:flutter/services.dart';

/// Controls app-owned orientation using Android's physical orientation sensor.
///
/// This does not read or change Android's Auto-rotate quick setting. The native
/// activity listens to the device sensor and requests the matching orientation.
class ZebAutoRotate {
  ZebAutoRotate._();

  static const MethodChannel _channel = MethodChannel('zeb/orientation');

  static Future<bool> setEnabled(bool enabled) async {
    try {
      return await _channel.invokeMethod<bool>('setEnabled', {
            'enabled': enabled,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Screen button pressed (big picture): turn to landscape at once, even when Android's
  /// Auto-rotate is OFF, and from then on follow the phone's real position.
  static Future<bool> enterLandscape() async {
    try {
      return await _channel.invokeMethod<bool>('enterLandscape') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Screen button pressed again (original size): back to upright.
  static Future<void> exitToPortrait() async {
    try {
      await _channel.invokeMethod<void>('exitToPortrait');
    } on PlatformException {
      // The activity may already be closing.
    } on MissingPluginException {
      // The native overlay may not have been installed yet.
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException {
      // The activity may already be closing.
    } on MissingPluginException {
      // The native overlay may not have been installed yet.
    }
  }
}
