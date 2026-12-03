import 'package:drift/drift.dart';

/// Database 3: Secure Vault. Encrypted with SQLCipher; the key lives in Android Keystore
/// (see vault_key_store.dart). Nothing here is hardcoded: the owner enters everything.

/// One row (id = 1): details the owner typed in on this device.
@DataClassName('OwnerProfileRow')
class OwnerProfile extends Table {
  IntColumn get id => integer()();
  TextColumn get displayName => text().nullable()();
  TextColumn get phone1 => text().nullable()();
  TextColumn get phone2 => text().nullable()();
  TextColumn get dateOfBirth => text().nullable()();

  /// Already masked by the owner or the UI (for example 12345-XXXXXXX-6789).
  TextColumn get idMasked => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('VaultFolderRow')
class VaultFolders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get parentId => integer().nullable()();
}

@DataClassName('VaultItemRow')
@TableIndex(name: 'idx_vault_items_folder', columns: {#folderId})
class VaultItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get originalPath => text()();
  TextColumn get hiddenPath => text()();
  TextColumn get displayName => text()();
  TextColumn get type => text().withDefault(const Constant('video'))();
  IntColumn get size => integer().withDefault(const Constant(0))();
  TextColumn get hash => text().nullable()();
  DateTimeColumn get hiddenAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get folderId =>
      integer().nullable().references(VaultFolders, #id)();
}

/// One row (id = 1): wrong-PIN counter and lock time, so a lock survives closing the app.
@DataClassName('PinAttemptRow')
class PinAttempts extends Table {
  IntColumn get id => integer()();
  IntColumn get failedCount => integer().withDefault(const Constant(0))();

  /// Milliseconds since epoch; null = not locked.
  IntColumn get lockedUntilMs => integer().nullable()();
  IntColumn get lockStartedElapsedMs => integer().nullable()();
  IntColumn get lockDurationMs => integer().nullable()();
  TextColumn get lockBootId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Salt and verifier for the PIN and the Recovery Key. Never the PIN or the key itself.
@DataClassName('RecoveryMetaRow')
class RecoveryMeta extends Table {
  /// 'pin' or 'recovery'.
  TextColumn get kind => text()();
  BlobColumn get salt => blob()();

  /// PBKDF2 output used only to check a guess.
  BlobColumn get verifier => blob()();
  IntColumn get iterations => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {kind};
}
