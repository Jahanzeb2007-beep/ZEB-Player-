import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import '../../core/stability/ignored_error.dart';

/// Result of reading an HTTP Range header. start == -1 means "not satisfiable" (416).
class ByteRange {
  const ByteRange(this.start, this.end);
  final int start, end;
  bool get satisfiable => start >= 0;
  int get length => end - start + 1;
}

/// Tiny HTTP server on the phone: the TV (Chromecast) downloads the video from here.
/// - Starts only while casting, stops on disconnect.
/// - Random secret path per file; answers ONLY the connected TV's address.
/// - Supports Range requests (seeking on the TV) and CORS (the Cast receiver needs it).
class CastMediaServer {
  HttpServer? _srv;
  StreamSubscription<HttpRequest>? _sub;
  String? _ip;
  String? _allowed;
  final _files = <String, ({File file, String type})>{};
  final _texts = <String, ({String body, String type})>{};
  final _rnd = math.Random.secure();

  /// Extra areas of this server with their own rules (the TV-browser page lives under /tv/).
  /// A handler answers by itself, including who may ask.
  final _routes = <String, Future<void> Function(HttpRequest)>{};

  bool get running => _srv != null;
  int get port => _srv?.port ?? 0;
  String? get ip => _ip;

  void registerRoute(
    String prefix,
    Future<void> Function(HttpRequest) handler,
  ) => _routes[prefix] = handler;
  void unregisterRoute(String prefix) => _routes.remove(prefix);

  Future<void> start(String lanIp) async {
    if (_srv != null && _ip == lanIp) return;
    await stop();
    _ip = lanIp;
    _srv = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    _sub = _srv!.listen(_handle, onError: (Object _) {});
  }

  Future<void> stop() async {
    final s = _srv;
    _srv = null;
    _files.clear();
    _texts.clear();
    _routes.clear();
    _allowed = null;
    try {
      await _sub?.cancel();
    } on Object catch (caught) {
      ignoredError('cast_media_server.stop', caught);
    }
    _sub = null;
    try {
      await s?.close(force: true);
    } on Object catch (caught) {
      ignoredError('cast_media_server.stop', caught);
    }
  }

  /// Only this client address may download (the TV).
  void allowOnly(String clientIp) => _allowed = clientIp;
  void allowAll() => _allowed = null;

  String addFile(File f, String contentType) {
    final t = _token();
    _files[t] = (file: f, type: contentType);
    final name = Uri.encodeComponent(
      f.uri.pathSegments.isNotEmpty ? f.uri.pathSegments.last : 'video',
    );
    return 'http://$_ip:${_srv!.port}/f/$t/$name';
  }

  String addText(String body, String contentType, String ext) {
    final t = _token();
    _texts[t] = (body: body, type: contentType);
    return 'http://$_ip:${_srv!.port}/t/$t.$ext';
  }

  String _token() => List.generate(
    16,
    (_) => _rnd.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  Future<void> _handle(HttpRequest r) async {
    final res = r.response;
    try {
      res.headers
        ..set('Access-Control-Allow-Origin', '*')
        ..set('Access-Control-Allow-Headers', 'Range, Content-Type')
        ..set(
          'Access-Control-Expose-Headers',
          'Content-Range, Accept-Ranges, Content-Length',
        )
        ..set('Accept-Ranges', 'bytes');
      if (r.method == 'OPTIONS') {
        res.statusCode = 204;
        await res.close();
        return;
      }
      for (final e in _routes.entries) {
        if (r.uri.path.startsWith(e.key)) {
          await e.value(r);
          return;
        }
      }
      final peer = r.connectionInfo?.remoteAddress.address;
      if (_allowed != null && peer != _allowed) {
        res.statusCode = HttpStatus.forbidden;
        await res.close();
        return;
      }
      final seg = r.uri.pathSegments;
      if (seg.length >= 2 && seg[0] == 't') {
        final key = seg[1].split('.').first;
        final t = _texts[key];
        if (t == null) return _notFound(res);
        final bytes = utf8.encode(t.body);
        res.headers.set('Content-Type', '${t.type}; charset=utf-8');
        res.headers.contentLength = bytes.length;
        if (r.method != 'HEAD') res.add(bytes);
        await res.close();
        return;
      }
      if (seg.length >= 2 && seg[0] == 'f') {
        final item = _files[seg[1]];
        if (item == null) return _notFound(res);
        await serveFile(r, item.file, item.type);
        return;
      }
      unawaited(_notFound(res));
    } on Object catch (_) {
      // The TV closed the connection (normal when seeking). Nothing to do.
      try {
        await res.close();
      } on Object catch (caught) {
        ignoredError('cast_media_server._handle', caught);
      }
    }
  }

  /// Sends [file] with Range support (seeking). Used for the Cast link and the TV-browser page.
  Future<void> serveFile(HttpRequest r, File file, String type) async {
    final res = r.response;
    try {
      if (!await file.exists()) return _notFound(res);
      final len = await file.length();
      res.headers.set('Content-Type', type);
      // DLNA TVs (older Samsung / LG / Sony) ask for this header and refuse to play or seek without it.
      // OP=01 = byte ranges are supported; FLAGS = streaming + background transfer + DLNA v1.5.
      res.headers.set('transferMode.dlna.org', 'Streaming');
      if (r.headers.value('getcontentFeatures.dlna.org') == '1') {
        res.headers.set(
          'contentFeatures.dlna.org',
          'DLNA.ORG_OP=01;DLNA.ORG_CI=0;DLNA.ORG_FLAGS=01700000000000000000000000000000',
        );
      }
      final range = CastRange.parse(
        r.headers.value(HttpHeaders.rangeHeader),
        len,
      );
      if (range != null && !range.satisfiable) {
        res.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        res.headers.set('Content-Range', 'bytes */$len');
        await res.close();
        return;
      }
      if (range == null) {
        res.statusCode = HttpStatus.ok;
        res.headers.contentLength = len;
        if (r.method != 'HEAD' && len > 0) await res.addStream(file.openRead());
      } else {
        res.statusCode = HttpStatus.partialContent;
        res.headers.set(
          'Content-Range',
          'bytes ${range.start}-${range.end}/$len',
        );
        res.headers.contentLength = range.length;
        if (r.method != 'HEAD')
          await res.addStream(file.openRead(range.start, range.end + 1));
      }
      await res.close();
    } on Object catch (_) {
      try {
        await res.close();
      } on Object catch (caught) {
        ignoredError('cast_media_server.serveFile', caught);
      }
    }
  }

  Future<void> _notFound(HttpResponse res) async {
    res.statusCode = HttpStatus.notFound;
    await res.close();
  }
}

class CastRange {
  /// null = no usable Range header (send the whole file).
  static ByteRange? parse(String? header, int len) {
    if (header == null || !header.startsWith('bytes=') || len <= 0) return null;
    final spec = header.substring(6).split(',').first.trim();
    final dash = spec.indexOf('-');
    if (dash < 0) return null;
    final a = spec.substring(0, dash).trim(),
        b = spec.substring(dash + 1).trim();
    if (a.isEmpty) {
      final n = int.tryParse(b);
      if (n == null || n <= 0) return null;
      return ByteRange(math.max(0, len - n), len - 1);
    }
    final s = int.tryParse(a);
    if (s == null || s < 0) return null;
    if (s >= len) return const ByteRange(-1, -1);
    var e = b.isEmpty ? len - 1 : (int.tryParse(b) ?? len - 1);
    if (e >= len) e = len - 1;
    if (e < s) return null;
    return ByteRange(s, e);
  }
}

/// What the TV is told the file is. Null extension = unknown.
class CastMime {
  static String forName(String name) {
    final i = name.lastIndexOf('.');
    final ext = i < 0 ? '' : name.substring(i + 1).toLowerCase();
    return switch (ext) {
      'mp4' || 'm4v' => 'video/mp4',
      'mkv' => 'video/x-matroska',
      'webm' => 'video/webm',
      'mov' => 'video/quicktime',
      '3gp' => 'video/3gpp',
      'ts' || 'm2ts' || 'mts' => 'video/mp2t',
      'avi' => 'video/x-msvideo',
      'mpg' || 'mpeg' => 'video/mpeg',
      'flv' => 'video/x-flv',
      'wmv' => 'video/x-ms-wmv',
      'mp3' => 'audio/mpeg',
      'm4a' => 'audio/mp4',
      'aac' => 'audio/aac',
      'flac' => 'audio/flac',
      'ogg' || 'oga' || 'opus' => 'audio/ogg',
      'wav' => 'audio/wav',
      'm3u8' => 'application/x-mpegURL',
      'mpd' => 'application/dash+xml',
      _ => 'video/mp4',
    };
  }

  /// SubRip (.srt) -> WebVTT, the only subtitle format the Cast receiver reads.
  static String srtToVtt(String srt) {
    var t = srt.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    if (t.startsWith('\uFEFF')) t = t.substring(1);
    t = t.replaceAllMapped(
      RegExp(r'(\d{1,2}:\d{2}:\d{2}),(\d{3})'),
      (m) => '${m[1]}.${m[2]}',
    );
    return 'WEBVTT\n\n$t';
  }
}
