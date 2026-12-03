import 'cast_transcode_wrapper.dart';
import 'cast_v2_models.dart';

class TranscodePlan {
  const TranscodePlan({
    required this.needed,
    this.maxHeight = 1080,
    this.videoBitrate = 6000000,
    this.reason = '',
  });

  final bool needed;
  final int maxHeight;
  final int videoBitrate;
  final String reason;
}

class VideoTranscodePolicy {
  const VideoTranscodePolicy();

  TranscodePlan decide({
    required MediaFacts facts,
    required List<String> failedCodecs,
    required TranscodeCapabilities caps,
    TvLimits? tv,
  }) {
    final codec = (facts.videoCodec ?? '').toLowerCase();
    final failed = failedCodecs.map((value) => value.toLowerCase()).toSet();

    if (!caps.h264Encoder) {
      return const TranscodePlan(
        needed: false,
        reason:
            'Transcoding is unavailable because no H.264 encoder was found.',
      );
    }

    // The TV's limits are known: it decides. Direct when everything fits, otherwise re-encode to H.264
    // at a size the TV can show (also an H.264 file that is bigger than the TV can handle, e.g. 1080p on a 720p TV).
    if (tv != null) {
      if (tv.fits(facts)) {
        return const TranscodePlan(
            needed: false, reason: 'The TV can play this video directly.');
      }
      final srcHeight = facts.height ?? 1080;
      var limit = srcHeight < 1080 ? srcHeight : 1080;
      final tvMax = tv.maxHeight;
      if (tvMax != null && tvMax > 0 && tvMax < limit) limit = tvMax;
      if (caps.maxEncodeHeight > 0 && caps.maxEncodeHeight < limit)
        limit = caps.maxEncodeHeight;
      final rate = limit <= 480
          ? 1500000
          : limit <= 720
              ? 3500000
              : 6000000;
      return TranscodePlan(
        needed: true,
        maxHeight: limit,
        videoBitrate: rate,
        reason:
            'This TV cannot play the video as it is (codec, bit depth or size); it will be transcoded to H.264 at ${limit}p.',
      );
    }

    if (codec.contains('h264') || codec.contains('avc')) {
      return const TranscodePlan(
        needed: false,
        reason:
            'The source already uses H.264/AVC and does not need transcoding.',
      );
    }

    final isAv1 = codec.contains('av1');
    final isHighBitDepthHevc =
        (codec.contains('hevc') || codec.contains('h265')) &&
            (facts.bitDepth ?? 0) > 8;
    final previouslyFailed = failed.contains(codec);

    if (!isAv1 && !isHighBitDepthHevc && !previouslyFailed) {
      return const TranscodePlan(
        needed: false,
        reason: 'The source codec does not match a configured transcode rule.',
      );
    }

    final sourceHeight = facts.height ?? 1080;
    var maxHeight = sourceHeight < 1080 ? sourceHeight : 1080;
    if (caps.maxEncodeHeight > 0 && caps.maxEncodeHeight < maxHeight) {
      maxHeight = caps.maxEncodeHeight;
    }

    final bitrate = maxHeight <= 480
        ? 1500000
        : maxHeight <= 720
            ? 3500000
            : 6000000;

    final reason = isAv1
        ? 'The AV1 source will be transcoded to H.264 for compatibility.'
        : isHighBitDepthHevc
            ? 'The high-bit-depth HEVC/H.265 source will be transcoded to H.264.'
            : 'The source codec previously failed playback and will be transcoded to H.264.';

    return TranscodePlan(
      needed: true,
      maxHeight: maxHeight,
      videoBitrate: bitrate,
      reason: reason,
    );
  }
}
