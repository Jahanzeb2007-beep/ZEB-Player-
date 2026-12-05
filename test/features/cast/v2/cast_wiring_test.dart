import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/cast_models.dart';
import 'package:zeb_player/features/cast/dlna_session.dart';
import 'package:zeb_player/features/cast/v2/cast_tv_adapter.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_panel.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_text.dart';

void main() {
  group('DlnaSession.didl uses DlnaDidl', () {
    test('video keeps the old shape', () {
      final x = DlnaSession.didl('http://a/b?x=1&y=2', 'video/mp4', 'A & B');
      expect(x, contains('<item id="0" parentID="-1" restricted="1">'));
      expect(x, contains('<dc:title>A &amp; B</dc:title>'));
      expect(x, contains('<upnp:class>object.item.videoItem</upnp:class>'));
      expect(
        x,
        contains(
          'protocolInfo="http-get:*:video/mp4:*">http://a/b?x=1&amp;y=2</res>',
        ),
      );
    });

    test('audio gets audioItem', () {
      expect(
        DlnaSession.didl('http://a/s.mp3', 'audio/mpeg', 'S'),
        contains('object.item.audioItem'),
      );
    });
  });

  group('castDeviceToTv', () {
    test('maps protocol and address', () {
      expect(
        castDeviceToTv(
          const CastDevice(id: '1', name: 'A', host: '10.0.0.2'),
        ).protocol,
        TvProtocol.cast,
      );
      expect(
        castDeviceToTv(
          const CastDevice(id: '2', name: 'B', host: '10.0.0.3', dlna: true),
        ).protocol,
        TvProtocol.dlna,
      );
      expect(
        castDeviceToTv(
          const CastDevice(id: '3', name: 'C', host: '10.0.0.4', roku: true),
        ).protocol,
        TvProtocol.roku,
      );
      expect(
        castDeviceToTv(
          const CastDevice(id: '4', name: 'D', host: '10.0.0.5', kodi: true),
        ).protocol,
        isNull,
      );
      final b = castDeviceToTv(
        const CastDevice(
          id: 'browser',
          name: 'TV browser',
          host: '',
          browser: true,
        ),
      );
      expect(b.protocol, TvProtocol.browserLink);
      expect(b.host, isNull);
      expect(
        castDeviceToTv(
          const CastDevice(id: '1', name: 'A', host: '10.0.0.2'),
        ).host,
        '10.0.0.2',
      );
    });
  });

  group('Cast v2 text and panel', () {
    test('no_tv is translated', () {
      expect(castV2String('no_tv'), 'No compatible TV found');
      expect(
        castV2String('no_tv', language: 'ur'),
        isNot('No compatible TV found'),
      );
      expect(
        castV2String('no_tv', language: 'hi'),
        isNot('No compatible TV found'),
      );
    });

    testWidgets('empty state in Urdu, without the title', (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CastV2Panel(devices: [], language: 'ur', showTitle: false),
          ),
        ),
      );
      expect(find.text(castV2String('no_tv', language: 'ur')), findsOneWidget);
      expect(find.text(castV2String('cast', language: 'ur')), findsNothing);
    });

    testWidgets('lists a TV', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CastV2Panel(
              devices: [
                castDeviceToTv(
                  const CastDevice(
                    id: '1',
                    name: 'Living room',
                    host: '10.0.0.2',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Living room'), findsOneWidget);
      expect(find.text('10.0.0.2'), findsOneWidget);
      expect(find.text('No compatible TV found'), findsNothing);
    });
  });
}
