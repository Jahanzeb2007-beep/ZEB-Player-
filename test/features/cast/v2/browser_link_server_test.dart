import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/browser_link_server.dart';

void main() {
  test('serves token page to allowed local IP', () async {
    final s = BrowserLinkServer(allowedTvIp: '127.0.0.1');
    final u = await s.start();
    final c = HttpClient();
    final r = await c.getUrl(u);
    final x = await r.close();
    expect(x.statusCode, 200);
    await x.drain<void>();
    c.close();
    await s.dispose();
  });
}
