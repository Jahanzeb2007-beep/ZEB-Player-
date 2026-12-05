import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/data/db/vault_database.dart';

void main() {
  late VaultDatabase db;
  setUp(() => db = VaultDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('videos, songs and images are all stored with their own type', () async {
    await db.addItem(
      originalPath: 'content://v/1',
      hiddenPath: '/h/a.vault',
      displayName: 'a.mp4',
      type: 'video',
      size: 10,
      hash: 'h1',
    );
    await db.addItem(
      originalPath: 'content://a/1',
      hiddenPath: '/h/b.vault',
      displayName: 'b.mp3',
      type: 'audio',
      size: 20,
      hash: 'h2',
    );
    await db.addItem(
      originalPath: 'content://i/1',
      hiddenPath: '/h/c.vault',
      displayName: 'c.jpg',
      type: 'image',
      size: 30,
      hash: 'h3',
    );
    final items = await db.watchItems().first;
    expect(items.map((i) => i.type).toSet(), {'video', 'audio', 'image'});
    expect(items.length, 3);
  });

  test('an item added without a type is a video (old behaviour)', () async {
    await db.addItem(
      originalPath: 'x',
      hiddenPath: '/h/x.vault',
      displayName: 'x.mp4',
    );
    final items = await db.watchItems().first;
    expect(items.single.type, 'video');
  });

  test('the main list shows only items that are not inside a folder', () async {
    final folder = await db.addFolder('Trips');
    await db.addItem(
      originalPath: 'a',
      hiddenPath: '/h/a.vault',
      displayName: 'a.mp4',
    );
    await db.addItem(
      originalPath: 'b',
      hiddenPath: '/h/b.vault',
      displayName: 'b.mp4',
      folderId: folder,
    );
    expect((await db.watchItems().first).map((i) => i.displayName), ['a.mp4']);
    expect(
      (await db.watchItems(folderId: folder).first).map((i) => i.displayName),
      ['b.mp4'],
    );
  });

  test(
    'forgetting an item removes only that row (restore and delete both use this)',
    () async {
      final keep = await db.addItem(
        originalPath: 'a',
        hiddenPath: '/h/a.vault',
        displayName: 'keep.mp4',
      );
      final drop = await db.addItem(
        originalPath: 'b',
        hiddenPath: '/h/b.vault',
        displayName: 'drop.mp4',
      );
      await db.forgetItemRecord(drop);
      final left = await db.watchItems().first;
      expect(left.map((i) => i.id), [keep]);
    },
  );

  test(
    'the hidden path can be updated without touching anything else',
    () async {
      final id = await db.addItem(
        originalPath: 'a',
        hiddenPath: '/h/old.vault',
        displayName: 'a.mp3',
        type: 'audio',
        size: 5,
        hash: 'abc',
      );
      await db.updateHiddenPath(id, '/h/new.vault');
      final row = (await db.watchItems().first).single;
      expect(row.hiddenPath, '/h/new.vault');
      expect(row.type, 'audio');
      expect(row.hash, 'abc');
      expect(row.size, 5);
    },
  );
}
