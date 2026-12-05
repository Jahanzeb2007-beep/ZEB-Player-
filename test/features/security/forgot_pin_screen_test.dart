import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/data/services/vault_auth.dart';
import 'package:zeb_player/features/security/forgot_pin_screen.dart';

/// Never reached in these tests: the screen must stop wrong input before it asks VaultAuth anything.
class _NeverCalledAuth implements VaultAuth {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError(
    'VaultAuth must not be called: ${invocation.memberName}',
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ForgotPinScreen(auth: _NeverCalledAuth(), languageCode: 'en'),
    ),
  );
  await tester.pump();
}

Future<void> _fill(
  WidgetTester tester,
  String key,
  String pin,
  String confirm,
) async {
  final Finder fields = find.byType(TextField);
  await tester.enterText(fields.at(0), key);
  await tester.enterText(fields.at(1), pin);
  await tester.enterText(fields.at(2), confirm);
  await tester.tap(find.widgetWithText(FilledButton, 'Reset PIN'));
  await tester.pump();
}

void main() {
  testWidgets('shows the three fields and the PIN rule', (
    WidgetTester tester,
  ) async {
    await _open(tester);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Reset PIN with Recovery Key'), findsOneWidget);
  });

  testWidgets('a weak PIN (all same digits) is refused with the rule text', (
    WidgetTester tester,
  ) async {
    await _open(tester);
    await _fill(tester, 'ABCD-EFGH', '1111', '1111');
    expect(
      find.text('Could not reset the PIN. Please try again.'),
      findsNothing,
    );
    expect(
      find.textContaining('avoid identical or sequential digits'),
      findsWidgets,
    );
  });

  testWidgets('two different PINs are refused', (WidgetTester tester) async {
    await _open(tester);
    await _fill(tester, 'ABCD-EFGH', '7391', '7392');
    expect(find.text('The PINs do not match.'), findsOneWidget);
  });
}
