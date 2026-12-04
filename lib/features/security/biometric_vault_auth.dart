import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Optional Android system biometric shortcut for the Vault PIN gate.
/// Android 6+ fingerprint and Android 9+ BiometricPrompt are supported where
/// the device has enrolled biometrics. Android 5 has no platform biometric API.
/// No biometric template or raw biometric data is accessed by this app.
class BiometricVaultAuth {
  static const MethodChannel _channel = MethodChannel('zeb/biometric');
  static const String _enabledKey = 'zeb.vault.biometric_unlock.enabled.v1';

  Future<bool> get isEnabled async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getBool(_enabledKey) ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  Future<bool> get isAvailable async {
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Requires a successful Android system biometric prompt before opt-in.
  Future<bool> enable() async {
    try {
      if (!await isAvailable || !await authenticate()) return false;
      final preferences = await SharedPreferences.getInstance();
      return await preferences.setBool(_enabledKey, true);
    } on Object catch (_) {
      return false;
    }
  }

  Future<void> disable() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_enabledKey);
  }

  Future<bool> authenticate() async {
    try {
      return await _channel.invokeMethod<bool>('authenticate') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
