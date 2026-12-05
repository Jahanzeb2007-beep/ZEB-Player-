import '../db/library_database.dart';
import '../db/media_key.dart';

class ScanStats {
  const ScanStats({
    required this.seen,
    required this.added,
    required this.changed,
    required this.unchanged,
    required this.missing,
  });
  final int seen;
  final int added;
  final int changed;
  final int unchanged;
  final int missing;
}

/// Incremental scan. First launch: everything is new, so it is inserted in batches and
/// shows up progressively. Later launches: only files whose size or modified time
/// changed are processed (and get a new media key); the rest are just marked "seen".
class LibraryScanner {
  LibraryScanner(this.db, {this.batchSize = 200});

  final LibraryDatabase db;
  final int batchSize;

  /// [files] comes from the native MediaStore query. [onBatch] is called after every
  /// batch is stored, so the UI can show items as they arrive.
  Future<ScanStats> scan(
    List<ScannedFile> files, {
    void Function(int done, int total)? onBatch,
  }) async {
    final known = await db.knownStamps();
    final seen = <String>{for (final f in files) f.uri};
    final todo = <ScannedFile>[];
    var added = 0, changed = 0, unchanged = 0;
    for (final f in files) {
      final k = known[f.uri];
      if (k == null) {
        added++;
        todo.add(f);
      } else if (k.size != f.size ||
          k.modifiedAt != f.modifiedAt ||
          k.missing) {
        changed++;
        todo.add(f);
      } else {
        unchanged++;
      }
    }

    var done = 0;
    for (var i = 0; i < todo.length; i += batchSize) {
      final slice = todo.sublist(
        i,
        i + batchSize > todo.length ? todo.length : i + batchSize,
      );
      final withKeys = <ScannedFile>[];
      for (final f in slice) {
        withKeys.add(
          f.withKey(await MediaKey.forFile(f.uri, knownSize: f.size)),
        );
      }
      await db.upsertFiles(withKeys);
      done += slice.length;
      onBatch?.call(done, todo.length);
    }

    await db.applySeen(seenUris: seen, known: known);
    final missing = known.entries.where((e) => !seen.contains(e.key)).length;
    return ScanStats(
      seen: files.length,
      added: added,
      changed: changed,
      unchanged: unchanged,
      missing: missing,
    );
  }
}
