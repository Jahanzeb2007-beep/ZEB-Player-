import 'package:drift/drift.dart';

import 'vault_tables.dart';

part 'vault_database.g.dart';

@DriftDatabase(
    tables: [OwnerProfile, VaultFolders, VaultItems, RecoveryMeta, PinAttempts])
class VaultDatabase extends _$VaultDatabase {
  VaultDatabase(super.e);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // Add only. Hidden files and their records must never be deleted by a migration.
          if (from < 2) {
            await m.createTable(pinAttempts);
          } else if (from < 3) {
            await m.addColumn(pinAttempts, pinAttempts.lockStartedElapsedMs);
            await m.addColumn(pinAttempts, pinAttempts.lockDurationMs);
            await m.addColumn(pinAttempts, pinAttempts.lockBootId);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<OwnerProfileRow?> owner() =>
      (select(ownerProfile)..where((o) => o.id.equals(1))).getSingleOrNull();

  Future<void> saveOwner(
          {String? displayName,
          String? phone1,
          String? phone2,
          String? dateOfBirth,
          String? idMasked,
          String? notes}) =>
      into(ownerProfile).insertOnConflictUpdate(OwnerProfileCompanion(
        id: const Value(1),
        displayName: Value(displayName),
        phone1: Value(phone1),
        phone2: Value(phone2),
        dateOfBirth: Value(dateOfBirth),
        idMasked: Value(idMasked),
        notes: Value(notes),
        updatedAt: Value(DateTime.now()),
      ));

  Future<int> addFolder(String name, {int? parentId}) =>
      into(vaultFolders).insert(
          VaultFoldersCompanion.insert(name: name, parentId: Value(parentId)));

  Future<int> addItem({
    required String originalPath,
    required String hiddenPath,
    required String displayName,
    String type = 'video',
    int size = 0,
    String? hash,
    int? folderId,
  }) =>
      into(vaultItems).insert(VaultItemsCompanion.insert(
        originalPath: originalPath,
        hiddenPath: hiddenPath,
        displayName: displayName,
        type: Value(type),
        size: Value(size),
        hash: Value(hash),
        folderId: Value(folderId),
      ));

  Stream<List<VaultItemRow>> watchItems({int? folderId}) => (select(vaultItems)
        ..where((i) => folderId == null
            ? i.folderId.isNull()
            : i.folderId.equals(folderId))
        ..orderBy([(i) => OrderingTerm.desc(i.hiddenAt)]))
      .watch();

  Future<void> updateHiddenPath(int id, String path) =>
      (update(vaultItems)..where((i) => i.id.equals(id)))
          .write(VaultItemsCompanion(hiddenPath: Value(path)));

  /// Only removes the database record. The hidden file itself is never deleted here.
  Future<void> forgetItemRecord(int id) =>
      (delete(vaultItems)..where((i) => i.id.equals(id))).go();

  Future<PinAttemptRow?> pinAttempt() =>
      (select(pinAttempts)..where((t) => t.id.equals(1))).getSingleOrNull();

  Future<void> savePinAttempt(int failedCount, int? lockedUntilMs,
          {int? lockStartedElapsedMs,
          int? lockDurationMs,
          String? lockBootId}) =>
      into(pinAttempts).insertOnConflictUpdate(PinAttemptsCompanion(
        id: const Value(1),
        failedCount: Value(failedCount),
        lockedUntilMs: Value(lockedUntilMs),
        lockStartedElapsedMs: Value(lockStartedElapsedMs),
        lockDurationMs: Value(lockDurationMs),
        lockBootId: Value(lockBootId),
      ));

  Future<RecoveryMetaRow?> recoveryMetaFor(String kind) =>
      (select(recoveryMeta)..where((r) => r.kind.equals(kind)))
          .getSingleOrNull();

  Future<void> saveRecoveryMeta(
          String kind, List<int> salt, List<int> verifier, int iterations) =>
      into(recoveryMeta).insertOnConflictUpdate(RecoveryMetaCompanion.insert(
        kind: kind,
        salt: Uint8List.fromList(salt),
        verifier: Uint8List.fromList(verifier),
        iterations: iterations,
      ));
}
