import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/security/biometric_vault_auth.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('zeb/biometric');

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test('without the phone (no native side) it is off and safe', () async {
    final BiometricVaultAuth auth = BiometricVaultAuth();
    expect(await auth.isAvailable, isFalse);
    expect(await auth.authenticate(), isFalse);
    expect(await auth.enable(), isFalse);
    expect(await auth.isEnabled, isFalse);
  });

  test(
    'enabling needs a successful system prompt, then it is saved; disable removes it',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async => true);
      final BiometricVaultAuth auth = BiometricVaultAuth();
      expect(await auth.enable(), isTrue);
      expect(await auth.isEnabled, isTrue);
      await auth.disable();
      expect(await auth.isEnabled, isFalse);
    },
  );

  test('a refused prompt never enables it', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (MethodCall call) async => call.method == 'isAvailable',
        );
    final BiometricVaultAuth auth = BiometricVaultAuth();
    expect(await auth.enable(), isFalse);
    expect(await auth.isEnabled, isFalse);
  });
}
