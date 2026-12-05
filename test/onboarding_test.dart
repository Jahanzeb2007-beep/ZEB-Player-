import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/onboarding/onboarding_text.dart';
import 'package:zeb_player/features/onboarding/storage_choices.dart';

void main() {
  test('SD card exclusion matches only paths inside the card', () {
    const ex = ['/storage/1A2B-3C4D'];
    expect(isInExcludedRoot('/storage/1A2B-3C4D/Movies/a.mp4', ex), isTrue);
    expect(
      isInExcludedRoot('/storage/1A2B-3C4D', ex),
      isFalse,
    ); // the folder itself is not a file
    expect(
      isInExcludedRoot('/storage/1A2B-3C4D2/Movies/a.mp4', ex),
      isFalse,
    ); // similar name
    expect(isInExcludedRoot('/storage/emulated/0/Movies/a.mp4', ex), isFalse);
    expect(
      isInExcludedRoot('/storage/emulated/0/Movies/a.mp4', const []),
      isFalse,
    );
    expect(isInExcludedRoot('/x/a.mp4', const ['']), isFalse);
  });

  test('first-run text exists in every language and falls back to English', () {
    for (final l in [...OnboardingText.langs, 'xx']) {
      for (final s in [
        OnboardingText.welcome(l),
        OnboardingText.skip(l),
        OnboardingText.next(l),
        OnboardingText.done(l),
        OnboardingText.ok(l),
        OnboardingText.no(l),
        OnboardingText.yes(l),
        OnboardingText.permTitle(l),
        OnboardingText.permSub(l),
        OnboardingText.permNone(l),
        OnboardingText.permMedia(l),
        OnboardingText.permAll(l),
        OnboardingText.allTitle(l),
        OnboardingText.allBody(l),
        OnboardingText.allGranted(l),
        OnboardingText.allNotYet(l),
        OnboardingText.sdTitle(l),
        OnboardingText.sdBody(l, 'SD'),
        OnboardingText.themeTitle(l),
        OnboardingText.themeSub(l),
      ]) {
        expect(s.trim().isNotEmpty, isTrue, reason: l);
      }
    }
    expect(OnboardingText.welcome('xx'), OnboardingText.welcome('en'));
    expect(OnboardingText.sdBody('en', 'SD card'), contains('SD card'));
  });
}
