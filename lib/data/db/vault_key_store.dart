import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thrown when the vault file exists but its key is gone (app data cleared, Keystore reset).
/// A new key would make the old vault unreadable for ever, so we stop and ask for a backup restore.
class VaultKeyMissingException implements Exception {
  @override
  String toString() => 'The vault key is missing. Restore from a backup.';
}

/// Creates and keeps the vault database key. The key is random, generated on this
/// device, and stored with flutter_secure_storage (Android Keystore backed).
/// It is never written to the database folder, logs or preferences.
class VaultKeyStore {
  VaultKeyStore({FlutterSecureStorage? storage})
    : _s =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  final FlutterSecureStorage _s;
  static const _k = 'zeb_vault_db_key_v1';

  static String generateHexKey() {
    final r = Random.secure();
    final b = List<int>.generate(32, (_) => r.nextInt(256));
    return b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<String> getOrCreate({bool vaultFileExists = false}) async {
    final existing = await _s.read(key: _k);
    if (existing != null && RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(existing))
      return existing;
    if (vaultFileExists) throw VaultKeyMissingException();
    final fresh = generateHexKey();
    await _s.write(key: _k, value: fresh);
    return fresh;
  }

  Future<String?> read() => _s.read(key: _k);

  Future<void> installIfAbsentOrMatches(String hexKey) async {
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hexKey))
      throw ArgumentError('Invalid SQLCipher key.');
    final current = await _s.read(key: _k);
    if (current != null && current.toLowerCase() != hexKey.toLowerCase()) {
      throw StateError('A different SQLCipher key is already installed.');
    }
    if (current == null) await _s.write(key: _k, value: hexKey);
  }

  /// Used by restore-from-backup on a new phone.
  Future<void> replace(String hexKey) => _s.write(key: _k, value: hexKey);
}
