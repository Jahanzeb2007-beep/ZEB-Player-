import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Independent AES-256 key for vault media payloads. The key is stored using
/// Android Keystore-backed secure storage and is never placed in the SQLCipher DB.
class VaultMediaKeyStore {
  VaultMediaKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  static const _storageKey = 'zeb_vault_media_aes256_v1';
  final FlutterSecureStorage _storage;

  Future<String> getOrCreateBase64() async {
    final existing = await _storage.read(key: _storageKey);
    if (existing != null) {
      final bytes = base64Decode(existing);
      if (bytes.length == 32) return existing;
      throw StateError(
        'The saved media encryption key is invalid. Do not reset it; restore from a media backup if available.',
      );
    }
    final random = Random.secure();
    final key = List<int>.generate(32, (_) => random.nextInt(256));
    final encoded = base64Encode(key);
    await _storage.write(key: _storageKey, value: encoded);
    return encoded;
  }

  /// Installs a key from a password-protected media backup only when this
  /// installation has no key, or when the existing key is exactly the same.
  /// A different key is never overwritten because it may protect local media.
  Future<void> installIfAbsentOrMatches(String base64Key) async {
    final bytes = base64Decode(base64Key);
    if (bytes.length != 32)
      throw StateError('Backup contains an invalid media key.');
    final existing = await _storage.read(key: _storageKey);
    if (existing != null) {
      final current = base64Decode(existing);
      if (current.length != 32 || !_constantTimeEqual(current, bytes)) {
        throw StateError(
          'This device already has a different Vault media key. Export its media first; keys cannot be merged safely.',
        );
      }
      return;
    }
    await _storage.write(key: _storageKey, value: base64Key);
  }

  bool _constantTimeEqual(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }

  /// Never silently replace a missing key when encrypted media may already exist.
  Future<String> readRequiredBase64() async {
    final existing = await _storage.read(key: _storageKey);
    if (existing == null) {
      throw StateError(
        'The Vault media key is missing. Do not create a new key; restore the original app data or a supported backup.',
      );
    }
    final bytes = base64Decode(existing);
    if (bytes.length != 32)
      throw StateError('The saved Vault media key is invalid.');
    return existing;
  }
}
