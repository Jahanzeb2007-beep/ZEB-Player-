import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

/// Opens the on-disk databases. Every database runs in a background isolate
/// (NativeDatabase.createInBackground), so no query ever blocks the UI thread.
class DbOpen {
  DbOpen._();

  static const libraryFile = 'zeb_library.db';
  static const userFile = 'zeb_user.db';
  static const vaultFile = 'zeb_vault.db';

  static Future<Directory> dir() async {
    final base = await getApplicationSupportDirectory();
    final d = Directory(p.join(base.path, 'databases'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Must run before any database is opened (in the main isolate).
  static void prepareNativeLibrary() {
    if (Platform.isAndroid) {
      open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    }
  }

  static Future<void> _isolateSetup() async {
    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
      open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    }
  }

  /// Plain (unencrypted) database: WAL, foreign keys, sensible durability.
  /// SQLCipher without a key behaves exactly like normal SQLite.
  static QueryExecutor plain(String fileName, {File? overrideFile}) {
    return LazyDatabase(() async {
      final file = overrideFile ?? File(p.join((await dir()).path, fileName));
      return NativeDatabase.createInBackground(
        file,
        isolateSetup: _isolateSetup,
        setup: (raw) {
          raw.execute('PRAGMA journal_mode = WAL;');
          raw.execute('PRAGMA synchronous = NORMAL;');
          raw.execute('PRAGMA foreign_keys = ON;');
          raw.execute('PRAGMA busy_timeout = 5000;');
        },
      );
    });
  }

  /// Encrypted database. [hexKey] is a 64-character hex string (32 random bytes).
  /// Fails loudly if the SQLCipher library is not really in use, so we can never
  /// end up silently writing a plaintext vault.
  static QueryExecutor encrypted(
    String fileName,
    String hexKey, {
    File? overrideFile,
  }) {
    assert(RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hexKey));
    return LazyDatabase(() async {
      final file = overrideFile ?? File(p.join((await dir()).path, fileName));
      return NativeDatabase.createInBackground(
        file,
        isolateSetup: _isolateSetup,
        setup: (raw) {
          final cipher = raw.select('PRAGMA cipher_version;');
          if (cipher.isEmpty) {
            throw StateError(
              'SQLCipher is not available: refusing to open the vault unencrypted.',
            );
          }
          raw.execute("PRAGMA key = \"x'$hexKey'\";");
          // Touch the database so a wrong key fails here, not later.
          raw.execute('SELECT count(*) FROM sqlite_master;');
          raw.execute('PRAGMA journal_mode = WAL;');
          raw.execute('PRAGMA foreign_keys = ON;');
          raw.execute('PRAGMA busy_timeout = 5000;');
        },
      );
    });
  }
}
