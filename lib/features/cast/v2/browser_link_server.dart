import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;
import 'browser_link_page.dart';

class BrowserLinkServer {
  BrowserLinkServer({required this.allowedTvIp, this.port = 0});
  final String allowedTvIp;
  final int port;
  HttpServer? _server;
  StreamSubscription<HttpRequest>? _sub;
  String _token = '';
  final StreamController<Map<String, Object?>> _commands =
      StreamController.broadcast();
  Stream<Map<String, Object?>> get commands => _commands.stream;
  Uri? get uri => _server == null
      ? null
      : Uri(
          scheme: 'http',
          host: _server!.address.address,
          port: _server!.port,
          path: _token,
        );

  /// Secret path of the page (12 letters/digits, about 62 bits, from the secure random generator); the old time-based token could be guessed.
  static String _newToken() {
    final r = Random.secure();
    const a = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List<String>.generate(12, (_) => a[r.nextInt(a.length)]).join();
  }

  Future<Uri> start() async {
    _token = _newToken();
    _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _sub = _server!.listen(_handle, onError: (Object _) {});
    return uri!;
  }

  Future<void> _handle(HttpRequest q) async {
    if (q.connectionInfo?.remoteAddress.address != allowedTvIp ||
        q.uri.pathSegments.isEmpty ||
        q.uri.pathSegments.first != _token) {
      q.response.statusCode = 403;
      await q.response.close();
      return;
    }
    if (q.method == 'GET' && q.uri.path == '/$_token') {
      q.response.headers.contentType = ContentType.html;
      q.response.write(browserPlayerHtml);
      await q.response.close();
      return;
    }
    if (q.method == 'POST' && q.uri.path == '/$_token/control') {
      if (q.contentLength < 0 || q.contentLength > 65536) {
        q.response.statusCode = 413;
        await q.response.close();
        return;
      }
      try {
        _commands.add(
          (jsonDecode(await utf8.decoder.bind(q).join()) as Map)
              .cast<String, Object?>(),
        );
      } on Object {
        /* bad body: ignored */
      }
      q.response.statusCode = 202;
      await q.response.close();
      return;
    }
    q.response.statusCode = 404;
    await q.response.close();
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
    await _server?.close(force: true);
    await _commands.close();
    _server = null;
  }
}
