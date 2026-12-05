import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/dlna_session.dart';

void main() {
  test('formats time', () {
    expect(DlnaTime.format(const Duration(seconds: 5)), '00:00:05');
  });
}
