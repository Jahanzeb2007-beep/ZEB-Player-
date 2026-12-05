import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/buffer_policy.dart';

void main() {
  test('slow connection reads far ahead but keeps little of the past', () {
    final p = BufferPolicy.forNetwork(kbps: 800);
    expect(p.profile, 'slow');
    expect(p.readaheadSecs, 60);
    expect(p.backBufferMb, 8);
  });

  test('fast connection uses a small buffer', () {
    final p = BufferPolicy.forNetwork(kbps: 20000);
    expect(p.profile, 'fast');
    expect(p.readaheadSecs, 15);
  });

  test('speed is judged against the stream bitrate when it is known', () {
    expect(
      BufferPolicy.forNetwork(kbps: 3000, streamKbps: 2500).profile,
      'slow',
    );
    expect(
      BufferPolicy.forNetwork(kbps: 20000, streamKbps: 2500).profile,
      'fast',
    );
  });

  test('unknown speed gives the normal plan; low RAM lowers the cache', () {
    expect(BufferPolicy.forNetwork().profile, 'normal');
    expect(BufferPolicy.forNetwork(ramMb: 1500).demuxerMaxMb, 32);
    expect(BufferPolicy.forNetwork(ramMb: 4000).demuxerMaxMb, 64);
  });

  test('live streams keep a shorter buffer', () {
    expect(BufferPolicy.forNetwork(kbps: 800, live: true).readaheadSecs, 25);
  });

  test('plans turn into engine options', () {
    final p = BufferPolicy.forNetwork(kbps: 800);
    expect(BufferPolicy.mpvOptions(p)['demuxer-max-back-bytes'], '8MiB');
    expect(
      BufferPolicy.mpvOptions(p)['stream-lavf-o'],
      contains('reconnect=1'),
    );
    expect(BufferPolicy.vlcOptions(p), contains(':http-reconnect'));
  });
}
