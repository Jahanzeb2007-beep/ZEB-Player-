import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/music/ui/music_home.dart';

const List<String> _channels = <String>[
  'zeb/biometric',
  'zeb/cast',
  'zeb/cast_remux',
  'zeb/cast_remux/events',
  'zeb/light',
  'zeb/media',
  'zeb/music',
  'zeb/music/events',
  'zeb/native_engine',
  'zeb/orientation',
  'zeb/remote',
  'zeb/smart',
  'zeb/smart_events',
  'zeb/system',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    for (final String c in _channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel(c),
            (MethodCall call) async => null,
          );
    }
  });

  testWidgets('ZEB Music home opens on a brand-new install without errors', (
    WidgetTester t,
  ) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);

    await t.pumpWidget(const MaterialApp(home: MusicHome()));
    for (int i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    await t.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pump(const Duration(milliseconds: 120));

    expect(t.takeException(), isNull);
    expect(find.byType(MusicHome), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);

    // Close it and let anything it started finish.
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
  });
}
