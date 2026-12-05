import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/roku_ecp_session.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';

void main() {
  test('does not advertise unsupported seek', () {
    final r = RokuEcpSession(
      const TvDevice(id: 'r', name: 'Roku', host: '127.0.0.1'),
    );
    expect(r.capabilities.contains(TvCapability.seek), false);
    unawaited(r.dispose());
  });
}
