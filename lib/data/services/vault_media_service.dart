import 'package:flutter/services.dart';

import '../../features/vault/vault_item_kind.dart';
import '../db/vault_database.dart';
import '../db/vault_media_key_store.dart';
import '../../core/stability/ignored_error.dart';

/// Coordinates the native MediaStore transaction and the encrypted vault index.
/// The native side encrypts and verifies the private copy before reporting success
/// after the original is removed (or Android confirms the deletion).
class VaultMediaService {
  static const _channel = MethodChannel('zeb/media');
  final _keys = VaultMediaKeyStore();

  /// [type] is the label stored in the vault index: 'video' (default, unchanged) or 'audio'.
  Future<void> hide(
    VaultDatabase db, {
    required String uri,
    required String name,
    String type = 'video',
  }) async {
    final mediaKey = await _keys.getOrCreateBase64();
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'hideMedia',
      {'uri': uri, 'name': name, 'mediaKey': mediaKey},
    );
    if (result == null)
      throw StateError('Android did not confirm the media move.');
    final path = result['hiddenPath'] as String?;
    final size = result['size'] as int?;
    final hash = result['sha256'] as String?;
    if (path == null ||
        size == null ||
        hash == null ||
        hash.length != 64 ||
        result['encrypted'] != true) {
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
    } on Object catch (_) {
      // If the encrypted index cannot be committed, put the media back rather
      // than leaving the user with an unlisted private file.
      try {
        await _channel.invokeMethod<Map<dynamic, dynamic>>('unhideMedia', {
          'hiddenPath': path,
          'name': name,
          'size': size,
          'sha256': hash,
          'mediaKey': mediaKey,
        });
      } on Object catch (caught) {
        ignoredError('vault_media_service.hide', caught);
      }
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
      if (path == null ||
          size == null ||
          size <= 0 ||
          hash == null ||
          hash.length != 64)
        continue;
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
    await _channel.invokeMethod<Map<dynamic, dynamic>>('unhideMedia', {
      'hiddenPath': item.hiddenPath,
      'name': item.displayName,
      'size': item.size,
      'sha256': item.hash,
      'mediaKey': mediaKey,
      'type': vaultTypeLabel(vaultKindOf(item.type)),
    });
    await db.forgetItemRecord(item.id);
  }

  /// Opens the gallery for [kind] and returns what the person picked (empty if they cancelled).
  Future<List<({String uri, String name})>> pick(VaultKind kind) async {
    final rows = await _channel.invokeListMethod<Map<dynamic, dynamic>>(
      'pickMedia',
      {'kind': vaultTypeLabel(kind)},
    );
    return [
      for (final r in rows ?? const <Map<dynamic, dynamic>>[])
        if (r['uri'] is String)
          (uri: r['uri'] as String, name: (r['name'] as String?) ?? 'media'),
    ];
  }

  /// Decrypts one item into the app cache and returns the temporary path. Call [clearPlayCache] when done.
  Future<String> playablePath(VaultItemRow item) async {
    final mediaKey = await _keys.readRequiredBase64();
    final r = await _channel
        .invokeMapMethod<String, dynamic>('decryptForPlay', {
          'hiddenPath': item.hiddenPath,
          'name': item.displayName,
          'size': item.size,
          'sha256': item.hash ?? '',
          'mediaKey': mediaKey,
        });
    final path = r?['path'] as String?;
    if (path == null || path.isEmpty)
      throw StateError('Could not open this item.');
    return path;
  }

  Future<void> clearPlayCache() async {
    try {
      await _channel.invokeMethod<bool>('clearPlayCache');
    } on Object catch (_) {
      /* cache is also cleared by Android when space is needed */
    }
  }

  /// Permanent delete: removes the encrypted private copy first, then the index row.
  Future<void> deleteForever(VaultDatabase db, VaultItemRow item) async {
    await _channel.invokeMethod<bool>('deleteVaultFile', {
      'hiddenPath': item.hiddenPath,
    });
    await db.forgetItemRecord(item.id);
  }
}
