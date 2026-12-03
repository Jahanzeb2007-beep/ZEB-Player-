/// Shared types for the ZEB streaming module. Pure Dart: no Flutter, no network.
enum StreamKind { http, hls, dash, rtsp, rtmp, udp, playlist, youtube, unknown }

class StreamSource {
  const StreamSource({
    required this.original,
    required this.url,
    required this.kind,
    this.headers = const {},
    this.title = '',
    this.youtubeId,
  });

  /// Exactly what the user pasted.
  final String original;

  /// The cleaned, ready-to-play link.
  final String url;
  final StreamKind kind;

  /// Extra HTTP headers (User-Agent, Referer, ...) that belong to this one stream only.
  final Map<String, String> headers;
  final String title;
  final String? youtubeId;

  Uri get uri => Uri.parse(url);
  String get host => uri.host;

  /// Live-only transports: no total length, no seeking.
  bool get isLiveTransport =>
      kind == StreamKind.rtsp ||
      kind == StreamKind.rtmp ||
      kind == StreamKind.udp;

  StreamSource copyWith(
          {String? url,
          StreamKind? kind,
          Map<String, String>? headers,
          String? title}) =>
      StreamSource(
        original: original,
        url: url ?? this.url,
        kind: kind ?? this.kind,
        headers: headers ?? this.headers,
        title: title ?? this.title,
        youtubeId: youtubeId,
      );
}
