import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/video_denoise/video_denoise_settings.dart';

void main() {
  test('denoise filter uses lavfi hqdn3d', () {
    final f = const VideoDenoiseSettings(enabled: true).mpvFilter;
    expect(f.startsWith('lavfi=[hqdn3d='), isTrue);
  });

  test('strength stays within safe limits', () {
    final f = const VideoDenoiseSettings(
      enabled: true,
      strength: 100,
      quality: VideoDenoiseQuality.detail,
    ).mpvFilter;
    final v = f
        .substring('lavfi=[hqdn3d='.length, f.length - 1)
        .split(':')
        .map(double.parse)
        .toList();
    expect(v[0] <= 4.6 && v[1] <= 6.3 && v[2] <= 9.2 && v[3] <= 13.5, isTrue);
  });
}
