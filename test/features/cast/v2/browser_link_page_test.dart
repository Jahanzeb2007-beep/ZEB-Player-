import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/browser_link_page.dart';

void main() {
  test('HTML uses local video controls', () {
    expect(browserPlayerHtml, contains('<video'));
    expect(browserPlayerHtml, isNot(contains('https://')));
  });
}
