import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/format_doctor.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';

void main() {
  test('rejects risky 10-bit HEVC', () {
    expect(
        const FormatDoctor()
            .diagnose(const MediaFacts(videoCodec: 'hevc', bitDepth: 10))
            .path,
        FormatPath.incompatible);
  });
}
