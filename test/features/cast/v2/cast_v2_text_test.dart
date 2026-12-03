import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_text.dart';

void main() {
  test('language fallback', () {
    expect(castV2String('cast', language: 'xx'), 'Cast');
    expect(castV2String('cast', language: 'ur'), 'کاسٹ');
  });
}
