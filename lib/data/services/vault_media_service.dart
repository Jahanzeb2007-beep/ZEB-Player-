import 'package:flutter/services.dart';

import '../db/vault_database.dart';
import '../db/vault_media_key_store.dart';

/// Coordinates the native MediaStore transaction and the encrypted vault index.
/// The native side encrypts and verifies the private copy before reporting success
/// after the original is removed (or Android confirms the deletion).
class VaultMediaService {
  static const _channel = MethodChannel('zeb/media');
  final _keys = VaultMediaKeyStore();

  /// [type] is the label stored in the vault index: 'video' (default, unchanged) or 'audio'.
  Future<void> hide(VaultDatabase db, {required String uri, required String name, String type = 'video'}) async {
    final mediaKey = await _keys.getOrCreateBase64();
    final result = await _channel.invokeMapMethod<String, dynamic>('hideMedia', {
      'uri': uri,
      'name': name,
      'mediaKey': mediaKey,
    });
    if (result == null) throw StateError('Android did not confirm the media move.');
    final path = result['hiddenPath'] as String?;
    final size = result['size'] as int?;
    final hash = result['sha256'] as String?;
    if (path == null || size == null || hash == null || hash.length != 64 || result['encrypted'] != true) {
      throw StateError('The private copy could not be verified.');
    }
    try {
      await db.addItem(
        originalPath: uri,
        hiddenPath: path,
        displayName: name,
        type: type,
        size: size,
        hash: hash,
      );
    } catch (_) {
      // If the encrypted index cannot be committed, put the media back rather
      // than leaving the user with an unlisted private file.
      try {
        await _channel.invokeMethod<Map>('unhideMedia', {'hiddenPath': path, 'name': name, 'size': size, 'sha256': hash, 'mediaKey': mediaKey});
      } catch (_) {}
      rethrow;
    }
  }


  /// Re-indexes authenticated encrypted files that no longer have a database row.
  /// Invalid/truncated files are ignored and never exposed as recoverable media.
  Future<int> recoverOrphanedMedia(VaultDatabase db) async {
    final mediaKey = await _keys.readRequiredBase64();
    final rows = await db.select(db.vaultItems).get();
    final knownPaths = rows.map((row) => row.hiddenPath).toSet().toList();
    final candidates = await _channel.invokeListMethod<Map<dynamic, dynamic>>(
      'scanVaultOrphans',
      {'mediaKey': mediaKey, 'knownPaths': knownPaths},
    );
    var recovered = 0;
    for (final candidate in candidates ?? const <Map<dynamic, dynamic>>[]) {
      final path = candidate['path'] as String?;
      final size = candidate['size'] as int?;
      final hash = candidate['sha256'] as String?;
      if (path == null || size == null || size <= 0 || hash == null || hash.length != 64) continue;
      // Native code has already authenticated the AES-GCM tag and calculated
      // the plaintext digest. A generic name is used because the old row is gone.
      await db.addItem(
        originalPath: 'recovered://orphan/$recovered',
        hiddenPath: path,
        displayName: 'Recovered video ${recovered + 1}',
        type: 'video',
        size: size,
        hash: hash,
      );
      recovered++;
    }
    return recovered;
  }

  Future<void> unhide(VaultDatabase db, VaultItemRow item) async {
    final mediaKey = await _keys.readRequiredBase64();
    await _channel.invokeMethod<Map>('unhideMedia', {
      'hiddenPath': item.hiddenPath,
      'name': item.displayName,
      'size': item.size,
      'sha256': item.hash,
      'mediaKey': mediaKey,
    });
    await db.forgetItemRecord(item.id);
  }
}
