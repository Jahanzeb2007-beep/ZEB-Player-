import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/enhance/video_enhance_settings.dart';

void main() {
  test('disabled gives empty filter', () {
    expect(const VideoEnhanceSettings().toMpvFilter(), '');
  });

  test('enabled builds lavfi chain with eq and unsharp', () {
    final f = const VideoEnhanceSettings(
      enabled: true,
      sharpness: 25,
    ).toMpvFilter()!;
    expect(f.startsWith('lavfi=[eq='), isTrue);
    expect(f.contains('unsharp='), isTrue);
  });

  test('zero sharpness skips unsharp', () {
    final f = const VideoEnhanceSettings(enabled: true).toMpvFilter()!;
    expect(f.contains('unsharp'), isFalse);
  });
}
