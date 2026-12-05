import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/live/player_error_panel.dart';

// Tests the error screen on its own. The real YouTube player needs a phone's web view, so the two
// player pages themselves can only be tried on a device (see docs/LIVE_CHANNELS.md).
// The phone's supported languages must be listed, otherwise MaterialApp falls back to English
// and the Hindi test could never see Hindi. The box is tall enough that all buttons are on screen.
Widget _wrap(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  supportedLocales: const <Locale>[Locale('en'), Locale('hi')],
  home: Scaffold(body: SizedBox(width: 400, height: 700, child: child)),
);

void main() {
  testWidgets('shows the message and the three buttons, and they work', (
    tester,
  ) async {
    var retried = 0;
    var next = 0;
    await tester.pumpWidget(
      _wrap(
        PlayerErrorPanel(
          link: 'https://www.youtube.com/watch?v=AAAAAAAAAAA',
          code: 'YoutubeError.notEmbeddable',
          onRetry: () => retried++,
          onNext: () => next++,
        ),
      ),
    );
    expect(find.text('This video could not be played here'), findsOneWidget);
    expect(find.text('YoutubeError.notEmbeddable'), findsOneWidget);
    expect(find.text('Copy YouTube link'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.tap(find.text('Next live channel'));
    expect(retried, 1);
    expect(next, 1);
  });

  testWidgets('no Next button when there is no other channel', (tester) async {
    await tester.pumpWidget(
      _wrap(PlayerErrorPanel(link: 'x', onRetry: () {})),
    );
    expect(find.text('Next live channel'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('Hindi text is used on a Hindi phone', (tester) async {
    await tester.pumpWidget(
      _wrap(
        PlayerErrorPanel(link: 'x', onRetry: () {}),
        locale: const Locale('hi'),
      ),
    );
    expect(find.text('यह वीडियो यहाँ नहीं चल सका'), findsOneWidget);
  });
}
