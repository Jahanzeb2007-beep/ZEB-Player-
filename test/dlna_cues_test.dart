import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/browser_link.dart';
import 'package:zeb_player/features/cast/cast_cues.dart';
import 'package:zeb_player/features/cast/cast_media_server.dart';
import 'package:zeb_player/features/cast/cast_models.dart';
import 'package:zeb_player/features/cast/dlna_discovery.dart';
import 'package:zeb_player/features/cast/dlna_session.dart';
import 'package:zeb_player/features/cast/kodi_session.dart';
import 'dart:convert';
import 'dart:io';

void main() {
  group('DLNA', () {
    test('SSDP answer gives the description address', () {
      const p = 'HTTP/1.1 200 OK\r\nCACHE-CONTROL: max-age=1800\r\nLocation: http://192.168.1.9:49152/desc.xml\r\nST: x\r\n\r\n';
      expect(DlnaDiscovery.parseLocation(p), 'http://192.168.1.9:49152/desc.xml');
      expect(DlnaDiscovery.parseLocation('HTTP/1.1 200 OK\r\n\r\n'), isNull);
    });

    test('device description becomes a device with its control addresses', () {
      const xml = '<root><URLBase>http://192.168.1.9:49152/</URLBase><device><friendlyName>Living &amp; Room</friendlyName>'
          '<manufacturer>Acme</manufacturer><modelName>Box1</modelName><UDN>uuid:abc</UDN><serviceList>'
          '<service><serviceType>urn:schemas-upnp-org:service:RenderingControl:1</serviceType><controlURL>/rc</controlURL></service>'
          '<service><serviceType>urn:schemas-upnp-org:service:AVTransport:1</serviceType><controlURL>/av</controlURL></service>'
          '</serviceList></device></root>';
      final d = DlnaDiscovery.parseDescription(xml, 'http://192.168.1.9:49152/desc.xml')!;
      expect(d.dlna, isTrue);
      expect(d.name, 'Living & Room');
      expect(d.model, 'Acme Box1');
      expect(d.avControlUrl, 'http://192.168.1.9:49152/av');
      expect(d.renderControlUrl, 'http://192.168.1.9:49152/rc');
    });

    test('a device without AVTransport is left out', () {
      expect(DlnaDiscovery.parseDescription('<root><device><friendlyName>Printer</friendlyName></device></root>', 'http://1.2.3.4/d.xml'), isNull);
    });

    test('times and SOAP text', () {
      expect(DlnaSession.hms(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
      expect(DlnaSession.parseHms('01:30:00.500'), 5400500);
      expect(DlnaSession.parseHms('NOT_IMPLEMENTED'), isNull);
      final body = DlnaSession.soapBody('urn:schemas-upnp-org:service:AVTransport:1', 'Seek', {'InstanceID': '0', 'Target': '0:00:05'});
      expect(body, contains('<u:Seek xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">'));
      expect(body, contains('<Target>0:00:05</Target>'));
      expect(DlnaSession.didl('http://a/b?x=1&y=2', 'video/mp4', 'A & B'), contains('A &amp; B'));
    });
  });

  group('Subtitles for the TV', () {
    test('cues become WebVTT (any language)', () {
      final vtt = cuesToVtt([
        (start: const Duration(seconds: 1, milliseconds: 500), end: const Duration(seconds: 3), text: 'یہ ایک ٹیسٹ ہے'),
        (start: Duration.zero, end: const Duration(seconds: 1), text: 'Tom & Jerry'),
      ]);
      expect(vtt.startsWith('WEBVTT'), isTrue);
      expect(vtt, contains('00:00:01.500 --> 00:00:03.000'));
      expect(vtt, contains('Tom &amp; Jerry'));
      expect(vtt.indexOf('Tom'), lessThan(vtt.indexOf('یہ')));
    });

    test('subtitle style uses the Cast protocol names', () {
      final j = const CastSubStyle(scale: 1.4, textColor: 0xFFEB3B, bgOpacity: 1).toJson();
      expect(j['foregroundColor'], '#FFEB3BFF');
      expect(j['backgroundColor'], '#000000FF');
      expect(j['fontScale'], 1.4);
    });
  });

  group('Kodi and TV browser', () {
    test('Kodi time object both ways', () {
      expect(KodiSession.timeJson(const Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 4)),
          {'hours': 1, 'minutes': 2, 'seconds': 3, 'milliseconds': 4});
      expect(KodiSession.parseTimeJson({'hours': 0, 'minutes': 1, 'seconds': 5, 'milliseconds': 500}), 65500);
      expect(KodiSession.parseTimeJson('x'), isNull);
    });

    test('TV page is served only under the secret address', () async {
      final server = CastMediaServer();
      await server.start('127.0.0.1');
      final hub = BrowserLinkHub(server)..start();
      final c = HttpClient();
      final ok = await (await c.getUrl(Uri.parse('http://127.0.0.1:${server.port}${hub.prefix}'))).close();
      expect(ok.statusCode, 200);
      await ok.drain<void>();
      final bad = await (await c.getUrl(Uri.parse('http://127.0.0.1:${server.port}/tv/wrongx'))).close();
      expect(bad.statusCode, 404);
      await bad.drain<void>();
      expect(hub.token.length, 6);
      expect(BrowserLinkHub.pageHtml, contains('/poll?'));
      c.close(force: true);
      hub.close();
      await server.stop();
    });

    test('a poll carries the commands the page has not seen yet', () async {
      final server = CastMediaServer();
      await server.start('127.0.0.1');
      final hub = BrowserLinkHub(server)..start();
      hub.send('pause');
      hub.send('seek', {'t': 12.5});
      final c = HttpClient();
      final r = await (await c.getUrl(Uri.parse('http://127.0.0.1:${server.port}${hub.prefix}/poll?a=1&t=0'))).close();
      final body = await r.transform(utf8.decoder).join();
      expect(body, contains('"seek"'));
      expect(body, isNot(contains('"pause"')));
      c.close(force: true);
      hub.close();
      await server.stop();
    });
  });
}
