import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';
import 'package:zeb_player/features/music/domain/services/artwork_cache.dart';
import 'package:zeb_player/features/music/domain/services/queue_manager.dart';
import 'package:zeb_player/features/music/ui/widgets/music_scope.dart';
import 'package:zeb_player/features/music/ui/widgets/song_list_tile.dart';
import 'package:zeb_player/features/music/ui/widgets/waveform_seekbar.dart';

SongItem _song(
        {String title = 'Song One',
        bool lossless = false,
        bool hidden = false}) =>
    SongItem(
      mediaKey: 'k1',
      uri: '',
      path: '',
      fileName: lossless ? 'one.flac' : 'one.mp3',
      folderPath: '',
      folderName: '',
      title: title,
      artist: 'Artist A',
      durationMs: 185000,
      isLossless: lossless,
      isHidden: hidden,
    );

void main() {
  group('formatDurationMs (music_scope.dart)', () {
    test('shows minutes and seconds', () {
      expect(formatDurationMs(0), '0:00');
      expect(formatDurationMs(-5), '0:00');
      expect(formatDurationMs(5000), '0:05');
      expect(formatDurationMs(185000), '3:05');
    });

    test('adds hours only when needed', () {
      expect(formatDurationMs(3600000), '1:00:00');
      expect(formatDurationMs(3725000), '1:02:05');
    });
  });

  group('WaveformSeekBar (waveform_seekbar.dart)', () {
    Future<List<Duration>> tapMiddle(WidgetTester t, List<double> peaks) async {
      final List<Duration> seeks = <Duration>[];
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              child: WaveformSeekBar(
                position: Duration.zero,
                duration: const Duration(seconds: 100),
                peaks: peaks,
                abLoop: const AbLoopState(),
                bookmarks: const <SongBookmark>[],
                onSeek: seeks.add,
              ),
            ),
          ),
        ),
      ));
      await t.tapAt(t.getCenter(find.byType(WaveformSeekBar)));
      await t.pump();
      return seeks;
    }

    testWidgets('without a waveform it is a plain slider that seeks',
        (WidgetTester t) async {
      final List<Duration> seeks = await tapMiddle(t, const <double>[]);
      expect(find.byType(Slider), findsOneWidget);
      expect(seeks, isNotEmpty);
      expect(seeks.last.inMilliseconds, closeTo(50000, 3000));
    });

    testWidgets('with a waveform, tapping the middle seeks to the middle',
        (WidgetTester t) async {
      final List<Duration> seeks = await tapMiddle(
          t, List<double>.generate(60, (int i) => (i % 10) / 10));
      expect(find.byType(Slider), findsNothing);
      expect(seeks, hasLength(1));
      expect(seeks.single.inMilliseconds, closeTo(50000, 1500));
    });
  });

  group('SongListTile (song_list_tile.dart)', () {
    final List<String> calls = <String>[];

    Widget tile(SongItem song, {bool current = false}) => MaterialApp(
          home: Scaffold(
            body: SongListTile(
              song: song,
              cache: ArtworkThumbnailCache(),
              isCurrent: current,
              onTap: () => calls.add('tap'),
              onPlayNext: () => calls.add('next'),
              onAddToQueue: () => calls.add('queue'),
              onPickPlaylists: () => calls.add('playlists'),
              onEditTags: () => calls.add('tags'),
              onShowInfo: () => calls.add('info'),
              onToggleHidden: () => calls.add('hide'),
              onMoveToVault: () => calls.add('vault'),
              onDelete: () => calls.add('delete'),
            ),
          ),
        );

    setUp(calls.clear);

    testWidgets('shows the title, artist and length, and taps through',
        (WidgetTester t) async {
      await t.pumpWidget(tile(_song()));
      await t.pump();
      expect(find.text('Song One'), findsOneWidget);
      expect(find.text('Artist A · 3:05'), findsOneWidget);
      await t.tap(find.text('Song One'));
      expect(calls, <String>['tap']);
    });

    testWidgets('a lossless song shows its format', (WidgetTester t) async {
      await t.pumpWidget(tile(_song(lossless: true)));
      await t.pump();
      expect(find.text('FLAC'), findsOneWidget);
    });

    testWidgets('the menu reaches every action', (WidgetTester t) async {
      const Map<String, String> menu = <String, String>{
        'Play next': 'next',
        'Add to queue': 'queue',
        'Hide song': 'hide',
        'Move to Encrypted Vault': 'vault',
        'Delete file': 'delete',
      };
      for (final MapEntry<String, String> e in menu.entries) {
        calls.clear();
        await t.pumpWidget(tile(_song()));
        await t.pump();
        await t.tap(find.byIcon(Icons.more_vert_rounded));
        await t.pumpAndSettle();
        await t.tap(find.text(e.key));
        await t.pumpAndSettle();
        expect(calls, <String>[e.value], reason: e.key);
      }
    });
  });
}
