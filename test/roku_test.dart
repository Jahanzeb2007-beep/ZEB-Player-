import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/roku_discovery.dart';
import 'package:zeb_player/features/cast/roku_session.dart';

void main() {
  test('Roku play query for video', () {
    final q = RokuSession.playQuery(
      url: 'http://192.168.1.5:8080/a.mkv',
      contentType: 'video/x-matroska',
      title: 'A & B',
    );
    expect(q, startsWith('t=v&u=http%3A%2F%2F192.168.1.5%3A8080%2Fa.mkv'));
    expect(q, contains('videoFormat=mkv'));
    expect(q, contains('videoName=A+%26+B'));
  });

  test('Roku play query for music and streams', () {
    expect(
      RokuSession.playQuery(
        url: 'http://x/a.mp3',
        contentType: 'audio/mpeg',
        title: 't',
      ),
      contains('songFormat=mp3'),
    );
    expect(
      RokuSession.formatFor('application/x-mpegURL', 'http://x/a.m3u8'),
      'hls',
    );
    expect(RokuSession.formatFor('video/mp4', 'http://x/a.mp4'), 'mp4');
  });

  test('Roku player state is read', () {
    final p = RokuSession.parsePlayer(
      '<player state="play" error="false"><position>12345 ms</position><duration>600000 ms</duration></player>',
    );
    expect(p.state, 'play');
    expect(p.positionMs, 12345);
    expect(p.durationMs, 600000);
    expect(RokuSession.parsePlayer('<player state="close"/>').state, 'close');
    expect(RokuSession.parsePlayer('junk').positionMs, isNull);
  });

  test('Roku seek steps', () {
    expect(RokuSession.seekSteps(25000), 3);
    expect(RokuSession.seekSteps(-31000), -3);
    expect(RokuSession.seekSteps(4000), 0);
    expect(RokuSession.seekSteps(99999999), 60);
  });

  test('Roku discovery parses answer and device info', () {
    expect(
      RokuDiscovery.parseLocation(
        'HTTP/1.1 200 OK\r\nLOCATION: http://192.168.1.9:8060/\r\nST: roku:ecp\r\n\r\n',
      ),
      'http://192.168.1.9:8060/',
    );
    final d = RokuDiscovery.parseDeviceInfo(
      '<device-info><user-device-name>Living room</user-device-name><model-name>Roku Ultra</model-name><serial-number>X123</serial-number></device-info>',
      '192.168.1.9',
    );
    expect(d.roku, isTrue);
    expect(d.name, 'Living room');
    expect(d.port, 8060);
  });
}
