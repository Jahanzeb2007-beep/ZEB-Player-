import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/player_engine.dart' show ChapterInfo;
import 'package:zeb_player/features/player/seek_preview.dart';

/// The seek bar shows a preview bubble only while the finger is down, and chapter marks
/// never break it. The phone's picture call is answered with "no picture".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('zeb/media'),
          (MethodCall call) async => null,
        );
  });

  Widget bar(
    List<double> moves, {
    List<ChapterInfo> chapters = const <ChapterInfo>[],
  }) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          child: SeekPreviewSlider(
            uri: 'content://test/1',
            max: 60000,
            value: 0,
            chapters: chapters,
            onChanged: (double v) => moves.add(v),
          ),
        ),
      ),
    ),
  );

  testWidgets(
    'no bubble at rest; bubble while dragging; gone after letting go',
    (WidgetTester t) async {
      final List<double> moves = <double>[];
      await t.pumpWidget(
        bar(
          moves,
          chapters: const <ChapterInfo>[
            ChapterInfo(title: 'Opening', start: Duration.zero),
            ChapterInfo(title: 'Middle', start: Duration(seconds: 30)),
          ],
        ),
      );
      expect(find.byType(Slider), findsOneWidget);
      expect(find.byIcon(Icons.movie_outlined), findsNothing);

      final TestGesture g = await t.startGesture(
        t.getCenter(find.byType(Slider)),
      );
      await g.moveBy(const Offset(40, 0));
      await t.pump();
      expect(find.byIcon(Icons.movie_outlined), findsOneWidget);
      expect(moves, isNotEmpty);

      await g.up();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.movie_outlined), findsNothing);
      expect(t.takeException(), isNull);

      // Close it so the quiet background timer is cancelled.
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 1));
    },
  );

  test('ChapterInfo keeps its title and start', () {
    const ChapterInfo c = ChapterInfo(
      title: 'Intro',
      start: Duration(seconds: 5),
    );
    expect(c.title, 'Intro');
    expect(c.start, const Duration(seconds: 5));
  });
}
