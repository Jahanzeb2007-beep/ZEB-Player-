import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/dlna_discovery.dart';

void main() {
  test('search target is renderer v1', () {
    expect(DlnaDiscovery.searchTarget, contains('MediaRenderer:1'));
  });
}
