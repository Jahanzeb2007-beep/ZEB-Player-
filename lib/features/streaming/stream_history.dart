import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'stream_security.dart';

/// One saved link: what the person sees in the "Saved streams" list.
class StreamEntry {
  const StreamEntry({
    required this.url,
    required this.name,
    this.thumbPath,
    this.headers = const <String, String>{},
  });
  final String url;
  final String name;

  /// A picture file on this phone (null when there is none yet).
  final String? thumbPath;
  final Map<String, String> headers;
}

/// Makes a readable channel name out of a link, e.g.
/// `https://cdn.tv.example/live/geo-news/index.m3u8` -> "Geo News".
class StreamNames {
  StreamNames._();
  static const Set<String> _generic = <String>{
    'index', 'master', 'main', 'playlist', 'live', 'chunklist', 'stream',
    'streams', 'video', 'mono', 'hls', 'dash', 'manifest', 'play', 'playlist',
    'media', 'source', 'hd', 'sd', 'm3u8', 'mpd', 'ts', 'channel', 'tv',
    'get', 'watch', 'embed', 'cdn', 'out', 'v1', 'v2', 'v3',
  };

  static String fromUrl(String url) {
    final Uri? u = Uri.tryParse(url.split('|').first.trim());
    if (u == null || u.host.isEmpty) return url;
    final List<String> segs = u.pathSegments
        .where((String s) => s.isNotEmpty)
        .toList()
        .reversed
        .toList();
    for (final String raw in segs) {
      String s = Uri.decodeComponent(raw);
      final int dot = s.lastIndexOf('.');
      if (dot > 0 && s.length - dot <= 6) s = s.substring(0, dot);
      final String low = s.toLowerCase();
      if (_generic.contains(low)) continue;
      if (RegExp(r'^[0-9a-f]{16,}$', caseSensitive: false).hasMatch(s)) {
        continue; // a hash, not a name
      }
      if (RegExp(r'^\d+$').hasMatch(s)) continue;
      final String pretty = _pretty(s);
      if (pretty.length >= 2) return pretty;
    }
    final String host = u.host.startsWith('www.') ? u.host.substring(4) : u.host;
    return host;
  }

  static String _pretty(String s) {
    final String spaced = s.replaceAll(RegExp(r'[_\-+.]+'), ' ').trim();
    return spaced
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .map(
          (String w) => w == w.toUpperCase() && w.length <= 4
              ? w
              : w[0].toUpperCase() + w.substring(1),
        )
        .join(' ');
  }
}

/// Links people play, saved on this phone only (name + picture), newest first.
/// Nothing is sent anywhere except fetching a channel picture from the link's own site.
class StreamHistory {
  StreamHistory._();
  static const _key = 'stream.history.v1';
  static const _metaKey = 'stream.history.meta.v1';
  static const maxItems = 100;

  static Future<List<String>> load() async {
    final p = await SharedPreferences.getInstance();
    return p.getStringList(_key) ?? const [];
  }

  /// The list with names and pictures.
  static Future<List<StreamEntry>> entries() async {
    final p = await SharedPreferences.getInstance();
    final List<String> urls = p.getStringList(_key) ?? const <String>[];
    final Map<String, dynamic> meta = _readMeta(p);
    final List<StreamEntry> out = <StreamEntry>[];
    for (final String url in urls) {
      final Object? m = meta[url];
      String name = '';
      String? thumb;
      Map<String, String> headers = const <String, String>{};
      if (m is Map) {
        name = (m['name'] as String?) ?? '';
        final String? t = m['thumb'] as String?;
        if (t != null && t.isNotEmpty && File(t).existsSync()) thumb = t;
        final Object? h = m['headers'];
        if (h is Map) {
          headers = h.map(
            (Object? k, Object? v) => MapEntry(k.toString(), v.toString()),
          );
        }
      }
      out.add(
        StreamEntry(
          url: url,
          name: name.isEmpty ? StreamNames.fromUrl(url) : name,
          thumbPath: thumb,
          headers: headers,
        ),
      );
    }
    return out;
  }

  static Map<String, dynamic> _readMeta(SharedPreferences p) {
    try {
      final String? raw = p.getString(_metaKey);
      if (raw == null || raw.isEmpty) return <String, dynamic>{};
      final Object? d = jsonDecode(raw);
      return d is Map<String, dynamic> ? d : <String, dynamic>{};
    } on Object catch (_) {
      return <String, dynamic>{};
    }
  }

  /// Saves (or moves to the top) a link. [name] and [imageUrl] are optional: without a name it is
  /// taken from the link. A name the person typed themselves is never overwritten.
  static Future<void> add(
    String url, {
    String? name,
    String? imageUrl,
    Map<String, String> headers = const <String, String>{},
  }) async {
    final p = await SharedPreferences.getInstance();
    final List<String> list = (p.getStringList(_key) ?? <String>[])
        .where((e) => e != url)
        .toList();
    list.insert(0, url);
    final List<String> kept = list.take(maxItems).toList();
    final Map<String, dynamic> meta = _readMeta(p);
    for (final String gone in list.skip(maxItems)) {
      await _deleteThumb(meta[gone]);
      meta.remove(gone);
    }
    final Object? old = meta[url];
    final Map<String, dynamic> m = old is Map
        ? Map<String, dynamic>.from(old)
        : <String, dynamic>{};
    final bool typedByUser = m['custom'] == true;
    final String clean = (name ?? '').trim();
    if (!typedByUser) {
      final bool weak = clean.isEmpty || clean.contains('://');
      if (!weak) {
        m['name'] = clean;
      } else if ((m['name'] as String?)?.isNotEmpty != true) {
        m['name'] = StreamNames.fromUrl(url);
      }
    }
    if (headers.isNotEmpty) m['headers'] = headers;
    if (imageUrl != null && imageUrl.isNotEmpty) m['image'] = imageUrl;
    meta[url] = m;
    await p.setStringList(_key, kept);
    await p.setString(_metaKey, jsonEncode(meta));

    // Slow work happens in the background: the video must never wait for a picture.
    unawaited(_enrich(url));
  }

  /// A picture and (for YouTube) a real title, fetched once.
  static Future<void> _enrich(String url) async {
    try {
      final p = await SharedPreferences.getInstance();
      Map<String, dynamic> meta = _readMeta(p);
      final Object? cur = meta[url];
      if (cur is! Map) return;
      String? image = cur['image'] as String?;
      final bool hasThumb =
          (cur['thumb'] as String?)?.isNotEmpty == true &&
          File(cur['thumb'] as String).existsSync();
      final String? yt = _youtubeId(url);
      if (yt != null && cur['custom'] != true && cur['ytDone'] != true) {
        final Map<String, dynamic>? j = await _getJson(
          Uri.https('www.youtube.com', '/oembed', <String, String>{
            'url': 'https://www.youtube.com/watch?v=$yt',
            'format': 'json',
          }),
        );
        meta = _readMeta(p);
        final Object? c2 = meta[url];
        if (c2 is Map) {
          final Map<String, dynamic> m = Map<String, dynamic>.from(c2);
          final String? t = j?['title'] as String?;
          if (t != null && t.trim().isNotEmpty) m['name'] = t.trim();
          m['ytDone'] = true;
          meta[url] = m;
          await p.setString(_metaKey, jsonEncode(meta));
        }
        image ??= 'https://i.ytimg.com/vi/$yt/mqdefault.jpg';
      }
      if (!hasThumb && image != null && image.isNotEmpty) {
        final Uint8List? bytes = await _getBytes(Uri.tryParse(image));
        if (bytes != null) await saveThumbnail(url, bytes, onlyIfMissing: true);
      }
    } on Object catch (_) {
      // A missing picture is fine: the list still shows the name.
    }
  }

  static String? _youtubeId(String url) {
    final Uri? u = Uri.tryParse(url);
    if (u == null) return null;
    final String h = u.host.toLowerCase();
    if (h == 'youtu.be' && u.pathSegments.isNotEmpty) {
      return u.pathSegments.first;
    }
    if (h.endsWith('youtube.com') || h.endsWith('youtube-nocookie.com')) {
      final String? v = u.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      if (u.pathSegments.length >= 2 &&
          (u.pathSegments.first == 'embed' ||
              u.pathSegments.first == 'shorts' ||
              u.pathSegments.first == 'live')) {
        return u.pathSegments[1];
      }
    }
    return null;
  }

  static Future<Uint8List?> _getBytes(Uri? uri) async {
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      return null;
    }
    if (!StreamSecurity.vetUri(uri).allowed) return null;
    final HttpClient c = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final HttpClientRequest r = await c
          .getUrl(uri)
          .timeout(const Duration(seconds: 8));
      final HttpClientResponse resp = await r.close().timeout(
        const Duration(seconds: 8),
      );
      if (resp.statusCode != 200) return null;
      final BytesBuilder b = BytesBuilder(copy: false);
      await for (final List<int> chunk in resp.timeout(
        const Duration(seconds: 10),
      )) {
        b.add(chunk);
        if (b.length > 2 * 1024 * 1024) return null;
      }
      return b.takeBytes();
    } on Object catch (_) {
      return null;
    } finally {
      c.close(force: true);
    }
  }

  static Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final Uint8List? b = await _getBytes(uri);
    if (b == null) return null;
    try {
      final Object? d = jsonDecode(utf8.decode(b));
      return d is Map<String, dynamic> ? d : null;
    } on Object catch (_) {
      return null;
    }
  }

  /// Keeps a small picture for [url] on this phone (about 320 px wide).
  static Future<bool> saveThumbnail(
    String url,
    Uint8List bytes, {
    bool onlyIfMissing = false,
    bool rejectDark = false,
  }) async {
    try {
      final p = await SharedPreferences.getInstance();
      final Map<String, dynamic> meta = _readMeta(p);
      final Object? cur = meta[url];
      if (cur is! Map) return false;
      final Map<String, dynamic> m = Map<String, dynamic>.from(cur);
      final String? old = m['thumb'] as String?;
      if (onlyIfMissing && old != null && File(old).existsSync()) return false;
      final Uint8List? small = await _shrink(bytes, rejectDark: rejectDark);
      if (small == null) return false;
      final Directory base = await getApplicationSupportDirectory();
      final Directory dir = Directory('${base.path}/stream_thumbs');
      await dir.create(recursive: true);
      final String file =
          '${dir.path}/${sha1.convert(utf8.encode(url)).toString()}.png';
      await File(file).writeAsBytes(small, flush: true);
      m['thumb'] = file;
      meta[url] = m;
      await p.setString(_metaKey, jsonEncode(meta));
      return true;
    } on Object catch (_) {
      return false;
    }
  }

  static Future<Uint8List?> _shrink(
    Uint8List bytes, {
    bool rejectDark = false,
  }) async {
    final ui.Codec codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 320,
    );
    final ui.FrameInfo f = await codec.getNextFrame();
    if (rejectDark) {
      // A frame that is (almost) all black is not a useful picture: try again later.
      final ByteData? raw = await f.image.toByteData();
      if (raw != null && raw.lengthInBytes >= 4) {
        int sum = 0, n = 0;
        for (int i = 0; i + 3 < raw.lengthInBytes; i += 4 * 37) {
          sum += raw.getUint8(i) + raw.getUint8(i + 1) + raw.getUint8(i + 2);
          n += 3;
        }
        if (n > 0 && sum / n < 10) return null;
      }
    }
    final ByteData? d = await f.image.toByteData(format: ui.ImageByteFormat.png);
    return d?.buffer.asUint8List();
  }

  /// True when [url] already has a usable picture.
  static Future<bool> hasThumbnail(String url) async {
    final p = await SharedPreferences.getInstance();
    final Object? m = _readMeta(p)[url];
    final String? t = m is Map ? m['thumb'] as String? : null;
    return t != null && t.isNotEmpty && File(t).existsSync();
  }

  /// The person chose a name: it is kept from now on.
  static Future<void> rename(String url, String name) async {
    final String clean = name.trim();
    if (clean.isEmpty) return;
    final p = await SharedPreferences.getInstance();
    final Map<String, dynamic> meta = _readMeta(p);
    final Object? cur = meta[url];
    final Map<String, dynamic> m = cur is Map
        ? Map<String, dynamic>.from(cur)
        : <String, dynamic>{};
    m['name'] = clean;
    m['custom'] = true;
    meta[url] = m;
    await p.setString(_metaKey, jsonEncode(meta));
  }

  static Future<void> remove(String url) async {
    final p = await SharedPreferences.getInstance();
    final list = (p.getStringList(_key) ?? <String>[])
        .where((e) => e != url)
        .toList();
    await p.setStringList(_key, list);
    final Map<String, dynamic> meta = _readMeta(p);
    await _deleteThumb(meta[url]);
    meta.remove(url);
    await p.setString(_metaKey, jsonEncode(meta));
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    final Map<String, dynamic> meta = _readMeta(p);
    for (final Object? m in meta.values) {
      await _deleteThumb(m);
    }
    await p.remove(_key);
    await p.remove(_metaKey);
  }

  static Future<void> _deleteThumb(Object? m) async {
    try {
      final String? t = m is Map ? m['thumb'] as String? : null;
      if (t != null && t.isNotEmpty) {
        final File f = File(t);
        if (f.existsSync()) await f.delete();
      }
    } on Object catch (_) {}
  }
}
