import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/engines/audio_fx.dart';
import 'package:zeb_player/features/audio/audio_studio_panel.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('the Clear-loud limiter is on until the user turns it off', () async {
    expect(const AudioFx().limiter, isTrue);
    expect((await AudioFx.load()).limiter, isTrue);
  });

  test(
    'turning the limiter off is saved and read back after a restart',
    () async {
      await const AudioFx().copyWith(limiter: false).save();
      final SharedPreferences p = await SharedPreferences.getInstance();
      expect(p.getBool('fx_limiter'), isFalse);
      expect((await AudioFx.load()).limiter, isFalse);

      await (await AudioFx.load()).copyWith(limiter: true).save();
      expect((await AudioFx.load()).limiter, isTrue);
    },
  );

  test('the limiter is part of the sound filter only while it is on', () {
    const AudioFx loud = AudioFx(boost: 200);
    expect(loud.filter, contains('alimiter'));
    expect(loud.copyWith(limiter: false).filter, isNot(contains('alimiter')));
  });

  testWidgets('the Clear-loud limiter switch flips and asks to save', (
    WidgetTester t,
  ) async {
    t.view.physicalSize = const Size(900, 3000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    AudioFx fx = const AudioFx();
    int commits = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter set) => ListView(
              children: audioStudioControls(
                fx: fx,
                lang: 'en',
                onChange: (AudioFx n) => set(() => fx = n),
                onCommit: () => commits++,
              ),
            ),
          ),
        ),
      ),
    );

    final Finder tile = find.widgetWithText(
      SwitchListTile,
      'Clear-loud limiter',
    );
    expect(tile, findsOneWidget);
    expect(t.widget<SwitchListTile>(tile).value, isTrue);

    await t.tap(find.descendant(of: tile, matching: find.byType(Switch)));
    await t.pump();

    expect(fx.limiter, isFalse);
    expect(commits, 1);
    expect(t.widget<SwitchListTile>(tile).value, isFalse);
  });
}
