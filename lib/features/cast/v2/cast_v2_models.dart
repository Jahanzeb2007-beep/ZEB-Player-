import 'dart:convert';
import 'dart:math' show Random;

enum TvProtocol { cast, dlna, roku, browserLink, systemSettings }

enum TvCapability {
  play,
  pause,
  stop,
  seek,
  volume,
  mute,
  subtitles,
  audioTrack,
  speed,
  queue
}

enum DoctorVerdict { good, risky, bad }

enum FormatPath { directServe, remux, audioTranscode, incompatible }

class TvDevice {
  const TvDevice(
      {required this.id,
      required this.name,
      this.host,
      this.port,
      this.protocol});
  final String id, name;
  final String? host;
  final int? port;
  final TvProtocol? protocol;
}

class TvPosition {
  const TvPosition(
      {required this.position, this.duration, this.isPlaying = false});
  final Duration position;
  final Duration? duration;
  final bool isPlaying;
}

class TvError {
  const TvError(this.code, this.message, {this.cause});
  final String code, message;
  final Object? cause;
  @override
  String toString() => ' $code: $message';
}

class TvResult<T> {
  const TvResult.success(this.value) : error = null;
  const TvResult.failure(this.error) : value = null;
  final T? value;
  final TvError? error;
  bool get isSuccess => error == null;
}

class MediaFacts {
  const MediaFacts(
      {this.container,
      this.videoCodec,
      this.profile,
      this.level,
      this.bitDepth,
      this.width,
      this.height,
      this.fps,
      this.audioCodec,
      this.audioChannels,
      this.subtitleFormats = const [],
      this.sizeBytes,
      this.isNetwork = false});
  final String? container, videoCodec, profile, level, audioCodec;
  final int? bitDepth, width, height, audioChannels, sizeBytes;
  final double? fps;
  final List<String> subtitleFormats;
  final bool isNetwork;
}

/// What one TV can decode, when that is known (a DLNA TV can report it; a profile can describe it).
/// Empty codec set / null limits = "not known", which never blocks anything.
class TvLimits {
  const TvLimits(
      {this.videoCodecs = const <String>{},
      this.maxHeight,
      this.maxBitDepth,
      this.containers = const <String>{}});
  final Set<String> videoCodecs, containers;
  final int? maxHeight, maxBitDepth;

  static String normCodec(String? c) {
    final v = (c ?? '').toLowerCase();
    if (v.contains('h264') || v.contains('avc')) return 'h264';
    if (v.contains('hevc') || v.contains('h265')) return 'hevc';
    return v;
  }

  /// True when this TV can play the video as it is (codec, bit depth and picture size all fit).
  bool fits(MediaFacts f) {
    final codec = normCodec(f.videoCodec);
    if (videoCodecs.isNotEmpty &&
        codec.isNotEmpty &&
        !videoCodecs.map(normCodec).contains(codec)) return false;
    final depth = maxBitDepth;
    if (depth != null && (f.bitDepth ?? 8) > depth) return false;
    final h = maxHeight;
    if (h != null && (f.height ?? 0) > h) return false;
    return true;
  }
}

class DoctorReport {
  const DoctorReport(
      {required this.verdict,
      required this.reason,
      required this.path,
      this.warnings = const []});
  final DoctorVerdict verdict;
  final String reason;
  final FormatPath path;
  final List<String> warnings;
}

String randomToken({int length = 32}) {
  final r = Random.secure();
  return base64Url
      .encode(List<int>.generate(length, (_) => r.nextInt(256)))
      .replaceAll('=', '')
      .substring(0, length);
}
