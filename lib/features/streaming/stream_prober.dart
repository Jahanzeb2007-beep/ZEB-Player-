import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'stream_models.dart';
import 'stream_security.dart';

enum ProbeError { none, timeout, offline, denied, gone, server, tls, blocked }

class HlsInfo {
  const HlsInfo({
    required this.isMaster,
    this.isLive,
    this.maxKbps = 0,
    this.codecs = const {},
  });
  final bool isMaster;

  /// null when it cannot be told from a master playlist.
  final bool? isLive;
  final int maxKbps;
  final Set<String> codecs;

  bool get hasSoftAudio => codecs.any(
    (c) => c.startsWith('ac-3') || c.startsWith('ec-3') || c.startsWith('dts'),
  );
}

class ProbeResult {
  const ProbeResult({
    required this.reachable,
    required this.finalUrl,
    this.status,
    this.mime,
    this.latencyMs = 0,
    this.kind = StreamKind.unknown,
    this.isChannelPlaylist = false,
    this.notVideo = false,
    this.hls,
    this.kbps = 0,
    this.error = ProbeError.none,
  });

  final bool reachable;
  final String finalUrl;
  final int? status;
  final String? mime;
  final int latencyMs;
  final StreamKind kind;

  /// A list of many channels (M3U), not one stream.
  final bool isChannelPlaylist;

  /// A web page or data file, not a video.
  final bool notVideo;
  final HlsInfo? hls;

  /// Rough download speed measured on the first bytes (0 = not measured).
  final int kbps;
  final ProbeError error;

  bool get usable => reachable && !notVideo;
}

/// Looks at a link before playing: does it answer, is it really a video, is it a channel
/// list, how fast is the connection. Only the first 64 KB are read.
class StreamProber {
  StreamProber._();

  static Future<ProbeResult> probe(
    StreamSource s, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final scheme = s.uri.scheme.toLowerCase();
    if (scheme == 'http' || scheme == 'https') return _http(s, timeout);
    return _tcp(s, timeout);
  }

  /// Downloads a whole (small) text playlist, e.g. a channel list. Max 4 MB.
  static Future<String?> fetchText(
    StreamSource s, {
    Duration timeout = const Duration(seconds: 15),
    int maxBytes = 4 * 1024 * 1024,
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      var uri = s.uri;
      for (var hop = 0; hop <= StreamSecurity.maxRedirects; hop++) {
        final req = await client.getUrl(uri).timeout(timeout);
        req.followRedirects = false;
        _applyHeaders(req, s.headers);
        final res = await req.close().timeout(timeout);
        if (res.isRedirect) {
          final loc = res.headers.value(HttpHeaders.locationHeader);
          await res.drain<void>();
          if (loc == null) return null;
          final next = uri.resolve(loc);
          // A redirect may not downgrade to http or lead to a program/other-app link.
          if (!StreamSecurity.vetRedirect(uri, next).allowed) return null;
          uri = next;
          continue;
        }
        if (res.statusCode >= 400) return null;
        final b = BytesBuilder(copy: false);
        await for (final c in res.timeout(timeout)) {
          b.add(c);
          if (b.length >= maxBytes) break;
        }
        return utf8.decode(b.takeBytes(), allowMalformed: true);
      }
    } on Object catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
    return null;
  }

  static void _applyHeaders(
    HttpClientRequest req,
    Map<String, String> headers,
  ) {
    req.headers.set(
      HttpHeaders.userAgentHeader,
      headers['User-Agent'] ?? 'ZEBPlayer/1.0 (Android)',
    );
    headers.forEach((k, v) {
      if (k.toLowerCase() != 'user-agent') req.headers.set(k, v);
    });
  }

  static Future<ProbeResult> _tcp(StreamSource s, Duration timeout) async {
    final u = s.uri;
    final scheme = u.scheme.toLowerCase();
    final defaultPort = switch (scheme) {
      'rtsp' => 554,
      'rtsps' => 322,
      'rtmp' => 1935,
      'rtmps' => 443,
      'rtmpt' => 80,
      _ => 0,
    };
    final port = u.hasPort ? u.port : defaultPort;
    // UDP / RTP / SRT cannot be checked with a connection: let the engines try.
    if (port == 0)
      return ProbeResult(reachable: true, finalUrl: s.url, kind: s.kind);
    final sw = Stopwatch()..start();
    try {
      final sock = await Socket.connect(u.host, port, timeout: timeout);
      sock.destroy();
      return ProbeResult(
        reachable: true,
        finalUrl: s.url,
        kind: s.kind,
        latencyMs: sw.elapsedMilliseconds,
      );
    } on TimeoutException {
      return ProbeResult(
        reachable: false,
        finalUrl: s.url,
        kind: s.kind,
        error: ProbeError.timeout,
      );
    } on Object catch (_) {
      return ProbeResult(
        reachable: false,
        finalUrl: s.url,
        kind: s.kind,
        error: ProbeError.offline,
      );
    }
  }

  static Future<ProbeResult> _http(StreamSource s, Duration timeout) async {
    final client = HttpClient()..connectionTimeout = timeout;
    final sw = Stopwatch()..start();
    var uri = s.uri;
    try {
      for (var hop = 0; hop <= StreamSecurity.maxRedirects; hop++) {
        final req = await client.getUrl(uri).timeout(timeout);
        req.followRedirects = false;
        _applyHeaders(req, s.headers);
        req.headers.set(HttpHeaders.rangeHeader, 'bytes=0-65535');
        final res = await req.close().timeout(timeout);
        if (res.isRedirect) {
          final loc = res.headers.value(HttpHeaders.locationHeader);
          await res.drain<void>();
          if (loc == null) break;
          final next = uri.resolve(loc);
          // Security gate: no https -> http, no program/archive/other-app link, same rules as the first link.
          if (!StreamSecurity.vetRedirect(uri, next).allowed) {
            return ProbeResult(
              reachable: false,
              finalUrl: uri.toString(),
              error: ProbeError.blocked,
            );
          }
          uri = next;
          continue;
        }
        final latency = sw.elapsedMilliseconds;
        final code = res.statusCode;
        if (code == 401 || code == 403) {
          await res.drain<void>();
          return ProbeResult(
            reachable: false,
            finalUrl: uri.toString(),
            status: code,
            latencyMs: latency,
            error: ProbeError.denied,
          );
        }
        if (code == 404 || code == 410) {
          await res.drain<void>();
          return ProbeResult(
            reachable: false,
            finalUrl: uri.toString(),
            status: code,
            latencyMs: latency,
            error: ProbeError.gone,
          );
        }
        if (code >= 500) {
          await res.drain<void>();
          return ProbeResult(
            reachable: false,
            finalUrl: uri.toString(),
            status: code,
            latencyMs: latency,
            error: ProbeError.server,
          );
        }
        final mime = res.headers.contentType?.mimeType.toLowerCase();
        final dl = Stopwatch()..start();
        final b = BytesBuilder(copy: false);
        await for (final c in res.timeout(timeout)) {
          b.add(c);
          if (b.length >= 65536) break;
        }
        final bytes = b.takeBytes();
        final micros = dl.elapsedMicroseconds;
        final kbps = (bytes.length >= 32768 && micros > 0)
            ? (bytes.length * 8 * 1000 / micros).round()
            : 0;
        final c = classify(mime, bytes);
        // Security gate: a "video" that starts like a program, an archive or a script is refused
        // before any decoder sees it. (Web pages / data files keep their friendlier "not a video".)
        if (!c.notVideo && !StreamSecurity.vetResponse(mime, bytes).allowed) {
          return ProbeResult(
            reachable: false,
            finalUrl: uri.toString(),
            status: code,
            mime: mime,
            latencyMs: latency,
            error: ProbeError.blocked,
          );
        }
        return ProbeResult(
          reachable: true,
          finalUrl: uri.toString(),
          status: code,
          mime: mime,
          latencyMs: latency,
          kind: c.kind,
          isChannelPlaylist: c.channelList,
          notVideo: c.notVideo,
          hls: c.hls,
          kbps: kbps,
        );
      }
      return ProbeResult(
        reachable: false,
        finalUrl: uri.toString(),
        error: ProbeError.gone,
      );
    } on TimeoutException {
      return ProbeResult(
        reachable: false,
        finalUrl: uri.toString(),
        error: ProbeError.timeout,
      );
    } on HandshakeException {
      return ProbeResult(
        reachable: false,
        finalUrl: uri.toString(),
        error: ProbeError.tls,
      );
    } on Object catch (_) {
      return ProbeResult(
        reachable: false,
        finalUrl: uri.toString(),
        error: ProbeError.offline,
      );
    } finally {
      client.close(force: true);
    }
  }

  /// Works out what the first bytes are. Public so it can be unit-tested.
  static ({StreamKind kind, bool channelList, bool notVideo, HlsInfo? hls})
  classify(String? mime, Uint8List bytes) {
    final text = latin1
        .decode(bytes.length > 4096 ? bytes.sublist(0, 4096) : bytes)
        .replaceFirst('\u00EF\u00BB\u00BF', '')
        .trimLeft();
    final lower = text.toLowerCase();

    if (text.startsWith('#EXTM3U')) {
      final isHls =
          text.contains('#EXT-X-TARGETDURATION') ||
          text.contains('#EXT-X-STREAM-INF') ||
          text.contains('#EXT-X-MEDIA-SEQUENCE') ||
          text.contains('#EXT-X-PLAYLIST-TYPE');
      if (isHls)
        return (
          kind: StreamKind.hls,
          channelList: false,
          notVideo: false,
          hls: _hls(text),
        );
      return (
        kind: StreamKind.playlist,
        channelList: true,
        notVideo: false,
        hls: null,
      );
    }
    if ((lower.startsWith('<?xml') && lower.contains('<mpd')) ||
        lower.startsWith('<mpd')) {
      return (
        kind: StreamKind.dash,
        channelList: false,
        notVideo: false,
        hls: null,
      );
    }
    final looksHtml =
        (mime?.contains('html') ?? false) ||
        lower.startsWith('<!doctype html') ||
        lower.startsWith('<html');
    final looksData =
        (mime?.contains('json') ?? false) ||
        lower.startsWith('{') ||
        lower.startsWith('[') ||
        (mime?.contains('xml') ?? false) ||
        lower.startsWith('<?xml');
    if (looksHtml || looksData)
      return (
        kind: StreamKind.unknown,
        channelList: false,
        notVideo: true,
        hls: null,
      );

    if (_hasMediaSignature(bytes))
      return (
        kind: StreamKind.http,
        channelList: false,
        notVideo: false,
        hls: null,
      );
    final mediaMime =
        mime != null &&
        (mime.startsWith('video/') ||
            mime.startsWith('audio/') ||
            mime == 'application/octet-stream' ||
            mime.contains('mpegurl') ||
            mime == 'application/ogg');
    if (mediaMime)
      return (
        kind: StreamKind.http,
        channelList: false,
        notVideo: false,
        hls: null,
      );
    // Plain text that is not a playlist: not a video.
    if (mime != null && mime.startsWith('text/'))
      return (
        kind: StreamKind.unknown,
        channelList: false,
        notVideo: true,
        hls: null,
      );
    // Unknown: let the engines try.
    return (
      kind: StreamKind.http,
      channelList: false,
      notVideo: false,
      hls: null,
    );
  }

  static bool _hasMediaSignature(Uint8List b) {
    if (b.length < 12) return false;
    bool at(int i, String s) {
      for (var k = 0; k < s.length; k++) {
        if (b[i + k] != s.codeUnitAt(k)) return false;
      }
      return true;
    }

    if (at(4, 'ftyp')) return true; // MP4 / MOV / M4A
    if (b[0] == 0x1A && b[1] == 0x45 && b[2] == 0xDF && b[3] == 0xA3)
      return true; // MKV / WebM
    if (at(0, 'FLV')) return true;
    if (at(0, 'OggS')) return true;
    if (at(0, 'RIFF')) return true; // AVI / WAV
    if (at(0, 'ID3')) return true; // MP3
    if (b[0] == 0xFF && (b[1] & 0xE0) == 0xE0) return true; // MP3 / AAC frame
    if (b.length >= 189 && b[0] == 0x47 && b[188] == 0x47)
      return true; // MPEG-TS
    if (at(0, 'icy') || at(0, 'ICY')) return true;
    return false;
  }

  static HlsInfo _hls(String text) {
    final isMaster = text.contains('#EXT-X-STREAM-INF');
    var maxKbps = 0;
    final codecs = <String>{};
    for (final m in RegExp(r'BANDWIDTH=(\d+)').allMatches(text)) {
      final v = (int.tryParse(m.group(1)!) ?? 0) ~/ 1000;
      if (v > maxKbps) maxKbps = v;
    }
    for (final m in RegExp(r'CODECS="([^"]+)"').allMatches(text)) {
      for (final c in m.group(1)!.split(',')) {
        codecs.add(c.trim().toLowerCase());
      }
    }
    final isLive = isMaster ? null : !text.contains('#EXT-X-ENDLIST');
    return HlsInfo(
      isMaster: isMaster,
      isLive: isLive,
      maxKbps: maxKbps,
      codecs: codecs,
    );
  }
}
