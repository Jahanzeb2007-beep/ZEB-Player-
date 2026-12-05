import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/branding/zeb_logo.dart';
import 'package:zeb_player/core/legal/privacy_policy.dart';
import 'package:zeb_player/core/security/secure_screen.dart';
import 'package:zeb_player/core/theme/zeb_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ZEB theme builds a light and a dark theme', () {
    expect(ZebTheme.light().brightness, Brightness.light);
    expect(ZebTheme.dark().brightness, Brightness.dark);
    expect(ZebColors.splashBackground, const Color(0xFF0E0B3D));
  });

  test('privacy policy has an ISO "last updated" date', () {
    expect(
      PrivacyPolicyScreen.lastUpdated,
      matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')),
    );
  });

  test(
    'SecureScreen is reference counted: on at the first screen, off after the last',
    () async {
      const MethodChannel channel = MethodChannel('zeb/system');
      final List<Object?> calls = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'secure')
              calls.add((call.arguments as Map<Object?, Object?>)['on']);
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      await SecureScreen.acquire();
      await SecureScreen.acquire();
      expect(calls, <Object?>[
        true,
      ]); // the second screen does not switch it again
      await SecureScreen.release();
      expect(calls, <Object?>[true]); // one private screen is still open
      await SecureScreen.release();
      expect(calls, <Object?>[true, false]);
      await SecureScreen.release(); // extra release is ignored
      expect(calls, <Object?>[true, false]);
    },
  );

  testWidgets('ZEB logo draws at the requested size', (WidgetTester t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: ZebLogo(size: 48))),
      ),
    );
    expect(t.getSize(find.byType(ZebLogo)), const Size(48, 48));
  });
}
