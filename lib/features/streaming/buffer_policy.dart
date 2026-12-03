/// How much to buffer for a network stream. Pure maths, no I/O, unit-tested.
///
/// Slow connection: read further ahead (so a dip does not stall), but keep only a small
/// piece of what was already played (so memory stays low). Jumping back later simply
/// downloads that part again, like a streaming site does.
class BufferPlan {
  const BufferPlan({
    required this.profile,
    required this.readaheadSecs,
    required this.demuxerMaxMb,
    required this.backBufferMb,
    required this.vlcCachingMs,
  });

  /// 'slow' | 'normal' | 'fast'
  final String profile;
  final int readaheadSecs;
  final int demuxerMaxMb;
  final int backBufferMb;
  final int vlcCachingMs;
}

class BufferPolicy {
  BufferPolicy._();

  /// [kbps] measured download speed (0 = unknown), [streamKbps] the stream's own bitrate
  /// (0 = unknown), [ramMb] device RAM, [live] true for live transports (smaller buffer = lower delay).
  static BufferPlan forNetwork(
      {int kbps = 0, int streamKbps = 0, int ramMb = 3000, bool live = false}) {
    String profile = 'normal';
    if (kbps > 0) {
      if (streamKbps > 0) {
        final ratio = kbps / streamKbps;
        profile = ratio < 1.5 ? 'slow' : (ratio > 4 ? 'fast' : 'normal');
      } else {
        profile = kbps < 1500 ? 'slow' : (kbps > 8000 ? 'fast' : 'normal');
      }
    }
    final roomy = ramMb >= 3000;
    switch (profile) {
      case 'slow':
        return BufferPlan(
          profile: profile,
          readaheadSecs: live ? 25 : 60,
          demuxerMaxMb: roomy ? 96 : 48,
          backBufferMb: 8,
          vlcCachingMs: live ? 5000 : 8000,
        );
      case 'fast':
        return BufferPlan(
          profile: profile,
          readaheadSecs: live ? 6 : 15,
          demuxerMaxMb: roomy ? 48 : 24,
          backBufferMb: 24,
          vlcCachingMs: live ? 1000 : 1500,
        );
      default:
        return BufferPlan(
          profile: 'normal',
          readaheadSecs: live ? 12 : 30,
          demuxerMaxMb: roomy ? 64 : 32,
          backBufferMb: 16,
          vlcCachingMs: live ? 2000 : 3000,
        );
    }
  }

  /// libmpv properties (name -> value) for [plan].
  static Map<String, String> mpvOptions(BufferPlan plan) => {
        'cache': 'yes',
        'cache-secs': '${plan.readaheadSecs}',
        'demuxer-readahead-secs': '${plan.readaheadSecs}',
        'demuxer-max-bytes': '${plan.demuxerMaxMb}MiB',
        'demuxer-max-back-bytes': '${plan.backBufferMb}MiB',
        'network-timeout': '20',
        'stream-lavf-o':
            'reconnect=1,reconnect_streamed=1,reconnect_delay_max=5',
      };

  /// libVLC options for [plan].
  static List<String> vlcOptions(BufferPlan plan) => [
        ':network-caching=${plan.vlcCachingMs}',
        ':live-caching=${plan.vlcCachingMs}',
        ':http-reconnect',
      ];
}
