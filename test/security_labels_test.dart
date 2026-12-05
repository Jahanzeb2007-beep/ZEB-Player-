import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/security/security_labels.dart';

void main() {
  for (final code in ['en', 'ur', 'hi', 'fr']) {
    test(
      'PIN labels for $code are complete and keep the {time} placeholder',
      () {
        final l = pinGateLabelsFor(code);
        expect(l.tooManyAttempts.contains('{time}'), isTrue);
        for (final s in [
          l.createPinTitle,
          l.confirmPinTitle,
          l.enterPinTitle,
          l.wrongPin,
          l.recoveryKeyTitle,
          l.recoveryKeyWarning,
          l.copy,
          l.done,
          l.forgotPin,
          l.genericError,
        ]) {
          expect(s.trim().isNotEmpty, isTrue);
        }
      },
    );

    test('Owner Info labels for $code are complete', () {
      final l = ownerInfoLabelsFor(code);
      for (final s in [
        l.title,
        l.name,
        l.phone1,
        l.phone2,
        l.dateOfBirth,
        l.maskedId,
        l.notes,
        l.edit,
        l.save,
        l.cancel,
        l.retry,
        l.saved,
        l.notProvided,
        l.privacyNote,
        l.saveError,
        l.loadError,
      ]) {
        expect(s.trim().isNotEmpty, isTrue);
      }
    });
  }

  test('unknown language falls back to English', () {
    expect(ownerInfoLabelsFor('fr').title, 'Owner Information');
    expect(pinGateLabelsFor('fr').createPinTitle, 'Create PIN');
  });
}
