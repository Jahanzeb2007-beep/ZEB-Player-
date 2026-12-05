import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/music/controller/music_library_controller.dart';
import 'package:zeb_player/features/music/controller/music_player_controller.dart';
import 'package:zeb_player/features/music/ui/screens/car_mode_screen.dart';
import 'package:zeb_player/features/music/ui/screens/dj_deck_screen.dart';
import 'package:zeb_player/features/music/ui/screens/hyper_core_screen.dart';
import 'package:zeb_player/features/music/ui/screens/privacy_trust_screen.dart';
import 'package:zeb_player/features/music/ui/screens/queues_screen.dart';
import 'package:zeb_player/features/music/ui/widgets/music_scope.dart';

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

/// Opens each ZEB Music screen with an empty library and nothing playing (the state of a
/// brand-new install) and checks that it draws without any error.
void main() {
  late MusicLibraryController library;
  late MusicPlayerController player;

  setUp(() {
    // The test machine has no phone: answer every native channel with "nothing" so no
    // MissingPluginException escapes, exactly like music_home_test.dart does.
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    for (final String c in _channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel(c),
            (MethodCall call) async => null,
          );
    }
    library = MusicLibraryController();
    player = MusicPlayerController(library: library);
  });

  tearDown(() {
    player.dispose();
    library.dispose();
  });

  Future<void> open(WidgetTester t, Widget screen) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: MusicScope(library: library, player: player, child: screen),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
  }

  // Close the screen first so nothing still listens when the controllers are disposed.
  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('Car Mode shows that nothing is playing', (WidgetTester t) async {
    await open(t, const CarModeScreen());
    expect(t.takeException(), isNull);
    expect(find.text('Car Mode'), findsOneWidget);
    expect(find.text('Nothing playing'), findsOneWidget);
    await close(t);
  });

  testWidgets('Queues opens with the one default queue', (
    WidgetTester t,
  ) async {
    await open(t, const QueuesScreen());
    expect(t.takeException(), isNull);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.textContaining('(1/20)'), findsOneWidget);
    await close(t);
  });

  testWidgets('Privacy proof opens and shows the network counter', (
    WidgetTester t,
  ) async {
    await open(t, const PrivacyTrustScreen());
    expect(t.takeException(), isNull);
    expect(
      find.textContaining('Network Requests Made by ZEB Music'),
      findsOneWidget,
    );
    await close(t);
  });

  testWidgets('HyperCore opens', (WidgetTester t) async {
    await open(t, const HyperCoreScreen());
    expect(t.takeException(), isNull);
    expect(find.text('ZEB HyperCore Engine'), findsOneWidget);
    await close(t);
  });

  testWidgets('DJ deck opens', (WidgetTester t) async {
    await open(t, const DjDeckScreen());
    expect(t.takeException(), isNull);
    expect(find.text('Dual-Deck DJ & Smooth Flow'), findsOneWidget);
    await close(t);
  });
}
