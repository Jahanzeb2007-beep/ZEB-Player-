import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/data/db/library_database.dart';
import 'package:zeb_player/data/db/user_database.dart';
import 'package:zeb_player/data/db/vault_database.dart';
import 'package:zeb_player/data/services/library_scanner.dart';
import 'package:zeb_player/data/services/vault_auth.dart';

ScannedFile file(
  String name, {
  int size = 1000,
  int mtime = 1,
  String folder = '/sdcard/Movies',
}) => ScannedFile(
  uri: '$folder/$name',
  fileName: name,
  folderPath: folder,
  size: size,
  modifiedAt: mtime,
  durationMs: 60000,
);

void main() {
  late LibraryDatabase lib;
  late UserDatabase user;

  setUp(() {
    lib = LibraryDatabase(NativeDatabase.memory());
    user = UserDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await lib.close();
    await user.close();
  });

  group('library', () {
    test(
      'first scan inserts, second scan only touches changed files',
      () async {
        final scanner = LibraryScanner(lib, batchSize: 2);
        final first = await scanner.scan([
          file('a.mkv'),
          file('b.mkv'),
          file('c.mkv'),
        ]);
        expect([first.added, first.changed, first.unchanged], [3, 0, 0]);

        final second = await scanner.scan([
          file('a.mkv'),
          file('b.mkv', size: 2000),
          file('d.mkv'),
        ]);
        expect(
          [second.added, second.changed, second.unchanged, second.missing],
          [1, 1, 1, 1],
        );

        final page = await lib.pageMedia(limit: 10);
        expect(page.map((r) => r.fileName).toSet(), {
          'a.mkv',
          'b.mkv',
          'd.mkv',
        }); // c.mkv is missing
      },
    );

    test('paging never returns more than the page size', () async {
      await LibraryScanner(
        lib,
      ).scan([for (var i = 0; i < 25; i++) file('f$i.mp4')]);
      expect((await lib.pageMedia(limit: 10)).length, 10);
      expect((await lib.pageMedia(limit: 10, offset: 20)).length, 5);
    });

    test('search finds file names (FTS5 or the LIKE fallback)', () async {
      await LibraryScanner(
        lib,
      ).scan([file('Inception 2010.mkv'), file('Matrix.mkv')]);
      expect((await lib.search('incep')).single.fileName, 'Inception 2010.mkv');
      expect(await lib.search('zzzz'), isEmpty);
      expect(await lib.search('   '), isEmpty);
    });

    test('subtitle text search jumps to the right moment', () async {
      await LibraryScanner(lib).scan([file('Movie.mkv')]);
      final id = (await lib.pageMedia()).single.id;
      final sf = await lib.addSubtitleFile(
        id,
        '/sdcard/Movie.srt',
        format: 'srt',
      );
      await lib.replaceCues(sf, [
        (startMs: 1000, endMs: 2000, text: 'Hello there'),
        (startMs: 5000, endMs: 6000, text: 'General Kenobi'),
      ]);
      final hits = await lib.searchSubtitles('kenobi');
      expect(hits.single.startMs, 5000);
      expect(hits.single.fileName, 'Movie.mkv');
    });

    test('resetLibrary clears only the library', () async {
      await LibraryScanner(lib).scan([file('a.mkv')]);
      await user.saveResume('key1', 5000, 100000);
      await lib.resetLibrary();
      expect(await lib.pageMedia(), isEmpty);
      expect((await user.resumeFor('key1'))?.positionMs, 5000);
    });
  });

  group('user data', () {
    test('resume: saves position, marks finished near the end', () async {
      await user.saveResume('k', 40000, 100000);
      expect((await user.resumeFor('k'))!.positionMs, 40000);
      await user.saveResume('k', 99000, 100000);
      final r = (await user.resumeFor('k'))!;
      expect(r.isFinished, isTrue);
      expect(r.positionMs, 0);
    });

    test('play count and history', () async {
      final id = await user.recordPlayStart('k', engine: 'media3');
      await user.recordPlayStart('k', engine: 'libvlc');
      await user.recordPlayEnd(id, 1234, completed: true);
      expect((await user.resumeFor('k'))!.playCount, 2);
      expect((await user.recentHistory()).length, 2);
    });

    test('watched ranges merge when they overlap or touch', () async {
      await user.addWatchedRange('k', 0, 10000);
      await user.addWatchedRange('k', 9000, 20000);
      await user.addWatchedRange('k', 21000, 30000); // 1 s gap -> merged
      await user.addWatchedRange('k', 60000, 70000);
      final r = await user.watchedRangesFor('k');
      expect(r.map((e) => [e.startMs, e.endMs]).toList(), [
        [0, 30000],
        [60000, 70000],
      ]);
    });

    test('profiles: file beats folder beats global, field by field', () async {
      await user.saveProfile(
        'global',
        '',
        const FileProfilesCompanion(speed: Value(1.0), volume: Value(0.5)),
      );
      await user.saveProfile(
        'folder',
        '/sdcard/Movies',
        const FileProfilesCompanion(speed: Value(1.25)),
      );
      await user.saveProfile(
        'file',
        'k',
        const FileProfilesCompanion(subtitleDelayMs: Value(500)),
      );
      final p = await user.effectiveProfile(
        mediaKey: 'k',
        folderPath: '/sdcard/Movies',
      );
      expect(p.subtitleDelayMs, 500);
      expect(p.speed, 1.25);
      expect(p.volume, 0.5);
    });

    test(
      'engine memory prefers engines that worked and flags ones that failed',
      () async {
        await user.recordEngineResult(
          'codec',
          'hevc|dts|mkv',
          'media3',
          false,
          errorCode: 'decoder',
        );
        await user.recordEngineResult('codec', 'hevc|dts|mkv', 'libvlc', true);
        await user.recordEngineResult('codec', 'hevc|dts|mkv', 'libvlc', true);
        expect(await user.goodEngines('codec', 'hevc|dts|mkv'), ['libvlc']);
        expect(await user.badEngines('codec', 'hevc|dts|mkv'), {'media3'});
      },
    );

    test('playlists keep order; favorites toggle; queue round-trips', () async {
      final pl = await user.createPlaylist('Trip');
      await user.addToPlaylist(pl, 'a');
      await user.addToPlaylist(pl, 'b');
      expect((await user.playlistItemsOf(pl)).map((i) => i.mediaKey), [
        'a',
        'b',
      ]);
      expect(await user.toggleFavorite('a'), isTrue);
      expect(await user.toggleFavorite('a'), isFalse);
      await user.saveQueue(['x', 'y', 'z']);
      expect(await user.loadQueue(), ['x', 'y', 'z']);
    });

    test('daily stats add up; streams track health', () async {
      await user.addWatchTime(1000);
      await user.addWatchTime(2500);
      expect((await user.lastDays(1)).single.totalWatchMs, 3500);
      final link = await user.saveStreamLink(
        'https://example.com/a.m3u8',
        title: 'A',
      );
      for (var i = 0; i < 3; i++) {
        await user.recordStreamResult(link, ok: false, error: 'timeout');
      }
      expect(await user.looksDead(link), isTrue);
      await user.recordStreamResult(link, ok: true, engine: 'libvlc');
      expect(await user.looksDead(link), isFalse);
    });
  });

  group('vault', () {
    test(
      'PIN and Recovery Key: verify, wrong guesses fail, reset works',
      () async {
        final vault = VaultDatabase(NativeDatabase.memory());
        addTearDown(vault.close);
        final auth = VaultAuth(vault, iterations: 1000);
        await auth.setPin('4821');
        expect(await auth.verifyPin('4821'), isTrue);
        expect(await auth.verifyPin('0000'), isFalse);
        final key = await auth.createRecoveryKey();
        expect(RegExp(r'^([A-Z2-9]{4}-){4}[A-Z2-9]{4}$').hasMatch(key), isTrue);
        expect(await auth.verifyRecoveryKey(key.toLowerCase()), isTrue);
        expect(
          await auth.verifyRecoveryKey('AAAA-AAAA-AAAA-AAAA-AAAA'),
          isFalse,
        );
        expect(await auth.resetPinWithRecoveryKey(key, '7777'), isTrue);
        expect(await auth.verifyPin('7777'), isTrue);
      },
    );

    test('owner profile starts empty (nothing hardcoded)', () async {
      final vault = VaultDatabase(NativeDatabase.memory());
      addTearDown(vault.close);
      expect(await vault.owner(), isNull);
      await vault.saveOwner(displayName: 'Test');
      expect((await vault.owner())!.displayName, 'Test');
    });
  });
}
