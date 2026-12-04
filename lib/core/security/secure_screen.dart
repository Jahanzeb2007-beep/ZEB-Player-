import 'package:flutter/services.dart';

/// Turns Android FLAG_SECURE on while a private screen is open (no screenshots,
/// no screen recording, blank preview in recent apps). Reference-counted, so two
/// private screens open one after the other never switch it off too early.
class SecureScreen {
  SecureScreen._();

  static const MethodChannel _channel = MethodChannel('zeb/system');
  static int _holders = 0;

  static Future<void> acquire() async {
    _holders++;
    if (_holders == 1) await _set(true);
  }

  static Future<void> release() async {
    if (_holders == 0) return;
    _holders--;
    if (_holders == 0) await _set(false);
  }

  static Future<void> _set(bool on) async {
    try {
      await _channel.invokeMethod<void>('secure', <String, Object>{'on': on});
    } on Object catch (_) {
      // No native side (tests, other platforms): nothing to do.
    }
  }
}
