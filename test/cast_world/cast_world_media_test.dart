// ZEB Player - CAST WORLD / MEDIA: video + music against ~180 virtual TVs.
// Real app code (DlnaDiscovery.parseDescription, DlnaSession, DlnaDidl, FormatDoctor,
// VideoTranscodePolicy, CastMediaServer) talks to a pretend TV (mock_tv.dart) per profile.
// Honest limit: this is a protocol/behaviour simulation, not a real TV with a real decoder.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/cast_media_server.dart';
import 'package:zeb_player/features/cast/cast_models.dart';
import 'package:zeb_player/features/cast/dlna_discovery.dart';
import 'package:zeb_player/features/cast/dlna_session.dart';
import 'package:zeb_player/features/cast/v2/cast_transcode_wrapper.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';
import 'package:zeb_player/features/cast/v2/dlna_didl.dart';
import 'package:zeb_player/features/cast/v2/format_doctor.dart';
import 'package:zeb_player/features/cast/v2/video_transcode_policy.dart';

import 'mock_tv.dart';
import 'report.dart';
import 'tv_profiles.dart';

const List<MediaFacts> _videos = <MediaFacts>[
  MediaFacts(
    container: 'mp4',
    videoCodec: 'h264',
    audioCodec: 'aac',
    height: 1080,
    bitDepth: 8,
  ),
  MediaFacts(
    container: 'mp4',
    videoCodec: 'h264',
    audioCodec: 'aac',
    height: 480,
    bitDepth: 8,
  ),
  MediaFacts(
    container: 'mkv',
    videoCodec: 'h264',
    audioCodec: 'ac3',
    height: 1080,
    bitDepth: 8,
  ),
  MediaFacts(
    container: 'mkv',
    videoCodec: 'hevc',
    audioCodec: 'eac3',
    height: 2160,
    bitDepth: 10,
  ),
  MediaFacts(
    container: 'mp4',
    videoCodec: 'hevc',
    audioCodec: 'aac',
    height: 1080,
    bitDepth: 8,
  ),
  MediaFacts(
    container: 'webm',
    videoCodec: 'vp9',
    audioCodec: 'opus',
    height: 1080,
    bitDepth: 8,
  ),
  MediaFacts(
    container: 'mp4',
    videoCodec: 'av1',
    audioCodec: 'aac',
    height: 1080,
    bitDepth: 8,
  ),
  MediaFacts(
    container: 'avi',
    videoCodec: 'mpeg4',
    audioCodec: 'mp3',
    height: 480,
    bitDepth: 8,
  ),
  MediaFacts(
    container: 'mkv',
    videoCodec: 'h264',
    audioCodec: 'dts',
    height: 1080,
    bitDepth: 8,
  ),
  MediaFacts(
    container: 'mkv',
    videoCodec: 'h264',
    audioCodec: 'truehd',
    height: 1080,
    bitDepth: 8,
  ),
];

const List<MapEntry<String, String>> _musics = <MapEntry<String, String>>[
  MapEntry<String, String>('song.mp3', 'audio/mpeg'),
  MapEntry<String, String>('song.m4a', 'audio/mp4'),
  MapEntry<String, String>('song.flac', 'audio/flac'),
  MapEntry<String, String>('song.ogg', 'audio/ogg'),
  MapEntry<String, String>('song.wav', 'audio/wav'),
];

bool _tvVideoOk(TvProfile p, MediaFacts f) {
  final String c = (f.videoCodec ?? '').toLowerCase();
  return p.videoCodecs.contains(c) &&
      (f.bitDepth ?? 8) <= p.maxBitDepth &&
      (f.height ?? 0) <= p.maxHeight;
}

Future<T> _guard<T>(
  Future<T> Function() body,
  void Function(Object e) onUncaught,
) {
  final Completer<T> done = Completer<T>();
  unawaited(
    runZonedGuarded(() async {
      try {
        done.complete(await body());
      } on Object catch (e, st) {
        if (!done.isCompleted) done.completeError(e, st);
      }
    }, (Object e, StackTrace st) => onUncaught(e)),
  );
  return done.future;
}

void main() {
  final CastWorldReport report = CastWorldReport('media');
  final List<TvProfile> profiles = buildProfiles();

  tearDownAll(report.write);

  test('there are at least 150 virtual TVs', () {
    expect(profiles.length, greaterThanOrEqualTo(150));
  });

  // ---- 1) Format doctor + transcode policy, every TV x every video
  group('format decision', () {
    for (final TvProfile p in profiles) {
      test(p.id, () {
        const FormatDoctor doctor = FormatDoctor();
        const VideoTranscodePolicy policy = VideoTranscodePolicy();
        for (final MediaFacts f in _videos) {
          final String name =
              '${f.container}/${f.videoCodec}/${f.audioCodec}/${f.height}p/${f.bitDepth}bit';
          final bool videoOk = _tvVideoOk(p, f);
          final bool containerOk = p.containers.contains(f.container);
          final bool audioOk = p.audioCodecs.contains(
            (f.audioCodec ?? '').toLowerCase(),
          );
          final DoctorReport r = doctor.diagnose(
            f,
            tvSupportsContainer: containerOk,
            tvSupportsVideo: videoOk,
            tvSupportsAudio: audioOk,
            tvCapabilitiesKnown: true,
          );
          // A "good / direct" verdict for something the TV cannot play = false green (a black screen).
          if (!videoOk && r.verdict != DoctorVerdict.bad) {
            report.add(
              p.id,
              'doctor $name',
              'fail',
              'TV cannot decode this video but doctor said ${r.verdict.name}',
            );
          } else if (videoOk && r.verdict == DoctorVerdict.bad) {
            report.add(
              p.id,
              'doctor $name',
              'warn',
              'TV can decode it but doctor says bad: ${r.reason}',
            );
          } else {
            report.add(p.id, 'doctor $name', 'ok', r.verdict.name);
          }
          // Transcode policy: a TV that cannot decode the codec should get a transcode plan.
          final TranscodePlan plan = policy.decide(
            facts: f,
            failedCodecs: const <String>[],
            caps: const TranscodeCapabilities(
              h264Encoder: true,
              hardware: true,
              maxEncodeHeight: 1080,
            ),
            tv: TvLimits(
              videoCodecs: p.videoCodecs,
              maxHeight: p.maxHeight,
              maxBitDepth: p.maxBitDepth,
              containers: p.containers,
            ),
          );
          if (!videoOk && !plan.needed) {
            report.add(
              p.id,
              'transcode $name',
              'warn',
              'TV cannot play this codec/depth/size and no transcode is planned (${plan.reason}) - may show a black screen',
            );
          } else {
            report.add(
              p.id,
              'transcode $name',
              'ok',
              plan.needed ? 'transcode ${plan.maxHeight}p' : 'direct',
            );
          }
        }
      });
    }
  });

  // ---- 2) Full DLNA conversation, video and music, against each pretend TV
  group('dlna conversation', () {
    for (final TvProfile p in profiles) {
      test(p.id, timeout: const Timeout(Duration(seconds: 120)), () async {
        final MockTv tv = MockTv(p);
        await tv.start();
        final List<String> uncaught = <String>[];
        try {
          // discovery: read the TV's description with the app's own parser
          final HttpClient http = HttpClient();
          final HttpClientRequest req = await http.getUrl(
            Uri.parse('${tv.base}/desc.xml'),
          );
          final HttpClientResponse res = await req.close();
          final String xml = await utf8.decoder.bind(res).join();
          http.close(force: true);
          final CastDevice? dev = DlnaDiscovery.parseDescription(
            xml,
            '${tv.base}/desc.xml',
          );
          if (dev == null || dev.avControlUrl.isEmpty) {
            report.add(
              p.id,
              'discovery',
              'fail',
              'AVTransport control URL not found (${p.quirks})',
            );
            return;
          }
          report.add(
            p.id,
            'discovery',
            dev.avControlUrl.startsWith('http://127.0.0.1') ? 'ok' : 'fail',
            dev.avControlUrl,
          );
          if (!p.has('noRenderingControl') && dev.renderControlUrl.isEmpty) {
            report.add(
              p.id,
              'discovery volume',
              'warn',
              'volume service not found',
            );
          }

          final List<MapEntry<String, String>> items =
              <MapEntry<String, String>>[
                const MapEntry<String, String>(
                  'video/mp4',
                  'Tom & Jerry\'s <Best> "Film" - اردو فلم',
                ),
                const MapEntry<String, String>('video/x-matroska', 'MKV movie'),
                ..._musics.map(
                  (MapEntry<String, String> m) =>
                      MapEntry<String, String>(m.value, 'Song ${m.key}'),
                ),
              ];
          for (final MapEntry<String, String> it in items) {
            final DlnaSession s = DlnaSession(dev);
            final String what =
                '${it.key} "${it.value.length > 14 ? it.value.substring(0, 14) : it.value}"';
            try {
              await _guard<void>(() async {
                await s.connect();
                await s.load(
                  url: 'http://127.0.0.1:1/f/abc/file',
                  contentType: it.key,
                  title: it.value,
                );
                await Future<void>.delayed(
                  const Duration(milliseconds: 1400),
                ); // one poll tick
                await s.pause();
                await s.play();
                try {
                  await s.seek(const Duration(seconds: 30));
                  if (p.has('noOptionalAction')) {
                    report.add(
                      p.id,
                      'seek $what',
                      'warn',
                      'TV refused seek but app did not report it',
                    );
                  }
                } on CastException catch (e) {
                  report.add(
                    p.id,
                    'seek $what',
                    p.has('noOptionalAction') ? 'ok' : 'fail',
                    'CastException ${e.code}',
                  );
                }
              }, (Object e) => uncaught.add(e.toString()));
              final bool mimeRefused = p.has('strictMime') && tv.uri.isEmpty;
              report.add(
                p.id,
                'play $what',
                tv.state == 'PLAYING' || tv.state == 'PAUSED_PLAYBACK'
                    ? 'ok'
                    : 'fail',
                'TV state ${tv.state}${mimeRefused ? ' (TV refused the MIME type)' : ''}',
              );
              final bool isAudio = it.key.startsWith('audio');
              final String d = DlnaDidl.item(
                DidlItem(
                  id: '0',
                  title: it.value,
                  url: 'http://x/y',
                  mimeType: it.key,
                  isAudio: isAudio,
                ),
              );
              final bool classOk = d.contains(
                isAudio ? 'object.item.audioItem' : 'object.item.videoItem',
              );
              final bool escaped =
                  !d.contains('<Best>') && !d.contains('Jerry\'s');
              report.add(
                p.id,
                'didl $what',
                classOk && escaped ? 'ok' : 'fail',
                classOk ? 'escaping' : 'wrong upnp:class',
              );
            } on CastException catch (e) {
              // A TV that refuses (strict MIME) must give a clean CastException - that is correct behaviour.
              final bool expected =
                  p.has('strictMime') && e.code == 'unsupported';
              report.add(
                p.id,
                'play $what',
                expected ? 'ok' : 'fail',
                'CastException ${e.code} ${e.detail}',
              );
            } on Object catch (e) {
              report.add(
                p.id,
                'play $what',
                'fail',
                'unexpected ${e.runtimeType}: $e',
              );
            } finally {
              try {
                await s.close();
              } on Object catch (caught) {
                stderr.writeln('cleanup ignored: $caught');
              }
              try {
                await s.dispose();
              } on Object catch (caught) {
                stderr.writeln('cleanup ignored: $caught');
              }
            }
          }
          for (final String pr in tv.problems.toSet()) {
            report.add(p.id, 'protocol', 'fail', pr);
          }
          for (final String u in uncaught) {
            report.add(p.id, 'crash', 'fail', 'uncaught error: $u');
          }
        } finally {
          await tv.stop();
        }
      });
    }
  });

  // ---- 3) The phone's own media server, asked the way different TVs ask
  group('phone media server (TV-style downloads)', () {
    late CastMediaServer server;
    late File file;
    late String url;
    const int size = 3 * 1024 * 1024;
    const List<String> agents = <String>[
      'SEC_HHP_[TV] Samsung',
      'LG-NetCast.TV-2012 UPnP/1.0',
      'Sony-DLNA/1.50',
      'Panasonic-VIERA',
      'Philips-TV',
      'Hisense DLNA',
      'TCL-Android-TV',
      'stagefright/1.2 (Linux;Android 9)',
      'ExoPlayerLib/2.18',
      'VLC/3.0.18 LibVLC',
      'Lavf/58.76.100',
      'Kodi/20.0',
      'Roku/DVP-12.5',
      'AppleCoreMedia/1.0',
      'Dalvik/2.1.0',
    ];

    setUpAll(() async {
      file = File('${Directory.systemTemp.path}/zeb_cast_world.mp4')
        ..writeAsBytesSync(List<int>.generate(size, (int i) => i % 251));
      server = CastMediaServer();
      await server.start('127.0.0.1');
      url = server.addFile(file, 'video/mp4');
    });
    tearDownAll(() async {
      await server.stop();
      if (file.existsSync()) file.deleteSync();
    });

    for (final String ua in agents) {
      test(ua, () async {
        final HttpClient c = HttpClient()..userAgent = ua;
        Future<HttpClientResponse> ask(
          String method, {
          String? range,
          Map<String, String> extra = const <String, String>{},
        }) async {
          final HttpClientRequest r = await c.openUrl(method, Uri.parse(url));
          if (range != null) r.headers.set('Range', range);
          extra.forEach(r.headers.set);
          return r.close();
        }

        Future<void> check(
          String name,
          Future<HttpClientResponse> Function() go,
          int status, {
          String? contentRange,
        }) async {
          try {
            final HttpClientResponse r = await go();
            await r.drain<void>();
            final bool ok =
                r.statusCode == status &&
                (contentRange == null ||
                    r.headers.value('content-range') == contentRange);
            report.add(
              'server:$ua',
              name,
              ok ? 'ok' : 'fail',
              'status ${r.statusCode} range ${r.headers.value('content-range')}',
            );
          } on Object catch (e) {
            report.add('server:$ua', name, 'fail', '$e');
          }
        }

        await check('HEAD', () => ask('HEAD'), 200);
        await check('GET all', () => ask('GET'), 200);
        await check(
          'Range 0-',
          () => ask('GET', range: 'bytes=0-'),
          206,
          contentRange: 'bytes 0-${size - 1}/$size',
        );
        await check(
          'Range first 1 KB',
          () => ask('GET', range: 'bytes=0-1023'),
          206,
          contentRange: 'bytes 0-1023/$size',
        );
        await check(
          'Range middle',
          () => ask('GET', range: 'bytes=1048576-'),
          206,
          contentRange: 'bytes 1048576-${size - 1}/$size',
        );
        await check(
          'Range last 500 bytes',
          () => ask('GET', range: 'bytes=-500'),
          206,
          contentRange: 'bytes ${size - 500}-${size - 1}/$size',
        );
        await check(
          'Range past end',
          () => ask('GET', range: 'bytes=${size + 10}-'),
          416,
        );
        final HttpClientResponse r = await ask(
          'GET',
          extra: <String, String>{'getcontentFeatures.dlna.org': '1'},
        );
        await r.drain<void>();
        final bool hasDlnaHeader =
            r.headers.value('contentFeatures.dlna.org') != null;
        report.add(
          'server:$ua',
          'DLNA contentFeatures header',
          hasDlnaHeader ? 'ok' : 'warn',
          hasDlnaHeader
              ? 'present'
              : 'server does not answer getcontentFeatures.dlna.org (some older Samsung/LG/Sony TVs refuse or cannot seek without it)',
        );
        c.close(force: true);
      });
    }
  });
}
