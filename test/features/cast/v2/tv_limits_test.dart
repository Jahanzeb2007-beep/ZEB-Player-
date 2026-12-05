import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_transcode_wrapper.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';
import 'package:zeb_player/features/cast/v2/format_doctor.dart';
import 'package:zeb_player/features/cast/v2/video_transcode_policy.dart';
import 'package:zeb_player/features/streaming/stream_cast.dart';

void main() {
  const policy = VideoTranscodePolicy();
  const caps = TranscodeCapabilities(
    h264Encoder: true,
    hardware: true,
    maxEncodeHeight: 2160,
  );
  const lowTv = TvLimits(
    videoCodecs: <String>{'h264', 'mpeg4'},
    maxHeight: 720,
    maxBitDepth: 8,
  );
  const highTv = TvLimits(
    videoCodecs: <String>{'h264', 'hevc', 'vp9', 'av1'},
    maxHeight: 2160,
    maxBitDepth: 10,
  );

  group('TvLimits', () {
    test('fits: codec, bit depth and size', () {
      expect(
        lowTv.fits(
          const MediaFacts(videoCodec: 'h264', height: 480, bitDepth: 8),
        ),
        isTrue,
      );
      expect(
        lowTv.fits(
          const MediaFacts(videoCodec: 'h264', height: 1080, bitDepth: 8),
        ),
        isFalse,
      );
      expect(
        lowTv.fits(
          const MediaFacts(videoCodec: 'hevc', height: 480, bitDepth: 8),
        ),
        isFalse,
      );
      expect(
        highTv.fits(
          const MediaFacts(videoCodec: 'hevc', height: 2160, bitDepth: 10),
        ),
        isTrue,
      );
      expect(
        const TvLimits().fits(
          const MediaFacts(videoCodec: 'av1', height: 4000, bitDepth: 12),
        ),
        isTrue,
      ); // unknown TV blocks nothing
    });
  });

  group('transcode policy with TV limits', () {
    test('H.264 1080p on a 720p TV is scaled down to 720p', () {
      final plan = policy.decide(
        facts: const MediaFacts(videoCodec: 'h264', height: 1080, bitDepth: 8),
        failedCodecs: const <String>[],
        caps: caps,
        tv: lowTv,
      );
      expect(plan.needed, isTrue);
      expect(plan.maxHeight, 720);
    });
    test('HEVC on an H.264-only TV is transcoded', () {
      final plan = policy.decide(
        facts: const MediaFacts(videoCodec: 'hevc', height: 1080, bitDepth: 8),
        failedCodecs: const <String>[],
        caps: caps,
        tv: lowTv,
      );
      expect(plan.needed, isTrue);
    });
    test('a TV that can decode AV1 gets it directly', () {
      final plan = policy.decide(
        facts: const MediaFacts(videoCodec: 'av1', height: 1080, bitDepth: 8),
        failedCodecs: const <String>[],
        caps: caps,
        tv: highTv,
      );
      expect(plan.needed, isFalse);
    });
    test('without TV limits the old rules stay the same', () {
      final plan = policy.decide(
        facts: const MediaFacts(videoCodec: 'h264', height: 1080),
        failedCodecs: const <String>[],
        caps: caps,
      );
      expect(plan.needed, isFalse);
    });
  });

  group('format doctor with known TV', () {
    const doctor = FormatDoctor();
    const av1 = MediaFacts(
      container: 'mp4',
      videoCodec: 'av1',
      audioCodec: 'aac',
      height: 1080,
      bitDepth: 8,
    );
    test('unknown TV: AV1 is still called bad (safe default)', () {
      expect(doctor.diagnose(av1).verdict, DoctorVerdict.bad);
    });
    test('TV known to decode it: AV1 is not bad', () {
      expect(
        doctor.diagnose(av1, tvCapabilitiesKnown: true).verdict,
        isNot(DoctorVerdict.bad),
      );
    });
    test('TV known not to decode it: bad', () {
      expect(
        doctor
            .diagnose(av1, tvSupportsVideo: false, tvCapabilitiesKnown: true)
            .verdict,
        DoctorVerdict.bad,
      );
    });
  });

  group('stream kind check before casting', () {
    test('HLS and DASH are refused for TVs that cannot play them', () {
      const low = <String>{'mp4', 'mp3'};
      expect(
        StreamCast.tvCanPlay(
          'https://x.com/live/index.m3u8?t=1',
          tvContainers: low,
        ),
        isFalse,
      );
      expect(
        StreamCast.tvCanPlay(
          'https://x.com/live/manifest.mpd',
          tvContainers: low,
        ),
        isFalse,
      );
      expect(
        StreamCast.tvCanPlay('https://x.com/v.mp4', tvContainers: low),
        isTrue,
      );
    });
    test('TV that reports HLS / DASH gets them; unknown TV blocks nothing', () {
      expect(
        StreamCast.tvCanPlay(
          'https://x.com/a.m3u8',
          tvContainers: const <String>{'hls'},
        ),
        isTrue,
      );
      expect(
        StreamCast.tvCanPlay(
          'https://x.com/a.mpd',
          tvContainers: const <String>{'dash'},
        ),
        isTrue,
      );
      expect(StreamCast.tvCanPlay('https://x.com/a.m3u8'), isTrue);
    });
  });
}
