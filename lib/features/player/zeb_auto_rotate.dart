import 'package:flutter/services.dart';

/// Controls app-owned orientation for the player screen.
///
/// Rules (all enforced natively, Android's Auto-rotate quick setting is never needed):
///  1. Film opened: upright (portrait). Turning the phone sideways changes NOTHING by itself.
///  2. Screen button pressed (big picture): landscape at once. From then on the two landscape
///     sides follow the phone by themselves (hands-free on the other side needs no button).
///     Turning the phone upright does NOT leave landscape: only the screen button does.
///  3. Player lock pressed: nothing rotates until it is unlocked.
class ZebAutoRotate {
  ZebAutoRotate._();

  static const MethodChannel _channel = MethodChannel('zeb/orientation');

  /// Film opened (or back to the small picture): upright, no sensor following.
  static Future<void> lockPortrait() async {
    try {
      await _channel.invokeMethod<bool>('portraitLock');
    } on PlatformException {
      // The activity may already be closing.
    } on MissingPluginException {
      // The native overlay may not have been installed yet.
    }
  }

  /// Player lock button: freeze the screen direction (true) or release it (false).
  static Future<void> setLocked(bool locked) async {
    try {
      await _channel.invokeMethod<bool>('setLocked', {'locked': locked});
    } on PlatformException {
      // The activity may already be closing.
    } on MissingPluginException {
      // The native overlay may not have been installed yet.
    }
  }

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
