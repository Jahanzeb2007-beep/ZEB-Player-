import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:isolate';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/vault_database.dart';
import '../db/vault_media_key_store.dart';

class VaultMediaBackupException implements Exception {
  VaultMediaBackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Portable, password-protected backup of the encrypted media payloads.
///
/// The payload files stay AES-256-GCM encrypted. The independent media key and
/// index manifest are encrypted with PBKDF2-HMAC-SHA256 + AES-256-GCM. The
/// backup is a folder so large videos are copied as streams/files, not loaded
/// into memory. Database 2/3 backups remain the responsibility of BackupService.
class VaultMediaBackupService {
  VaultMediaBackupService({VaultMediaKeyStore? keys, this.iterations = 250000})
    : _keys = keys ?? VaultMediaKeyStore();

  static const _channel = MethodChannel('zeb/media');
  static const _magic = <int>[0x5A, 0x45, 0x42, 0x56, 0x4D, 0x31]; // ZEBVM1
  static const _manifestName = 'manifest.zebvm';
  static const _payloadFolder = 'payloads';
  final VaultMediaKeyStore _keys;
  final int iterations;

  Future<int> exportBackup(
    Directory destination,
    VaultDatabase db,
    String password,
  ) async {
    _validatePassword(password);
    if (await destination.exists()) {
      throw VaultMediaBackupException(
        'Backup destination already exists. Choose a new, empty folder.',
      );
    }
    final key = await _keys.readRequiredBase64();
    final appSupport = await getApplicationSupportDirectory();
    final hiddenRoot = Directory(p.join(appSupport.path, 'hidden_media'));
    final rows = await db.select(db.vaultItems).get();
    final staging = Directory('${destination.path}.partial-${_randomToken()}');
    final payloadDir = Directory(p.join(staging.path, _payloadFolder));
    await payloadDir.create(recursive: true);
    final entries = <Map<String, dynamic>>[];
    try {
      for (var i = 0; i < rows.length; i++) {
        final row = rows[i];
        final sourcePath = p.normalize(row.hiddenPath);
        if (!p.isWithin(hiddenRoot.path, sourcePath) ||
            !sourcePath.endsWith('.zebenc')) {
          throw VaultMediaBackupException(
            'A Vault entry points outside encrypted private storage. Backup stopped.',
          );
        }
        final source = File(sourcePath);
        if (!await source.exists()) {
          throw VaultMediaBackupException(
            'Missing encrypted media: ${row.displayName}. Backup is incomplete.',
          );
        }
        await _verify(sourcePath, key, row.size, row.hash ?? '');
        final backupName = 'media_${i + 1}_${_randomToken()}.zebenc';
        await source.copy(p.join(payloadDir.path, backupName));
        entries.add({
          'file': backupName,
          'displayName': row.displayName,
          'type': row.type,
          'size': row.size,
          'sha256': row.hash,
        });
      }

      final salt = _randomBytes(16);
      final manifest = <String, dynamic>{
        'version': 1,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'kdf': 'PBKDF2-HMAC-SHA256',
        'iterations': iterations,
        'mediaKey': key,
        'entries': entries,
      };
      final sealed = await _seal(
        utf8.encode(jsonEncode(manifest)),
        password,
        salt,
        iterations,
      );
      final iterationBytes = ByteData(4)..setUint32(0, iterations);
      await File(p.join(staging.path, _manifestName)).writeAsBytes([
        ..._magic,
        ...salt,
        ...iterationBytes.buffer.asUint8List(),
        ...sealed,
      ], flush: true);
      await staging.rename(destination.path);
      return entries.length;
    } on Object catch (_) {
      if (await staging.exists()) await staging.delete(recursive: true);
      rethrow;
    }
  }

  /// Imports only after every payload authenticates. Existing device media keys
  /// are never overwritten; backups with a different key cannot be merged.
  Future<int> restoreBackup(
    Directory backup,
    VaultDatabase db,
    String password,
  ) async {
    _validatePassword(password);
    final manifestFile = File(p.join(backup.path, _manifestName));
    if (!await manifestFile.exists())
      throw VaultMediaBackupException('Not a ZEB Vault media backup folder.');
    final bytes = await manifestFile.readAsBytes();
    if (bytes.length < 38 || !_hasMagic(bytes))
      throw VaultMediaBackupException('Backup manifest is invalid or damaged.');
    final salt = bytes.sublist(6, 22);
    final storedIterations = ByteData.sublistView(
      Uint8List.fromList(bytes),
      22,
      26,
    ).getUint32(0);
    if (storedIterations < 100000 || storedIterations > 1000000) {
      throw VaultMediaBackupException(
        'Backup uses an unsupported key-derivation setting.',
      );
    }
    final clear = await _open(
      bytes.sublist(26),
      password,
      salt,
      storedIterations,
    );
    final decoded = jsonDecode(utf8.decode(clear));
    if (decoded is! Map<String, dynamic> ||
        decoded['version'] != 1 ||
        decoded['entries'] is! List ||
        decoded['mediaKey'] is! String) {
      throw VaultMediaBackupException(
        'Unsupported or incomplete Vault media backup.',
      );
    }
    final mediaKey = decoded['mediaKey'] as String;
    final entries = (decoded['entries'] as List).cast<Map<String, dynamic>>();
    final payloadDir = Directory(p.join(backup.path, _payloadFolder));
    if (!await payloadDir.exists())
      throw VaultMediaBackupException('Backup payload folder is missing.');

    // Verify every entry before installing a key, moving files, or changing DB rows.
    final prepared = <({Map<String, dynamic> entry, File source})>[];
    for (final entry in entries) {
      final name = entry['file'];
      final size = entry['size'];
      final hash = entry['sha256'];
      if (name is! String ||
          !RegExp(r'^media_[A-Za-z0-9_]+\.zebenc$').hasMatch(name) ||
          size is! int ||
          size <= 0 ||
          hash is! String ||
          !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(hash)) {
        throw VaultMediaBackupException(
          'Backup contains invalid media metadata.',
        );
      }
      final source = File(p.join(payloadDir.path, name));
      if (!await source.exists())
        throw VaultMediaBackupException('Backup payload is missing: $name');
      await _verify(source.path, mediaKey, size, hash);
      prepared.add((entry: entry, source: source));
    }

    await _keys.installIfAbsentOrMatches(mediaKey);
    final appSupport = await getApplicationSupportDirectory();
    final hiddenDir = Directory(p.join(appSupport.path, 'hidden_media'));
    await hiddenDir.create(recursive: true);
    final existing = await db.select(db.vaultItems).get();
    final existingByKey = <String, VaultItemRow>{
      for (final row in existing)
        '${row.size}:${row.hash}:${row.displayName}': row,
    };
    final createdFiles = <File>[];
    final changes =
        <
          ({
            int? existingId,
            String path,
            String name,
            String type,
            int size,
            String hash,
          })
        >[];
    try {
      for (final item in prepared) {
        final e = item.entry;
        final name = (e['displayName'] as String?)?.trim();
        final displayName = (name == null || name.isEmpty)
            ? 'Restored video'
            : name;
        final size = e['size'] as int;
        final hash = e['sha256'] as String;
        final matching = existingByKey['$size:$hash:$displayName'];
        if (matching != null) {
          try {
            if (await File(matching.hiddenPath).exists()) {
              await _verify(matching.hiddenPath, mediaKey, size, hash);
              continue;
            }
          } on Object catch (_) {
            // A database restored from another device may still point at an old path.
          }
        }
        final target = File(
          p.join(hiddenDir.path, 'restore_${_randomToken()}.zebenc'),
        );
        await item.source.copy(target.path);
        createdFiles.add(target);
        await _verify(target.path, mediaKey, size, hash);
        changes.add((
          existingId: matching?.id,
          path: target.path,
          name: displayName,
          type: (e['type'] as String?) ?? 'video',
          size: size,
          hash: hash,
        ));
      }
      await db.transaction(() async {
        for (final item in changes) {
          if (item.existingId != null) {
            await db.updateHiddenPath(item.existingId!, item.path);
          } else {
            await db.addItem(
              originalPath: 'backup://restored',
              hiddenPath: item.path,
              displayName: item.name,
              type: item.type,
              size: item.size,
              hash: item.hash,
            );
          }
        }
      });
      return changes.length;
    } on Object catch (_) {
      for (final file in createdFiles) {
        if (await file.exists()) await file.delete();
      }
      rethrow;
    }
  }

  Future<void> _verify(String path, String key, int size, String hash) async {
    final verified = await _channel.invokeMethod<bool>('verifyVaultFile', {
      'path': path,
      'mediaKey': key,
      'size': size,
      'sha256': hash,
    });
    if (verified != true)
      throw VaultMediaBackupException(
        'Encrypted media verification did not complete.',
      );
  }

  Future<List<int>> _seal(
    List<int> plain,
    String password,
    List<int> salt,
    int iter,
  ) async => Isolate.run(() async {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iter,
      bits: 256,
    );
    final key = await kdf.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    final box = await AesGcm.with256bits().encrypt(plain, secretKey: key);
    return box.concatenation();
  });

  Future<List<int>> _open(
    List<int> sealed,
    String password,
    List<int> salt,
    int iter,
  ) async {
    try {
      return await Isolate.run(() async {
        final kdf = Pbkdf2(
          macAlgorithm: Hmac.sha256(),
          iterations: iter,
          bits: 256,
        );
        final key = await kdf.deriveKeyFromPassword(
          password: password,
          nonce: salt,
        );
        final box = SecretBox.fromConcatenation(
          sealed,
          nonceLength: 12,
          macLength: 16,
        );
        return await AesGcm.with256bits().decrypt(box, secretKey: key);
      });
    } on Object catch (_) {
      throw VaultMediaBackupException(
        'Wrong backup password, or the manifest is damaged.',
      );
    }
  }

  void _validatePassword(String password) {
    if (iterations < 100000 || iterations > 1000000) {
      throw VaultMediaBackupException(
        'Key-derivation iterations must be between 100,000 and 1,000,000.',
      );
    }
    if (password.length < 12)
      throw VaultMediaBackupException(
        'Use a backup password of at least 12 characters.',
      );
  }

  bool _hasMagic(List<int> bytes) {
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) return false;
    }
    return true;
  }

  static List<int> _randomBytes(int count) {
    final random = Random.secure();
    return List<int>.generate(count, (_) => random.nextInt(256));
  }

  static String _randomToken() =>
      _randomBytes(12).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
