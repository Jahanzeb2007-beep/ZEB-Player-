import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../db/vault_database.dart';

/// PIN and Recovery Key checks for the Secure Vault. Only a salt and a PBKDF2
/// verifier are stored (in the encrypted vault database), never the PIN or the key.
/// Recovery gives access back; it never deletes hidden files.
class VaultAuth {
  VaultAuth(this.db, {this.iterations = 150000});
  final VaultDatabase db;
  final int iterations;

  static const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // no 0/O/1/I/L

  static List<int> _randomBytes(int n) {
    final r = Random.secure();
    return List<int>.generate(n, (_) => r.nextInt(256));
  }

  static Future<List<int>> _derive(
    String secret,
    List<int> salt,
    int iterations,
  ) => Isolate.run(() async {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await kdf.deriveKeyFromPassword(password: secret, nonce: salt);
    return key.extractBytes();
  });

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  Future<void> _store(String kind, String secret) async {
    final salt = _randomBytes(16);
    final v = await _derive(secret, salt, iterations);
    await db.saveRecoveryMeta(kind, salt, v, iterations);
  }

  Future<bool> _check(String kind, String secret) async {
    final m = await db.recoveryMetaFor(kind);
    if (m == null) return false;
    final v = await _derive(secret, m.salt, m.iterations);
    return _same(v, m.verifier);
  }

  Future<bool> hasPin() async => (await db.recoveryMetaFor('pin')) != null;

  Future<bool> hasRecoveryKey() async =>
      (await db.recoveryMetaFor('recovery')) != null;

  Future<void> setPin(String pin) => _store('pin', pin);

  /// Changes the PIN. Needs the current PIN; returns false if it is wrong.
  Future<bool> changePin(String oldPin, String newPin) async {
    if (!await verifyPin(oldPin)) return false;
    await setPin(newPin);
    return true;
  }

  Future<bool> verifyPin(String pin) => _check('pin', pin);

  /// Makes a new Recovery Key, shown to the owner once, like ABCD-EFGH-JKMN-PQRS-TUVW.
  /// Only its verifier is stored. Calling this again replaces the old key.
  Future<String> createRecoveryKey() async {
    final r = Random.secure();
    final groups = List.generate(
      5,
      (_) => List.generate(
        4,
        (_) => _alphabet[r.nextInt(_alphabet.length)],
      ).join(),
    );
    final key = groups.join('-');
    await _store('recovery', key);
    return key;
  }

  static String normalizeKey(String s) =>
      s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  Future<bool> verifyRecoveryKey(String key) async {
    final n = normalizeKey(key);
    if (n.length != 20) return false;
    final pretty = [
      for (var i = 0; i < 20; i += 4) n.substring(i, i + 4),
    ].join('-');
    return _check('recovery', pretty);
  }

  /// PIN forgotten: the Recovery Key proves ownership, then a new PIN is set.
  Future<bool> resetPinWithRecoveryKey(
    String recoveryKey,
    String newPin,
  ) async {
    if (!await verifyRecoveryKey(recoveryKey)) return false;
    await setPin(newPin);
    return true;
  }
}
