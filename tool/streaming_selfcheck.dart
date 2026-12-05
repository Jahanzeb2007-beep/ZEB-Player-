// ignore_for_file: avoid_print, avoid_relative_lib_imports
//
// ZEB streaming self-check: actually RUNS every streaming function and prints a summary.
// Pure Dart (no Flutter, no phone): it starts a tiny web server on this computer that
// pretends to be video servers (good, broken, slow, redirecting ...) and runs the real code
// against it.   Run:  dart run tool/streaming_selfcheck.dart
//
// Exit code 0 = every check passed, 1 = at least one failed.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../lib/features/streaming/buffer_policy.dart';
import '../lib/features/streaming/link_repair.dart';
import '../lib/features/streaming/link_safety.dart';
import '../lib/features/streaming/m3u_parser.dart';
import '../lib/features/streaming/stream_audio_policy.dart';
import '../lib/features/streaming/stream_models.dart';
import '../lib/features/streaming/stream_prober.dart';
import '../lib/features/streaming/stream_registry.dart';
import '../lib/features/streaming/stream_tuning.dart';
import '../lib/features/streaming/vpn_detector.dart';

class _Fail implements Exception {
  _Fail(this.message);
  final String message;
  @override
  String toString() => message;
}

void need(bool cond, String message) {
  if (!cond) throw _Fail(message);
}

class _Row {
  _Row(this.group, this.name, this.ok, this.detail);
  final String group, name, detail;
  final bool ok;
}

final List<_Row> _rows = [];

Future<void> check(String group, String name, FutureOr<String> Function() body) async {
  try {
    final detail = await body();
    _rows.add(_Row(group, name, true, detail));
  } on _Fail catch (e) {
    _rows.add(_Row(group, name, false, e.message));
  } on Object catch (e) {
    _rows.add(_Row(group, name, false, 'crashed: $e'));
  }
}

Uint8List mp4Bytes(int length) {
  final b = Uint8List(length);
  b.setAll(0, [0, 0, 0, 24, 0x66, 0x74, 0x79, 0x70, 0x69, 0x73, 0x6F, 0x6D]);
  return b;
}

Future<void> handle(HttpRequest req) async {
  final res = req.response;
  Future<void> text(String body, String mime) async {
    res.statusCode = 200;
    res.headers.set(HttpHeaders.contentTypeHeader, mime);
    res.write(body);
    await res.close();
  }

  switch (req.uri.path) {
    case '/video.mp4':
      res.statusCode = 200;
      res.headers.set(HttpHeaders.contentTypeHeader, 'video/mp4');
      res.add(mp4Bytes(70000));
      await res.close();
    case '/live.m3u8':
      await text('#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-TARGETDURATION:6\n#EXT-X-MEDIA-SEQUENCE:100\n#EXTINF:6.0,\nseg100.ts\n', 'application/vnd.apple.mpegurl');
    case '/vod.m3u8':
      await text('#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-TARGETDURATION:6\n#EXTINF:6.0,\nseg1.ts\n#EXT-X-ENDLIST\n', 'application/vnd.apple.mpegurl');
    case '/master.m3u8':
      await text('#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=2500000,CODECS="avc1.64001f,ec-3"\nhi.m3u8\n#EXT-X-STREAM-INF:BANDWIDTH=800000,CODECS="avc1.42001e,mp4a.40.2"\nlo.m3u8\n', 'application/vnd.apple.mpegurl');
    case '/channels.m3u':
      await text('#EXTM3U\n#EXTINF:-1 group-title="News",Good One\nhttp://example.com/one.m3u8\n#EXTINF:-1,Bad Adult\nhttp://example.com/xxx/live.m3u8\n#EXTVLCOPT:http-user-agent=TestUA\n#EXTINF:-1,With Header\nhttp://example.com/three.m3u8\n', 'audio/x-mpegurl');
    case '/manifest.mpd':
      await text('<?xml version="1.0"?><MPD xmlns="urn:mpeg:dash:schema:mpd:2011"></MPD>', 'application/dash+xml');
    case '/page.html':
      await text('<!DOCTYPE html><html><body>hello</body></html>', 'text/html');
    case '/gone':
      res.statusCode = 404;
      await res.close();
    case '/deny':
      res.statusCode = 403;
      await res.close();
    case '/boom':
      res.statusCode = 503;
      await res.close();
    case '/redirect':
      res.statusCode = 302;
      res.headers.set(HttpHeaders.locationHeader, '/video.mp4');
      await res.close();
    case '/loop':
      res.statusCode = 302;
      res.headers.set(HttpHeaders.locationHeader, '/loop');
      await res.close();
    case '/slow':
      await Future<void>.delayed(const Duration(seconds: 6));
      try {
        await res.close();
      } on Object catch (caught) { stderr.writeln('cleanup ignored: $caught'); }
    case '/need-header':
      if (req.headers.value('referer') == 'https://ref.example') {
        res.statusCode = 200;
        res.headers.set(HttpHeaders.contentTypeHeader, 'video/mp4');
        res.add(mp4Bytes(40000));
      } else {
        res.statusCode = 403;
      }
      await res.close();
    default:
      res.statusCode = 404;
      await res.close();
  }
}

StreamSource srcOf(String url, {Map<String, String> headers = const {}}) {
  final r = LinkRepair.repair(url);
  need(r.ok, 'could not repair $url');
  return r.source!.copyWith(headers: headers);
}

/// The same decisions StreamOpener takes (repair -> safety -> check -> play), without the screens.
Future<String> decide(String raw) async {
  final r = LinkRepair.repair(raw);
  if (!r.ok) return 'refused: ${r.error!.name}';
  final s = r.source!;
  if (!LinkSafety.check(s.uri).allowed) return 'blocked';
  if (s.kind == StreamKind.youtube) return s.youtubeId == null ? 'refused: youtube-not-a-video' : 'youtube-player';
  final p = await StreamProber.probe(s, timeout: const Duration(seconds: 3));
  if (!p.reachable) return 'refused: ${p.error.name}';
  if (p.notVideo) return 'refused: not-a-video';
  if (p.isChannelPlaylist) return 'channel-list';
  return 'play';
}

Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((r) {
    unawaited(handle(r).catchError((Object _) {}));
  });
  final base = 'http://127.0.0.1:${server.port}';

  // ---------------- LinkRepair ----------------
  const g1 = 'Link repair (messy links are cleaned)';
  await check(g1, 'broken scheme "http//x" is fixed', () {
    final r = LinkRepair.repair('http//example.com/a.mp4');
    need(r.ok && r.source!.url == 'http://example.com/a.mp4', 'got ${r.source?.url}');
    return 'http//example.com/a.mp4 -> ${r.source!.url}';
  });
  await check(g1, 'typo "htps://" is fixed', () {
    final r = LinkRepair.repair('htps://example.com/live.m3u8');
    need(r.ok && r.source!.url == 'https://example.com/live.m3u8', 'got ${r.source?.url}');
    return r.source!.url;
  });
  await check(g1, 'address without http gets https', () {
    final r = LinkRepair.repair('example.com/video.mp4');
    need(r.ok && r.source!.url == 'https://example.com/video.mp4', 'got ${r.source?.url}');
    return r.source!.url;
  });
  await check(g1, 'link inside a sentence is extracted', () {
    final r = LinkRepair.repair('watch this https://example.com/a.mp4 now');
    need(r.ok && r.source!.url == 'https://example.com/a.mp4', 'got ${r.source?.url}');
    return r.source!.url;
  });
  await check(g1, 'spaces in the file name are encoded', () {
    final r = LinkRepair.repair('http://example.com/my video.mp4');
    need(r.ok && r.source!.url == 'http://example.com/my%20video.mp4', 'got ${r.source?.url}');
    return r.source!.url;
  });
  await check(g1, 'Kodi-style headers after | are read', () {
    final r = LinkRepair.repair('https://example.com/live.m3u8|User-Agent=Foo&Referer=https%3A%2F%2Fsite.com');
    need(r.ok && r.source!.headers['User-Agent'] == 'Foo' && r.source!.headers['Referer'] == 'https://site.com', 'headers ${r.source?.headers}');
    return 'headers: ${r.source!.headers}';
  });
  await check(g1, 'stream kinds are recognised', () {
    final kinds = {
      'https://x.com/a.m3u8': StreamKind.hls,
      'https://x.com/a.mpd': StreamKind.dash,
      'https://x.com/a.m3u': StreamKind.playlist,
      'rtsp://192.168.1.5:554/s': StreamKind.rtsp,
      'rtmp://x.com/live/a': StreamKind.rtmp,
      'https://x.com/a.mp4': StreamKind.http,
    };
    for (final e in kinds.entries) {
      final got = LinkRepair.repair(e.key).source?.kind;
      need(got == e.value, '${e.key} -> $got, expected ${e.value}');
    }
    return '${kinds.length} kinds ok';
  });
  await check(g1, 'YouTube video ids are found', () {
    final a = LinkRepair.repair('https://youtu.be/dQw4w9WgXcQ').source!;
    final b = LinkRepair.repair('https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=10').source!;
    final c = LinkRepair.repair('https://www.youtube.com/@somechannel').source!;
    need(a.youtubeId == 'dQw4w9WgXcQ' && b.youtubeId == 'dQw4w9WgXcQ', 'id not found');
    need(c.kind == StreamKind.youtube && c.youtubeId == null, 'channel page should have no video id');
    return 'ids ok, channel page has no id';
  });
  await check(g1, 'empty text and text without a link are refused', () {
    need(LinkRepair.repair('   ').error == RepairError.empty, 'empty');
    need(LinkRepair.repair('hello world').error == RepairError.noLink, 'no link');
    return 'refused correctly';
  });

  // ---------------- LinkSafety / VPN ----------------
  const g2 = 'Safety (adult and dark-web links are blocked)';
  await check(g2, 'adult site and adult word are blocked', () {
    need(LinkSafety.check(Uri.parse('https://www.pornhub.com/view_video.php?viewkey=abc')).reason == SafetyReason.adult, 'pornhub');
    need(LinkSafety.check(Uri.parse('https://example.com/xxx/live.m3u8')).reason == SafetyReason.adult, 'xxx');
    return 'blocked';
  });
  await check(g2, '.onion dark-web address is blocked', () {
    need(LinkSafety.check(Uri.parse('http://abcdefghijklmnop.onion/s')).reason == SafetyReason.darkWeb, 'onion');
    return 'blocked';
  });
  await check(g2, 'normal links are NOT blocked (essex, sussex, DW, Al Jazeera)', () {
    for (final u in [
      'https://essex.example.com/live.m3u8',
      'https://sussex.example.org/news.m3u8',
      'https://dwamdstream102.akamaized.net/hls/live/2015525/dwstream102/index.m3u8',
      'https://live-hls-web-aje.getaj.net/AJE/index.m3u8',
    ]) {
      need(LinkSafety.check(Uri.parse(u)).allowed, '$u was blocked');
    }
    return '4 normal links allowed';
  });
  await check(g2, 'strict mode (VPN on) also reads the query string', () {
    final u = Uri.parse('https://example.com/live?cat=adult');
    need(LinkSafety.check(u).allowed, 'normal mode should allow');
    need(!LinkSafety.check(u, strict: true).allowed, 'strict mode should block');
    return 'normal: allowed, strict: blocked';
  });
  await check(g2, 'local file links are refused', () {
    need(LinkSafety.check(Uri.parse('file:///sdcard/a.mp4')).reason == SafetyReason.unsupportedScheme, 'file scheme');
    return 'refused';
  });
  await check(g2, 'VPN detector runs without crashing', () async {
    final on = await VpnDetector.isActive();
    return 'VPN active on this machine: $on';
  });

  // ---------------- M3U ----------------
  const g3 = 'Channel lists (M3U)';
  await check(g3, 'names, groups and headers are parsed', () {
    final list = M3uParser.parse('#EXTM3U\n#EXTINF:-1 tvg-id="a1" group-title="News",Channel One\n#EXTVLCOPT:http-user-agent=TestUA\nhttp://example.com/one.m3u8\n#EXTINF:-1,Channel, Two\nhttp://example.com/two.m3u8\n');
    need(list.length == 2, 'expected 2 entries, got ${list.length}');
    need(list[0].name == 'Channel One' && list[0].group == 'News' && list[0].headers['User-Agent'] == 'TestUA', 'entry 1 wrong');
    need(list[1].name == 'Channel, Two', 'entry 2 name is "${list[1].name}"');
    return '2 entries ok';
  });

  // ---------------- BufferPolicy / audio / tuning / registry ----------------
  const g4 = 'Slow internet and quiet audio';
  await check(g4, 'slow / normal / fast buffer plans', () {
    need(BufferPolicy.forNetwork(kbps: 800).profile == 'slow', 'slow');
    need(BufferPolicy.forNetwork(kbps: 800).readaheadSecs == 60, 'slow readahead');
    need(BufferPolicy.forNetwork(kbps: 20000).profile == 'fast', 'fast');
    need(BufferPolicy.forNetwork().profile == 'normal', 'unknown speed');
    need(BufferPolicy.forNetwork(kbps: 3000, streamKbps: 2500).profile == 'slow', 'speed vs bitrate');
    need(BufferPolicy.forNetwork(kbps: 800, live: true).readaheadSecs == 25, 'live is shorter');
    need(BufferPolicy.forNetwork(ramMb: 1500).demuxerMaxMb == 32, 'low RAM');
    return 'plans ok';
  });
  await check(g4, 'plans become libmpv and libVLC options', () {
    final p = BufferPolicy.forNetwork(kbps: 800);
    final mpv = BufferPolicy.mpvOptions(p);
    need(mpv['demuxer-max-back-bytes'] == '8MiB', 'past is dropped (small back buffer)');
    need(mpv['stream-lavf-o']!.contains('reconnect=1'), 'reconnect');
    need(BufferPolicy.vlcOptions(p).contains(':http-reconnect'), 'vlc reconnect');
    return 'back buffer ${mpv['demuxer-max-back-bytes']}, read-ahead ${mpv['demuxer-readahead-secs']} s';
  });
  await check(g4, 'quiet-audio filters', () {
    need(StreamAudioPolicy.mpvFilter(QuietBoost.off) == null, 'off');
    need(StreamAudioPolicy.mpvFilter(QuietBoost.gentle)!.contains('dynaudnorm'), 'gentle');
    need(StreamAudioPolicy.mpvFilter(QuietBoost.strong)!.contains('alimiter'), 'strong has a limiter');
    return 'off / gentle / strong ok';
  });
  await check(g4, 'registry knows network links, headers and VLC options', () {
    need(StreamRegistry.isNetwork('https://x.com/a.mp4') && StreamRegistry.isNetwork('rtsp://1.2.3.4/s'), 'network');
    need(!StreamRegistry.isNetwork('/storage/emulated/0/a.mp4') && !StreamRegistry.isNetwork('content://media/1') && !StreamRegistry.isNetwork('file:///a.mp4'), 'local');
    final s = srcOf('https://x.com/reg.mp4', headers: {'User-Agent': 'UA1', 'Referer': 'https://r.example'});
    StreamRegistry.register(s, plan: BufferPolicy.forNetwork(kbps: 800));
    final v = StreamRegistry.vlcOptionsFor(s.url);
    need(v.contains(':http-user-agent=UA1') && v.contains(':http-referrer=https://r.example'), 'vlc headers $v');
    need(v.any((e) => e.startsWith(':network-caching=')), 'vlc caching');
    need(StreamRegistry.vlcOptionsFor('/storage/a.mp4').isEmpty, 'local file must get no options');
    return 'ok (${v.length} VLC options)';
  });
  await check(g4, 'libmpv tuning applies only to network links', () async {
    final s = srcOf('https://x.com/tune.mp4');
    StreamRegistry.register(s, plan: BufferPolicy.forNetwork(kbps: 800));
    final calls = <String, String>{};
    Future<void> set(String k, String v) async {
      calls[k] = v;
    }

    await StreamTuning.applyMpv(s.url, set);
    need(calls['demuxer-max-back-bytes'] == '8MiB' && calls.containsKey('af'), 'network link not tuned: $calls');
    calls.clear();
    await StreamTuning.applyMpv(s.url, set, audioFxActive: true);
    need(calls.containsKey('cache') && !calls.containsKey('af'), 'Audio Studio must keep the af chain: $calls');
    calls.clear();
    await StreamTuning.applyMpv('/storage/emulated/0/a.mp4', set);
    need(calls.isEmpty, 'local file must not be touched: $calls');
    return 'network tuned, Audio Studio respected, local file untouched';
  });

  // ---------------- Prober against the fake servers ----------------
  const g5 = 'Link check (real requests to a local test server)';
  Future<ProbeResult> probe(String path, {Duration timeout = const Duration(seconds: 3), Map<String, String> headers = const {}}) =>
      StreamProber.probe(srcOf('$base$path', headers: headers), timeout: timeout);

  await check(g5, 'MP4 file: reachable, a video, speed measured', () async {
    final p = await probe('/video.mp4');
    need(p.usable && p.kind == StreamKind.http && p.status == 200, 'usable=${p.usable} kind=${p.kind}');
    need(p.kbps > 0, 'speed was not measured');
    return 'ok, ${p.kbps} kbps in ${p.latencyMs} ms';
  });
  await check(g5, 'live HLS: found, live, not a channel list', () async {
    final p = await probe('/live.m3u8');
    need(p.kind == StreamKind.hls && !p.isChannelPlaylist && p.hls?.isLive == true, 'kind=${p.kind} live=${p.hls?.isLive}');
    return 'HLS live';
  });
  await check(g5, 'recorded HLS (ENDLIST) is not live', () async {
    final p = await probe('/vod.m3u8');
    need(p.hls?.isLive == false, 'live=${p.hls?.isLive}');
    return 'HLS recorded';
  });
  await check(g5, 'HLS master: bitrate and Dolby audio found', () async {
    final p = await probe('/master.m3u8');
    need(p.hls != null && p.hls!.isMaster && p.hls!.maxKbps == 2500 && p.hls!.hasSoftAudio, 'hls=${p.hls?.maxKbps} soft=${p.hls?.hasSoftAudio}');
    return 'max ${p.hls!.maxKbps} kbps, soft-audio engines needed';
  });
  await check(g5, 'DASH manifest', () async {
    final p = await probe('/manifest.mpd');
    need(p.kind == StreamKind.dash, 'kind=${p.kind}');
    return 'DASH';
  });
  await check(g5, 'channel list is recognised and fully downloaded', () async {
    final src = srcOf('$base/channels.m3u');
    final p = await StreamProber.probe(src);
    need(p.isChannelPlaylist, 'not seen as channel list');
    final text = await StreamProber.fetchText(src);
    need(text != null && M3uParser.parse(text).length == 3, 'entries: ${text == null ? 'no text' : M3uParser.parse(text).length}');
    return '3 channels downloaded and parsed';
  });
  await check(g5, 'web page is refused as "not a video"', () async {
    final p = await probe('/page.html');
    need(p.notVideo && !p.usable, 'notVideo=${p.notVideo}');
    return 'refused';
  });
  await check(g5, '404 / 403 / 503 give the right reason', () async {
    final a = await probe('/gone'), b = await probe('/deny'), c = await probe('/boom');
    need(a.error == ProbeError.gone, '404 -> ${a.error}');
    need(b.error == ProbeError.denied, '403 -> ${b.error}');
    need(c.error == ProbeError.server, '503 -> ${c.error}');
    return 'gone / denied / server';
  });
  await check(g5, 'redirect is followed', () async {
    final p = await probe('/redirect');
    need(p.usable && p.finalUrl.endsWith('/video.mp4'), 'final=${p.finalUrl}');
    return 'ended at ${p.finalUrl.replaceFirst(base, '')}';
  });
  await check(g5, 'redirect loop does not hang', () async {
    final p = await probe('/loop');
    need(!p.reachable, 'loop should fail');
    return 'stopped after the hop limit';
  });
  await check(g5, 'slow server times out', () async {
    final p = await probe('/slow', timeout: const Duration(seconds: 2));
    need(p.error == ProbeError.timeout, 'error=${p.error}');
    return 'timeout after 2 s';
  });
  await check(g5, 'link that needs a Referer works only with the header', () async {
    final without = await probe('/need-header');
    final withHeader = await probe('/need-header', headers: {'Referer': 'https://ref.example'});
    need(without.error == ProbeError.denied, 'without header -> ${without.error}');
    need(withHeader.usable, 'with header -> ${withHeader.error}');
    return 'denied without, plays with';
  });
  await check(g5, 'closed port is reported as offline', () async {
    final dead = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = dead.port;
    await dead.close(force: true);
    final p = await StreamProber.probe(srcOf('http://127.0.0.1:$port/x.mp4'), timeout: const Duration(seconds: 3));
    need(!p.reachable && (p.error == ProbeError.offline || p.error == ProbeError.timeout), 'error=${p.error}');
    return p.error.name;
  });
  await check(g5, 'rtsp camera address: TCP reachability check', () async {
    final p = await StreamProber.probe(srcOf('rtsp://127.0.0.1:${server.port}/cam'), timeout: const Duration(seconds: 3));
    need(p.reachable && p.kind == StreamKind.rtsp, 'reachable=${p.reachable} kind=${p.kind}');
    return 'port answers';
  });

  // ---------------- The whole "open this link" decision ----------------
  const g6 = 'Open a link, start to finish (repair, safety, check, decision)';
  final cases = <String, String>{
    'http//127.0.0.1:${server.port}/video.mp4': 'play',
    '127.0.0.1:${server.port}/live.m3u8': 'play',
    '$base/channels.m3u': 'channel-list',
    '$base/page.html': 'refused: not-a-video',
    '$base/gone': 'refused: gone',
    'https://example.com/xxx/live.m3u8': 'blocked',
    'http://abcdefghijklmnop.onion/s': 'blocked',
    'https://youtu.be/dQw4w9WgXcQ': 'youtube-player',
    'https://www.youtube.com/@somechannel': 'refused: youtube-not-a-video',
    'hello world': 'refused: noLink',
    '': 'refused: empty',
  };
  for (final e in cases.entries) {
    await check(g6, '"${e.key.replaceAll(base, '<server>').replaceAll('127.0.0.1:${server.port}', '<server>')}" -> ${e.value}', () async {
      final got = await decide(e.key);
      need(got == e.value, 'got "$got"');
      return got;
    });
  }

  await server.close(force: true);

  // ---------------- Report ----------------
  final failed = _rows.where((r) => !r.ok).length;
  final out = StringBuffer()
    ..writeln('## Streaming self-check: ${failed == 0 ? 'ALL ${_rows.length} CHECKS PASSED' : '$failed of ${_rows.length} CHECKS FAILED'}')
    ..writeln();
  String? group;
  for (final r in _rows) {
    if (r.group != group) {
      group = r.group;
      out
        ..writeln()
        ..writeln('### $group')
        ..writeln()
        ..writeln('| Result | Check | Detail |')
        ..writeln('|---|---|---|');
    }
    out.writeln('| ${r.ok ? 'PASS' : '**FAIL**'} | ${r.name.replaceAll('|', '/')} | ${r.detail.replaceAll('|', '/').replaceAll('\n', ' ')} |');
  }
  print(out);
  exit(failed == 0 ? 0 : 1);
}
