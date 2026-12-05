import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';
import 'package:zeb_player/features/cast/v2/dlna_discovery.dart';
import 'package:zeb_player/features/cast/v2/dlna_session.dart';

void main() {
  // Talk to the small local test server for real (the Flutter test binding may block web calls).
  setUpAll(() => HttpOverrides.global = null);

  group('DlnaTime', () {
    test('reads the clock text a TV sends', () {
      expect(DlnaTime.parse('0:01:05'), const Duration(minutes: 1, seconds: 5));
      expect(DlnaTime.parse('01:30:00'), const Duration(hours: 1, minutes: 30));
      expect(
        DlnaTime.parse('00:00:01.5'),
        const Duration(seconds: 1, milliseconds: 500),
      );
    });

    test('unknown or empty values give null, never a wrong time', () {
      expect(DlnaTime.parse('NOT_IMPLEMENTED'), isNull);
      expect(DlnaTime.parse(''), isNull);
      expect(DlnaTime.parse(null), isNull);
    });

    test('formats a time the way a TV expects it', () {
      expect(
        DlnaTime.format(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '01:02:03',
      );
    });

    test(
      'finds a value inside a reply, with or without a namespace prefix',
      () {
        expect(
          DlnaTime.tag('<u:RelTime>00:00:09</u:RelTime>', 'RelTime'),
          '00:00:09',
        );
        expect(
          DlnaTime.tag('<RelTime> 00:00:09 </RelTime>', 'RelTime'),
          '00:00:09',
        );
        expect(DlnaTime.tag('<Other>1</Other>', 'RelTime'), isNull);
      },
    );
  });

  group('DlnaSession.getPosition', () {
    Future<DlnaSession> start(String Function(String body) answer) async {
      final HttpServer server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      addTearDown(() => server.close(force: true));
      server.listen((HttpRequest req) async {
        final String body = await utf8.decoder.bind(req).join();
        req.response.write(
          req.method == 'GET'
              ? '<root><controlURL>/ctl</controlURL></root>'
              : answer(body),
        );
        await req.response.close();
      });
      final String host = InternetAddress.loopbackIPv4.address;
      final DlnaEndpoint endpoint = DlnaEndpoint(
        location: Uri.parse('http://$host:${server.port}/desc.xml'),
        host: host,
        usn: 'test',
      );
      final DlnaSession s = DlnaSession(
        const TvDevice(id: 't', name: 'TV'),
        endpoint,
      );
      addTearDown(s.dispose);
      expect((await s.connect()).isSuccess, isTrue);
      return s;
    }

    test('returns position, length and playing state from the TV', () async {
      final DlnaSession s = await start((String body) {
        if (body.contains('GetPositionInfo')) {
          return '<s:Envelope><s:Body><u:GetPositionInfoResponse>'
              '<TrackDuration>01:30:00</TrackDuration><RelTime>00:01:05.500</RelTime>'
              '</u:GetPositionInfoResponse></s:Body></s:Envelope>';
        }
        if (body.contains('GetTransportInfo')) {
          return '<s:Envelope><s:Body><u:GetTransportInfoResponse>'
              '<CurrentTransportState>PLAYING</CurrentTransportState>'
              '</u:GetTransportInfoResponse></s:Body></s:Envelope>';
        }
        return '<ok/>';
      });
      final TvResult<TvPosition> r = await s.getPosition();
      expect(r.isSuccess, isTrue);
      expect(
        r.value!.position,
        const Duration(minutes: 1, seconds: 5, milliseconds: 500),
      );
      expect(r.value!.duration, const Duration(hours: 1, minutes: 30));
      expect(r.value!.isPlaying, isTrue);
    });

    test('says so plainly when the TV does not report a position', () async {
      final DlnaSession s = await start(
        (String body) =>
            '<s:Envelope><s:Body><u:GetPositionInfoResponse><RelTime>NOT_IMPLEMENTED</RelTime>'
            '</u:GetPositionInfoResponse></s:Body></s:Envelope>',
      );
      final TvResult<TvPosition> r = await s.getPosition();
      expect(r.isSuccess, isFalse);
      expect(r.error!.code, 'parse');
    });

    test('asks to connect first when there is no connection', () async {
      final DlnaSession s = DlnaSession(
        const TvDevice(id: 't', name: 'TV'),
        DlnaEndpoint(
          location: Uri.parse('http://127.0.0.1:1/x'),
          host: '127.0.0.1',
          usn: 'u',
        ),
      );
      addTearDown(s.dispose);
      final TvResult<TvPosition> r = await s.getPosition();
      expect(r.isSuccess, isFalse);
      expect(r.error!.code, 'not_connected');
    });
  });
}
