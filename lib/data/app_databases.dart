import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'db/db_open.dart';
import 'db/library_database.dart';
import 'db/user_database.dart';
import 'db/vault_database.dart';
import 'db/vault_key_store.dart';

/// The three databases, opened lazily and only once.
///
///  * [library]: what is on the phone (rebuildable cache)
///  * [user]:    what the user did and chose (permanent, backed up)
///  * [vault]:   private owner data (encrypted with SQLCipher, key in Android Keystore)
///
/// Nothing here touches the network. Opening a database only creates a lazy handle;
/// the file is opened in a background isolate on the first query.
class AppDatabases {
  AppDatabases._();
  static final AppDatabases instance = AppDatabases._();

  LibraryDatabase? _library;
  UserDatabase? _user;
  VaultDatabase? _vault;
  Future<VaultDatabase>? _vaultOpening;
  bool _prepared = false;

  void _prepare() {
    if (_prepared) return;
    DbOpen.prepareNativeLibrary();
    _prepared = true;
  }

  LibraryDatabase get library {
    _prepare();
    return _library ??= LibraryDatabase(DbOpen.plain(DbOpen.libraryFile));
  }

  UserDatabase get user {
    _prepare();
    return _user ??= UserDatabase(DbOpen.plain(DbOpen.userFile));
  }

  /// The vault needs its key from Android Keystore first, so it opens asynchronously.
  Future<VaultDatabase> openVault({VaultKeyStore? keys}) {
    _prepare();
    final existing = _vault;
    if (existing != null) return Future.value(existing);
    return _vaultOpening ??= () async {
      try {
        final dir = await DbOpen.dir();
        final fileExists = await File(
          p.join(dir.path, DbOpen.vaultFile),
        ).exists();
        final hex = await (keys ?? VaultKeyStore()).getOrCreate(
          vaultFileExists: fileExists,
        );
        final db = VaultDatabase(DbOpen.encrypted(DbOpen.vaultFile, hex));
        _vault = db;
        return db;
      } on Object catch (_) {
        _vaultOpening = null; // a failed open must not be remembered for ever
        rethrow;
      }
    }();
  }

  /// Warm-up so the first screen does not wait for the first query. Safe to call
  /// without awaiting; errors are logged, never thrown into the UI.
  Future<void> warmUp() async {
    try {
      await library.customSelect('SELECT 1').get();
      await user.customSelect('SELECT 1').get();
    } on Object catch (e, s) {
      debugPrint('Database warm-up failed: $e\n$s');
    }
  }

  Future<void> closeAll() async {
    await _library?.close();
    await _user?.close();
    await _vault?.close();
    _library = null;
    _user = null;
    _vault = null;
    _vaultOpening = null;
  }
}
