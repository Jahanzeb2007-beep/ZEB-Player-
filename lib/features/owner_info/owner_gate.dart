import 'dart:convert';
import 'dart:isolate';

import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'owner_gate_data.dart';

/// The fixed password door of Owner Info.
///
/// - Completely separate from the PIN, the Vault and the private wallet.
/// - The password is nowhere in the code: only a salted, slow hash (see owner_gate_data.dart).
/// - There is nothing to set up inside the app and nothing to add: the page is read-only.
/// - A wrong password gives no message and no hint. After 5 wrong tries in a row the door
///   stays shut for a while (10 min, doubling each time, at most 24 h); a right password
///   resets it. The lock is remembered across app restarts.
class OwnerGate {
  OwnerGate._();

  static const _prefKey = 'zeb_og';
  static const maxFreeTries = 5;
  static const _baseLockMs = 10 * 60 * 1000;
  static const _maxLockMs = 24 * 60 * 60 * 1000;

  /// True only for the right password. Never throws.
  static Future<bool> verify(String password) async {
    try {
      final cfg = OwnerGateData.read();
      if (cfg == null) return false; // not configured: shut for everybody
      final prefs = await SharedPreferences.getInstance();
      final state = _State.parse(prefs.getString(_prefKey));
      final now = DateTime.now().millisecondsSinceEpoch;
      if (state.lockUntil > now) return false;
      final ok = await check(cfg, password);
      if (ok) {
        await prefs.remove(_prefKey);
        return true;
      }
      await prefs.setString(_prefKey, state.afterFailure(now).encode());
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Pure check of a password against a stored hash (no lock-out). Used by [verify] and the tests.
  static Future<bool> check(OwnerGateConfig cfg, String password) async {
    final iterations = cfg.iterations;
    final salt = cfg.salt;
    final bytes = await Isolate.run(() async {
      final kdf = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256);
      final key = await kdf.deriveKeyFromPassword(password: password, nonce: salt);
      return key.extractBytes();
    });
    return _same(bytes, cfg.hash);
  }

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

class _State {
  const _State(this.fails, this.lockUntil, this.locks);
  final int fails; // wrong tries since the last lock / success
  final int lockUntil; // epoch ms, 0 = open
  final int locks; // how many times it was locked (drives the doubling)

  static _State parse(String? raw) {
    try {
      if (raw == null) return const _State(0, 0, 0);
      final m = jsonDecode(raw);
      if (m is! List || m.length != 3) return const _State(0, 0, 0);
      return _State((m[0] as num).toInt(), (m[1] as num).toInt(), (m[2] as num).toInt());
    } catch (_) {
      return const _State(0, 0, 0);
    }
  }

  String encode() => jsonEncode([fails, lockUntil, locks]);

  _State afterFailure(int now) {
    final f = fails + 1;
    if (f < OwnerGate.maxFreeTries) return _State(f, 0, locks);
    var ms = OwnerGate._baseLockMs;
    for (var i = 0; i < locks && ms < OwnerGate._maxLockMs; i++) {
      ms *= 2;
    }
    if (ms > OwnerGate._maxLockMs) ms = OwnerGate._maxLockMs;
    return _State(0, now + ms, locks + 1);
  }
}
