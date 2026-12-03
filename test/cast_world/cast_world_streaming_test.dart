// ZEB Player - CAST WORLD / STREAMING: live channels and web streams sent to ~180 virtual TVs.
// Uses the app's real StreamCast.castable(), CastMime, DlnaSession against the pretend TVs.
// Honest limit: the pretend TV never downloads the stream, so a channel that is dead on the
// internet is not found here (the STREAMING CHECK workflow tests that). This finds app logic
// problems: wrong route, wrong MIME, sending a stream to a TV that cannot play that kind of stream.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/cast_media_server.dart';
import 'package:zeb_player/features/cast/cast_models.dart';
import 'package:zeb_player/features/cast/dlna_discovery.dart';
import 'package:zeb_player/features/cast/dlna_session.dart';
import 'package:zeb_player/features/streaming/stream_cast.dart';

import 'mock_tv.dart';
import 'report.dart';
import 'tv_profiles.dart';

class _Stream {
  const _Stream(this.label, this.url, this.kind, this.shouldCast);
  final String label, url, kind; // kind: hls | mp4 | dash | other
  final bool shouldCast;
}

List<_Stream> _loadStreams() {
  final List<_Stream> out = <_Stream>[
    const _Stream('sample HLS (https)', 'https://example.com/live/master.m3u8',
        'hls', true),
    const _Stream('sample HLS with query',
        'https://example.com/live/index.m3u8?token=abc&x=1', 'hls', true),
    const _Stream('sample MP4 (https)', 'https://example.com/video/clip.mp4',
        'mp4', true),
    const _Stream(
        'sample MP4 (http)', 'http://example.com/video/clip.mp4', 'mp4', true),
    const _Stream(
        'sample DASH', 'https://example.com/live/manifest.mpd', 'dash', true),
    const _Stream(
        'RTMP link', 'rtmp://example.com/live/stream', 'other', false),
    const _Stream('RTSP link', 'rtsp://example.com/cam', 'other', false),
    const _Stream('UDP link', 'udp://@239.1.1.1:1234', 'other', false),
    const _Stream(
        'local file path', '/storage/emulated/0/Movies/a.mp4', 'other', false),
    const _Stream(
        'content uri', 'content://media/external/video/1', 'other', false),
  ];
  for (final String f in <String>[
    'assets/streaming/channels.json',
    'assets/streaming/world_channels.json'
  ]) {
    final File file = File(f);
    if (!file.existsSync()) continue;
    final Map<String, dynamic> j =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    for (final dynamic c in (j['channels'] as List<dynamic>? ?? <dynamic>[])) {
      final Map<String, dynamic> m = c as Map<String, dynamic>;
      final String url = '${m['url']}';
      out.add(_Stream(
          'channel ${m['name']}',
          url,
          url.toLowerCase().contains('.m3u8')
              ? 'hls'
              : url.toLowerCase().contains('.mpd')
                  ? 'dash'
                  : 'mp4',
          true));
    }
  }
  return out;
}

bool _tvPlays(TvProfile p, String kind) => switch (kind) {
      'hls' => p.containers.contains('hls'),
      'dash' => p.containers.contains('dash'),
      'mp4' => p.containers.contains('mp4'),
      _ => false,
    };

void main() {
  final CastWorldReport report = CastWorldReport('streaming');
  final List<TvProfile> profiles = buildProfiles();
  final List<_Stream> streams = _loadStreams();
  tearDownAll(report.write);

  // 1) The rule "which links may be cast" - once, no TV needed.
  group('which links can be cast', () {
    for (final _Stream s in streams) {
      test(s.label, () {
        final bool got = StreamCast.castable(s.url);
        report.add('rule', s.label, got == s.shouldCast ? 'ok' : 'fail',
            'castable=$got, expected ${s.shouldCast}');
        // MIME the TV will be told
        final String mime = CastMime.forName(Uri.parse(s.url).path);
        if (s.kind == 'hls' && !mime.toLowerCase().contains('mpegurl'))
          report.add('rule', '${s.label} MIME', 'fail', mime);
        if (s.kind == 'dash' && !mime.contains('dash'))
          report.add('rule', '${s.label} MIME', 'fail', mime);
      });
    }
    test('channel list rules (3 gates) in the JSON files', () {
      for (final String f in <String>[
        'assets/streaming/channels.json',
        'assets/streaming/world_channels.json'
      ]) {
        final File file = File(f);
        if (!file.existsSync()) continue;
        final Map<String, dynamic> j =
            jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        for (final dynamic c
            in (j['channels'] as List<dynamic>? ?? <dynamic>[])) {
          final Map<String, dynamic> m = c as Map<String, dynamic>;
          final bool gates = m['licensed'] == true &&
              m['publicFree'] == true &&
              m['legalClear'] == true;
          final bool https = '${m['url']}'.startsWith('https://');
          report.add('channels', '${m['name']}', gates && https ? 'ok' : 'fail',
              'licensed=${m['licensed']} publicFree=${m['publicFree']} legalClear=${m['legalClear']} https=$https');
        }
      }
    });
  });

  // 2) Every virtual TV: send three kinds of stream and see what the TV does.
  group('stream -> every TV', () {
    for (final TvProfile p in profiles) {
      test(p.id, timeout: const Timeout(Duration(seconds: 90)), () async {
        final MockTv tv = MockTv(p);
        await tv.start();
        try {
          final HttpClient http = HttpClient();
          final HttpClientResponse res =
              await (await http.getUrl(Uri.parse('${tv.base}/desc.xml')))
                  .close();
          final String xml = await utf8.decoder.bind(res).join();
          http.close(force: true);
          final CastDevice? dev =
              DlnaDiscovery.parseDescription(xml, '${tv.base}/desc.xml');
          if (dev == null) {
            report.add(p.id, 'discovery', 'fail', 'no AVTransport');
            return;
          }
          for (final _Stream s in streams
              .where((_Stream x) => x.shouldCast && x.kind != 'other')
              .take(8)) {
            // The app checks the TV first: a stream kind the TV cannot play is not sent at all.
            if (!StreamCast.tvCanPlay(s.url, tvContainers: p.containers)) {
              report.add(p.id, s.label, 'ok',
                  'not sent: ${p.tier}-class TV cannot play ${s.kind.toUpperCase()}; stays on the phone / browser link');
              continue;
            }
            final DlnaSession sess = DlnaSession(dev);
            try {
              await sess.connect();
              await sess.load(
                  url: s.url,
                  contentType: CastMime.forName(Uri.parse(s.url).path),
                  title: s.label);
              final bool playing = tv.state == 'PLAYING';
              final bool can = _tvPlays(p, s.kind);
              if (playing && !can) {
                report.add(p.id, s.label, 'warn',
                    'app sent a ${s.kind.toUpperCase()} stream to a ${p.tier}-class TV that cannot play ${s.kind.toUpperCase()} (no TV check before sending, no fallback to phone / browser link)');
              } else {
                report.add(p.id, s.label, playing ? 'ok' : 'fail',
                    'TV state ${tv.state}');
              }
            } on CastException catch (e) {
              final bool expected = p.has('strictMime') || !_tvPlays(p, s.kind);
              report.add(p.id, s.label, expected ? 'ok' : 'fail',
                  'CastException ${e.code} (clean refusal)');
            } catch (e) {
              report.add(
                  p.id, s.label, 'fail', 'unexpected ${e.runtimeType}: $e');
            } finally {
              try {
                await sess.close();
                await sess.dispose();
              } catch (_) {}
            }
          }
          for (final String pr in tv.problems.toSet()) {
            report.add(p.id, 'protocol', 'fail', pr);
          }
        } finally {
          await tv.stop();
        }
      });
    }
  });
}
