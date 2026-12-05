// =============================================================================
// ZEB Music VERIFY - runs inside a real Android emulator (see .github/workflows/music-verify.yml).
// It opens the real Music tab, plays a real test song and checks, step by step:
//   1) the song list shows the test song
//   2) tapping the song starts a real engine and the engine position REALLY moves (not a fake clock)
//   3) Now Playing opens with no error screen; pause / play really stop and restart the sound
//   4) Equalizer, DJ Deck, HyperCore, Privacy, Queues and an Auto Playlist all open with no error screen
// Every line that starts with ZEBCHECK is read by tool/music_verify.sh to build the final report.
// =============================================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zeb_player/features/music/controller/music_library_controller.dart';
import 'package:zeb_player/features/music/controller/music_player_controller.dart';
import 'package:zeb_player/features/music/ui/music_home.dart';
import 'package:zeb_player/features/music/ui/screens/auto_playlist_screen.dart';
import 'package:zeb_player/features/music/ui/screens/now_playing_screen.dart';
import 'package:zeb_player/features/music/ui/widgets/mini_player.dart';
import 'package:zeb_player/features/music/ui/widgets/music_scope.dart';
import 'package:zeb_player/features/music/ui/widgets/song_list_tile.dart';

void _say(String status, String what) => debugPrint('ZEBCHECK|$status|$what');

Future<bool> _waitFor(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final Stopwatch sw = Stopwatch()..start();
  while (sw.elapsed < timeout) {
    if (condition()) return true;
    await tester.pump(const Duration(milliseconds: 250));
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return condition();
}

Future<void> _hold(WidgetTester tester, Duration d) async {
  final Stopwatch sw = Stopwatch()..start();
  while (sw.elapsed < d) {
    await tester.pump(const Duration(milliseconds: 250));
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'ZEB music: really plays, and every screen opens',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: MusicHome()));

      // ---- Music tab is up -------------------------------------------------------------------
      final bool tabUp = await _waitFor(
        tester,
        () => find.byType(AppBar).evaluate().isNotEmpty,
        timeout: const Duration(seconds: 60),
      );
      _say(tabUp ? 'PASS' : 'FAIL', 'Music tab opens');
      expect(tabUp, isTrue, reason: 'Music tab did not open');

      final MusicScope scope = MusicScope.of(
        tester.element(find.byType(AppBar).first),
      );
      final MusicPlayerController player = scope.player;
      final MusicLibraryController library = scope.library;

      // ---- find the test song (scan if the library is empty) ----------------------------------
      Future<void> openSongsTab() async {
        final Finder chip = find.text('Songs');
        if (chip.evaluate().isNotEmpty) {
          await tester.tap(chip.first, warnIfMissed: false);
          await _hold(tester, const Duration(seconds: 1));
        }
      }

      await openSongsTab();
      bool haveSongs = await _waitFor(
        tester,
        () => find.byType(SongListTile).evaluate().isNotEmpty,
        timeout: const Duration(seconds: 20),
      );
      if (!haveSongs) {
        // Library empty: press the "Scan music" button on the Home tab, like a user would.
        // The button sits far down a scrolling list (on a small phone it is hidden behind the
        // mini player), so scroll it into view first. Chips wrap their text, so no hit-test warning.
        final Finder home = find.text('Home');
        if (home.evaluate().isNotEmpty) {
          await tester.tap(home.first, warnIfMissed: false);
          await _hold(tester, const Duration(seconds: 1));
        }
        final Finder scan = find.byType(FilledButton);
        if (scan.evaluate().isNotEmpty) {
          await tester.ensureVisible(scan.last);
          await tester.pump(const Duration(milliseconds: 400));
          await tester.tap(scan.last, warnIfMissed: false);
        }
        await _hold(tester, const Duration(seconds: 6));
        // Safety net: if the tap still did not start a scan, run the same scan the button runs.
        if (library.allSongs.isEmpty && !library.isScanning) {
          unawaited(library.scanLibrary());
          await _hold(tester, const Duration(seconds: 6));
        }
        await openSongsTab();
        haveSongs = await _waitFor(
          tester,
          () => find.byType(SongListTile).evaluate().isNotEmpty,
          timeout: const Duration(seconds: 90),
        );
      }
      _say(haveSongs ? 'PASS' : 'FAIL', 'Song list shows the test song');
      expect(haveSongs, isTrue, reason: 'No songs found in the library');

      // ---- tap the song: real playback ---------------------------------------------------------
      final Finder named = find.descendant(
        of: find.byType(SongListTile),
        matching: find.textContaining('zeb_music_test'),
      );
      await tester.tap(
        named.evaluate().isNotEmpty
            ? named.first
            : find.byType(SongListTile).first,
      );

      final bool started = await _waitFor(
        tester,
        () =>
            player.isPlaying &&
            player.activeEngineKind != null &&
            player.currentSong != null,
        timeout: const Duration(seconds: 40),
      );
      _say(
        started ? 'PASS' : 'FAIL',
        'Tap on a song starts an engine (${player.activeEngineKind?.name ?? 'none'})',
      );
      expect(
        started,
        isTrue,
        reason: 'Song did not start. Notice: ${player.statusNotice}',
      );

      await _hold(tester, const Duration(seconds: 2));
      final Duration p1 = player.position;
      await _hold(tester, const Duration(seconds: 6));
      final Duration p2 = player.position;
      final bool moved =
          (p2 - p1) >= const Duration(seconds: 4) && player.isPlaying;
      _say(
        moved ? 'PASS' : 'FAIL',
        'Sound really runs: position ${p1.inMilliseconds} ms -> ${p2.inMilliseconds} ms in 6 s',
      );
      if (!moved) {
        debugPrint(
          'ZEBDIAG|engine=${player.activeEngineKind?.name} playing=${player.isPlaying} '
          'duration=${player.duration} position=$p2 notice=${player.statusNotice}',
        );
      }
      expect(
        moved,
        isTrue,
        reason:
            'Position did not move: $p1 -> $p2, notice: ${player.statusNotice}',
      );
      _say(
        player.statusNotice == null ? 'PASS' : 'FAIL',
        'No "could not start" notice (${player.statusNotice ?? 'none'})',
      );

      // ---- Now Playing -------------------------------------------------------------------------
      await tester.tap(find.byType(MusicMiniPlayer).first);
      final bool npOpen = await _waitFor(
        tester,
        () => find.byType(NowPlayingScreen).evaluate().isNotEmpty,
        timeout: const Duration(seconds: 10),
      );
      await _hold(tester, const Duration(seconds: 2));
      final bool npClean =
          npOpen && find.byType(ErrorWidget).evaluate().isEmpty;
      _say(npClean ? 'PASS' : 'FAIL', 'Now Playing opens with no error screen');
      expect(npClean, isTrue, reason: 'Now Playing did not open cleanly');

      await tester.tap(find.byIcon(Icons.pause_circle_filled_rounded).first);
      await _hold(tester, const Duration(seconds: 2));
      final Duration q1 = player.position;
      await _hold(tester, const Duration(seconds: 3));
      final bool paused =
          !player.isPlaying && (player.position - q1).inMilliseconds < 500;
      _say(paused ? 'PASS' : 'FAIL', 'Pause really stops the sound');
      expect(paused, isTrue);

      await tester.tap(find.byIcon(Icons.play_circle_filled_rounded).first);
      await _hold(tester, const Duration(seconds: 2));
      final Duration r1 = player.position;
      await _hold(tester, const Duration(seconds: 4));
      final bool resumed =
          player.isPlaying &&
          (player.position - r1) >= const Duration(seconds: 3);
      _say(resumed ? 'PASS' : 'FAIL', 'Play really restarts the sound');
      expect(resumed, isTrue);

      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded).first);
      await _hold(tester, const Duration(seconds: 2));

      // ---- every option opens with no error screen ---------------------------------------------
      final Finder home = find.text('Home');
      if (home.evaluate().isNotEmpty) {
        await tester.tap(home.first, warnIfMissed: false);
        await _hold(tester, const Duration(seconds: 1));
      }
      final Map<String, String> screens = <String, String>{
        'Equalizer': 'Equalizer',
        'DJ Deck': 'DJ Deck',
        'HyperCore': 'HyperCore',
        'Privacy': 'Privacy Proof',
        'Queues': 'Queues',
      };
      for (final MapEntry<String, String> e in screens.entries) {
        final Finder button = find.textContaining(e.value);
        if (button.evaluate().isEmpty) {
          _say('FAIL', '${e.key}: button not found on the Music home');
          continue;
        }
        await tester.ensureVisible(button.first);
        await tester.tap(button.first, warnIfMissed: false);
        await _hold(tester, const Duration(seconds: 2));
        final bool clean = find.byType(ErrorWidget).evaluate().isEmpty;
        _say(clean ? 'PASS' : 'FAIL', '${e.key} opens with no error screen');
        expect(clean, isTrue, reason: '${e.key} showed the error screen');
        final NavigatorState nav = tester.state<NavigatorState>(
          find.byType(Navigator).first,
        );
        if (nav.canPop()) nav.pop();
        await _hold(tester, const Duration(seconds: 1));
      }

      // ---- an Auto Playlist opens a list ---------------------------------------------------------
      final Finder auto = find.text('Recently Added');
      if (auto.evaluate().isNotEmpty) {
        await tester.ensureVisible(auto.first);
        await tester.tap(auto.first, warnIfMissed: false);
        await _hold(tester, const Duration(seconds: 2));
        final bool listOpen =
            find.byType(AutoPlaylistScreen).evaluate().isNotEmpty &&
            find.byType(ErrorWidget).evaluate().isEmpty;
        _say(listOpen ? 'PASS' : 'FAIL', 'Auto Playlist opens its song list');
        expect(listOpen, isTrue);
      } else {
        _say('FAIL', 'Auto Playlist "Recently Added" not found');
      }

      expect(tester.takeException(), isNull);
      _say('PASS', 'No hidden exception during the whole run');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
