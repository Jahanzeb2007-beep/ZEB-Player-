import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../app_databases.dart';
import '../db/db_open.dart';
import '../db/vault_key_store.dart';

class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Encrypted backup of Database 2 (User Data) and Database 3 (Secure Vault) in ONE file.
/// The Media Library is not included: a rescan rebuilds it.
///
/// File layout:  "ZEBBK1" | 16-byte salt | AES-256-GCM( container )
/// Key:          PBKDF2-HMAC-SHA256 of the backup password.
/// Container:    4-byte JSON length | JSON {userLen, vaultLen, vaultKey, createdAt} | user db | vault db
/// The vault key is inside the encrypted container, so a restored backup opens on a new
/// phone with only the backup password. Hidden vault FILES are not part of this backup.
class BackupService {
  BackupService({VaultKeyStore? keys, this.iterations = 150000})
    : _keys = keys ?? VaultKeyStore();
  final VaultKeyStore _keys;
  final int iterations;

  static const _magic = [0x5A, 0x45, 0x42, 0x42, 0x4B, 0x31]; // "ZEBBK1"

  Future<void> export(File destination, String password) async {
    if (password.length < 8)
      throw BackupException('Backup password must be at least 8 characters.');
    final dbs = AppDatabases.instance;
    // Flush the write-ahead logs so the files on disk are complete.
    await dbs.user.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
    final vault = await dbs.openVault(keys: _keys);
    await vault.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');

    final dir = await DbOpen.dir();
    final user = await File(p.join(dir.path, DbOpen.userFile)).readAsBytes();
    final vaultBytes = await File(
      p.join(dir.path, DbOpen.vaultFile),
    ).readAsBytes();
    final key = await _keys.getOrCreate();

    final header = utf8.encode(
      jsonEncode({
        'v': 1,
        'userLen': user.length,
        'vaultLen': vaultBytes.length,
        'vaultKey': key,
        'createdAt': DateTime.now().toIso8601String(),
      }),
    );
    final lenBytes = ByteData(4)..setUint32(0, header.length);
    final plain = Uint8List.fromList([
      ...lenBytes.buffer.asUint8List(),
      ...header,
      ...user,
      ...vaultBytes,
    ]);

    final r = Random.secure();
    final salt = List<int>.generate(16, (_) => r.nextInt(256));
    final iter = iterations;
    final sealed = await Isolate.run(() async {
      final kdf = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iter,
        bits: 256,
      );
      final secret = await kdf.deriveKeyFromPassword(
        password: password,
        nonce: salt,
      );
      final box = await AesGcm.with256bits().encrypt(plain, secretKey: secret);
      return box.concatenation();
    });
    await destination.writeAsBytes([
      ..._magic,
      ...salt,
      ...sealed,
    ], flush: true);
  }

  /// Replaces Database 2 and Database 3 with the backup. Throws [BackupException] on a
  /// wrong password or a damaged file, and changes nothing in that case.
  Future<void> restore(File source, String password) async {
    final bytes = await source.readAsBytes();
    if (bytes.length < 22 || !_startsWithMagic(bytes))
      throw BackupException('This is not a ZEB Player backup file.');
    final salt = bytes.sublist(6, 22);
    final sealed = bytes.sublist(22);
    final iter = iterations;
    final Uint8List plain;
    try {
      plain = await Isolate.run(() async {
        final kdf = Pbkdf2(
          macAlgorithm: Hmac.sha256(),
          iterations: iter,
          bits: 256,
        );
        final secret = await kdf.deriveKeyFromPassword(
          password: password,
          nonce: salt,
        );
        final box = SecretBox.fromConcatenation(
          sealed,
          nonceLength: 12,
          macLength: 16,
        );
        return Uint8List.fromList(
          await AesGcm.with256bits().decrypt(box, secretKey: secret),
        );
      });
    } on Object catch (_) {
      throw BackupException('Wrong password, or the backup file is damaged.');
    }

    final headerLen = ByteData.sublistView(plain, 0, 4).getUint32(0);
    final header =
        jsonDecode(utf8.decode(plain.sublist(4, 4 + headerLen)))
            as Map<String, dynamic>;
    final userLen = header['userLen'] as int;
    final vaultLen = header['vaultLen'] as int;
    final start = 4 + headerLen;
    if (start + userLen + vaultLen != plain.length)
      throw BackupException('Backup file is inconsistent.');
    final user = plain.sublist(start, start + userLen);
    final vault = plain.sublist(start + userLen);

    await AppDatabases.instance.closeAll();
    final dir = await DbOpen.dir();
    // Keep an untouched pre-restore copy of every live database and sidecar.
    // The explicit UI confirmation is required before this method is called.
    final preserved = Directory(
      p.join(dir.path, 'pre_restore_${DateTime.now().microsecondsSinceEpoch}'),
    );
    await preserved.create(recursive: true);
    for (final name in [DbOpen.userFile, DbOpen.vaultFile]) {
      for (final suffix in ['', '-wal', '-shm']) {
        final f = File(p.join(dir.path, '$name$suffix'));
        if (await f.exists())
          await f.copy(p.join(preserved.path, '$name$suffix'));
      }
    }
    for (final name in [DbOpen.userFile, DbOpen.vaultFile]) {
      for (final suffix in ['-wal', '-shm']) {
        final f = File(p.join(dir.path, '$name$suffix'));
        if (await f.exists()) await f.delete();
      }
    }
    await File(
      p.join(dir.path, DbOpen.userFile),
    ).writeAsBytes(user, flush: true);
    await File(
      p.join(dir.path, DbOpen.vaultFile),
    ).writeAsBytes(vault, flush: true);
    await _keys.replace(header['vaultKey'] as String);
    // The databases reopen lazily on next use.
  }

  static bool _startsWithMagic(List<int> b) {
    for (var i = 0; i < _magic.length; i++) {
      if (b[i] != _magic[i]) return false;
    }
    return true;
  }
}
