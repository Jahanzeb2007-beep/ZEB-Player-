import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/dlna_didl.dart';

void main() {
  test('escapes metadata', () {
    expect(
      DlnaDidl.item(
        const DidlItem(id: 'x', title: 'A & B', url: 'http://x/?a=1&b=2'),
      ),
      contains('A &amp; B'),
    );
  });
}
