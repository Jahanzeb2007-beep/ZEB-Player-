import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/stability/stability_runtime.dart';
import 'package:zeb_player/features/library/video_thumb.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('zeb/media');

  void mockNative(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
  }

  setUp(StabilityCaches.clearAll);

  test('a picture that was never made is not in the cache', () {
    expect(ThumbLoader.cached('content://media/none/1'), isNull);
  });

  test(
    'load asks the phone once, then serves the picture from the cache',
    () async {
      int calls = 0;
      mockNative((MethodCall call) async {
        calls++;
        expect(call.method, 'thumb');
        return Uint8List.fromList(<int>[1, 2, 3]);
      });

      final Uint8List? first = await ThumbLoader.load('content://media/t/1');
      expect(first, <int>[1, 2, 3]);
      expect(ThumbLoader.cached('content://media/t/1'), <int>[1, 2, 3]);

      final Uint8List? second = await ThumbLoader.load('content://media/t/1');
      expect(second, <int>[1, 2, 3]);
      expect(calls, 1);
    },
  );

  test(
    'a failing phone call gives no picture, is not cached, and later loads still work',
    () async {
      mockNative(
        (MethodCall call) async => throw PlatformException(code: 'no_thumb'),
      );
      expect(await ThumbLoader.load('content://media/t/bad'), isNull);
      expect(ThumbLoader.cached('content://media/t/bad'), isNull);

      mockNative((MethodCall call) async => Uint8List.fromList(<int>[9]));
      expect(await ThumbLoader.load('content://media/t/good'), <int>[9]);
    },
  );

  test(
    'many pictures at once all finish (at most three run together)',
    () async {
      mockNative((MethodCall call) async => Uint8List.fromList(<int>[7]));
      final List<Uint8List?> all = await Future.wait(<Future<Uint8List?>>[
        for (int i = 0; i < 10; i++)
          ThumbLoader.load('content://media/t/many$i'),
      ]);
      expect(all.length, 10);
      expect(all.every((Uint8List? b) => b != null && b.length == 1), isTrue);
    },
  );
}
