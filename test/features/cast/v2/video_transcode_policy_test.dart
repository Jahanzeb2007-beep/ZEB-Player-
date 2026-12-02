import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_transcode_wrapper.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';
import 'package:zeb_player/features/cast/v2/video_transcode_policy.dart';

void main() {
  const policy = VideoTranscodePolicy();

  const encoderAvailable = TranscodeCapabilities(
    h264Encoder: true,
    hardware: true,
    maxEncodeHeight: 2160,
  );

  const noEncoder = TranscodeCapabilities.none();

  MediaFacts facts({
    String? codec,
    int? bitDepth,
    int? height,
  }) {
    return MediaFacts(
      videoCodec: codec,
      bitDepth: bitDepth,
      height: height,
    );
  }

  group('VideoTranscodePolicy', () {
    test('does not transcode when no H.264 encoder is available', () {
      final plan = policy.decide(
        facts: facts(codec: 'av1', bitDepth: 10, height: 1080),
        failedCodecs: const [],
        caps: noEncoder,
      );

      expect(plan.needed, isFalse);
      expect(plan.reason, isNotEmpty);
    });

    test('does not transcode H.264', () {
      for (final codec in ['h264', 'avc', 'AVC1']) {
        final plan = policy.decide(
          facts: facts(codec: codec, bitDepth: 10, height: 1080),
          failedCodecs: [codec],
          caps: encoderAvailable,
        );

        expect(plan.needed, isFalse, reason: codec);
        expect(plan.reason, isNotEmpty);
      }
    });

    test('transcodes AV1', () {
      final plan = policy.decide(
        facts: facts(codec: 'av1', height: 1080),
        failedCodecs: const [],
        caps: encoderAvailable,
      );

      expect(plan.needed, isTrue);
      expect(plan.reason, contains('AV1'));
      expect(plan.maxHeight, 1080);
      expect(plan.videoBitrate, 6000000);
    });

    test('transcodes HEVC when bit depth is greater than 8', () {
      for (final codec in ['hevc', 'h265']) {
        final plan = policy.decide(
          facts: facts(codec: codec, bitDepth: 10, height: 1080),
          failedCodecs: const [],
          caps: encoderAvailable,
        );

        expect(plan.needed, isTrue, reason: codec);
        expect(plan.reason, contains('high-bit-depth'));
      }
    });

    test('does not transcode 8-bit HEVC unless it previously failed', () {
      final plan = policy.decide(
        facts: facts(codec: 'hevc', bitDepth: 8, height: 1080),
        failedCodecs: const [],
        caps: encoderAvailable,
      );

      expect(plan.needed, isFalse);
      expect(plan.reason, isNotEmpty);
    });

    test('transcodes codecs listed in failedCodecs case-insensitively', () {
      final plan = policy.decide(
        facts: facts(codec: 'vp9', height: 720),
        failedCodecs: const ['VP9'],
        caps: encoderAvailable,
      );

      expect(plan.needed, isTrue);
      expect(plan.reason, contains('previously failed'));
    });

    test('does not transcode an unlisted codec', () {
      final plan = policy.decide(
        facts: facts(codec: 'vp9', height: 720),
        failedCodecs: const ['av1', 'hevc'],
        caps: encoderAvailable,
      );

      expect(plan.needed, isFalse);
      expect(plan.reason, isNotEmpty);
    });

    test('uses 1080 when source height is null', () {
      final plan = policy.decide(
        facts: facts(codec: 'av1'),
        failedCodecs: const [],
        caps: encoderAvailable,
      );

      expect(plan.needed, isTrue);
      expect(plan.maxHeight, 1080);
      expect(plan.videoBitrate, 6000000);
    });

    test('limits max height to source height and encoder capability', () {
      final plan = policy.decide(
        facts: facts(codec: 'av1', height: 2160),
        failedCodecs: const [],
        caps: const TranscodeCapabilities(
          h264Encoder: true,
          hardware: false,
          maxEncodeHeight: 720,
        ),
      );

      expect(plan.needed, isTrue);
      expect(plan.maxHeight, 720);
      expect(plan.videoBitrate, 3500000);
    });

    test('uses source height when it is below 1080', () {
      final plan = policy.decide(
        facts: facts(codec: 'av1', height: 480),
        failedCodecs: const [],
        caps: encoderAvailable,
      );

      expect(plan.maxHeight, 480);
      expect(plan.videoBitrate, 1500000);
    });

    test('selects bitrate thresholds for 480p, 720p and above', () {
      final cases = <int, int>{
        360: 1500000,
        480: 1500000,
        481: 3500000,
        720: 3500000,
        721: 6000000,
        1080: 6000000,
      };

      for (final entry in cases.entries) {
        final plan = policy.decide(
          facts: facts(codec: 'av1', height: entry.key),
          failedCodecs: const [],
          caps: encoderAvailable,
        );

        expect(
          plan.videoBitrate,
          entry.value,
          reason: 'Height ${entry.key}',
        );
      }
    });

    test('uses maxEncodeHeight only when it is greater than zero', () {
      final plan = policy.decide(
        facts: facts(codec: 'av1', height: 1080),
        failedCodecs: const [],
        caps: const TranscodeCapabilities(
          h264Encoder: true,
          hardware: false,
          maxEncodeHeight: 0,
        ),
      );

      expect(plan.maxHeight, 1080);
    });

    test('provides a reason when transcoding is required or skipped', () {
      final required = policy.decide(
        facts: facts(codec: 'av1'),
        failedCodecs: const [],
        caps: encoderAvailable,
      );
      final skipped = policy.decide(
        facts: facts(codec: 'vp9'),
        failedCodecs: const [],
        caps: encoderAvailable,
      );

      expect(required.reason.trim(), isNotEmpty);
      expect(skipped.reason.trim(), isNotEmpty);
    });
  });
}
