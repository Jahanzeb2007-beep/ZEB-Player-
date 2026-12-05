import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/cast_discovery.dart';
import 'package:zeb_player/features/cast/cast_media_server.dart';
import 'package:zeb_player/features/cast/cast_proto.dart';

Uint8List _name(String n) {
  final b = BytesBuilder();
  for (final l in n.split('.')) {
    final x = utf8.encode(l);
    b.addByte(x.length);
    b.add(x);
  }
  b.addByte(0);
  return b.toBytes();
}

Uint8List _rr(String name, int type, List<int> rdata) {
  final b = BytesBuilder();
  b.add(_name(name));
  b.add([
    0,
    type,
    0x80,
    1,
    0,
    0,
    0,
    120,
    (rdata.length >> 8) & 255,
    rdata.length & 255,
  ]);
  b.add(rdata);
  return b.toBytes();
}

void main() {
  group('CastProto', () {
    test('message survives encode and decode', () {
      const m = CastMessage(
        source: 'sender-zeb',
        destination: 'receiver-0',
        namespace: 'urn:x-cast:com.google.cast.tp.connection',
        payload: '{"type":"CONNECT"}',
      );
      final frame = CastProto.encodeFrame(m);
      final len = ByteData.sublistView(frame, 0, 4).getUint32(0, Endian.big);
      expect(len, frame.length - 4);
      final back = CastProto.decode(Uint8List.sublistView(frame, 4))!;
      expect(back.source, m.source);
      expect(back.destination, m.destination);
      expect(back.namespace, m.namespace);
      expect(back.payload, m.payload);
    });

    test('long payload (over 127 bytes) and non-latin text', () {
      final payload = jsonEncode({'title': 'فلم ${'x' * 300}'});
      final m = CastMessage(
        source: 'a',
        destination: 'b',
        namespace: 'n',
        payload: payload,
      );
      final back = CastProto.decode(
        Uint8List.sublistView(CastProto.encodeFrame(m), 4),
      )!;
      expect(back.payload, payload);
    });

    test('broken bytes give null, not a crash', () {
      expect(CastProto.decode(Uint8List.fromList([0x12, 0x7f, 1, 2])), isNull);
    });

    test('frame reader joins pieces and splits glued frames', () {
      const a = CastMessage(
        source: 's',
        destination: 'd',
        namespace: 'n',
        payload: '{"a":1}',
      );
      const b = CastMessage(
        source: 's',
        destination: 'd',
        namespace: 'n',
        payload: '{"b":2}',
      );
      final all = Uint8List.fromList([
        ...CastProto.encodeFrame(a),
        ...CastProto.encodeFrame(b),
      ]);
      final r = CastFrameReader();
      final out = <CastMessage>[];
      for (var i = 0; i < all.length; i += 5) {
        for (final f in r.add(
          Uint8List.sublistView(
            all,
            i,
            i + 5 > all.length ? all.length : i + 5,
          ),
        )) {
          out.add(CastProto.decode(f)!);
        }
      }
      expect(out.map((m) => m.payload), ['{"a":1}', '{"b":2}']);
    });
  });

  group('CastDiscovery', () {
    test('query asks for _googlecast._tcp.local PTR', () {
      final q = CastDiscovery.buildQuery();
      expect(q.sublist(0, 12), [0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
      expect(utf8.decode(q.sublist(13, 24)), '_googlecast');
      expect(q.sublist(q.length - 4), [0, 12, 0, 1]);
    });

    test('parses a Chromecast answer (PTR + SRV + TXT + A)', () {
      const inst = 'Chromecast-abc._googlecast._tcp.local';
      final txt = BytesBuilder();
      for (final s in [
        'id=0123456789abcdef',
        'fn=Living Room TV',
        'md=Chromecast',
        'ca=4101',
      ]) {
        final x = utf8.encode(s);
        txt.addByte(x.length);
        txt.add(x);
      }
      final srv = BytesBuilder()
        ..add([0, 0, 0, 0, 0x1f, 0x49])
        ..add(_name('abc.local')); // port 8009
      final body = BytesBuilder()
        ..add(_rr('_googlecast._tcp.local', 12, _name(inst)))
        ..add(_rr(inst, 33, srv.toBytes()))
        ..add(_rr(inst, 16, txt.toBytes()))
        ..add(_rr('abc.local', 1, [192, 168, 1, 40]));
      final head = Uint8List.fromList([0, 0, 0x84, 0, 0, 0, 0, 1, 0, 0, 0, 3]);
      final pkt = Uint8List.fromList([...head, ...body.toBytes()]);
      final list = CastDiscovery.parseResponse(
        pkt,
        InternetAddress('192.168.1.99'),
      );
      expect(list.length, 1);
      final d = list.first;
      expect(d.name, 'Living Room TV');
      expect(d.id, '0123456789abcdef');
      expect(d.host, '192.168.1.40');
      expect(d.port, 8009);
      expect(d.model, 'Chromecast');
      expect(d.videoOut, isTrue);
    });

    test('audio-only device is marked as a speaker', () {
      const inst = 'Nest-1._googlecast._tcp.local';
      final txt = BytesBuilder();
      for (final s in ['id=aa', 'fn=Kitchen speaker', 'ca=4']) {
        final x = utf8.encode(s);
        txt.addByte(x.length);
        txt.add(x);
      }
      final body = BytesBuilder()
        ..add(_rr('_googlecast._tcp.local', 12, _name(inst)))
        ..add(_rr(inst, 16, txt.toBytes()));
      final head = Uint8List.fromList([0, 0, 0x84, 0, 0, 0, 0, 1, 0, 0, 0, 1]);
      final list = CastDiscovery.parseResponse(
        Uint8List.fromList([...head, ...body.toBytes()]),
        InternetAddress('10.0.0.7'),
      );
      expect(list.single.isAudioOnly, isTrue);
      expect(
        list.single.host,
        '10.0.0.7',
      ); // no A record: uses the sender's address
      expect(list.single.port, 8009);
    });

    test('garbage packet gives an empty list', () {
      expect(
        CastDiscovery.parseResponse(
          Uint8List.fromList([1, 2, 3]),
          InternetAddress('1.2.3.4'),
        ),
        isEmpty,
      );
      final loop = Uint8List.fromList([
        0,
        0,
        0x84,
        0,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        0,
        0xC0,
        12,
        0,
        12,
        0,
        1,
      ]);
      expect(
        CastDiscovery.parseResponse(loop, InternetAddress('1.2.3.4')),
        isEmpty,
      );
    });
  });

  group('Range header', () {
    test(
      'no header = whole file',
      () => expect(CastRange.parse(null, 1000), isNull),
    );
    test('bytes=0-99', () {
      final r = CastRange.parse('bytes=0-99', 1000)!;
      expect([r.start, r.end, r.length], [0, 99, 100]);
    });
    test('open end bytes=500-', () {
      final r = CastRange.parse('bytes=500-', 1000)!;
      expect([r.start, r.end], [500, 999]);
    });
    test('suffix bytes=-100', () {
      final r = CastRange.parse('bytes=-100', 1000)!;
      expect([r.start, r.end], [900, 999]);
    });
    test('end past the file is cut', () {
      final r = CastRange.parse('bytes=900-5000', 1000)!;
      expect([r.start, r.end], [900, 999]);
    });
    test('start past the file is not satisfiable', () {
      expect(CastRange.parse('bytes=1000-', 1000)!.satisfiable, isFalse);
    });
    test('nonsense is ignored', () {
      expect(CastRange.parse('items=1-2', 1000), isNull);
      expect(CastRange.parse('bytes=x-y', 1000), isNull);
      expect(CastRange.parse('bytes=9-3', 1000), isNull);
    });
  });

  group('Media types and subtitles', () {
    test('content types', () {
      expect(CastMime.forName('a.mkv'), 'video/x-matroska');
      expect(CastMime.forName('a.MP4'), 'video/mp4');
      expect(CastMime.forName('song.mp3'), 'audio/mpeg');
      expect(CastMime.forName('live.m3u8'), 'application/x-mpegURL');
    });
    test('srt becomes webvtt', () {
      final v = CastMime.srtToVtt(
        '\uFEFF1\r\n00:00:01,500 --> 00:00:03,000\r\nHello\r\n',
      );
      expect(v.startsWith('WEBVTT\n\n1\n'), isTrue);
      expect(v.contains('00:00:01.500 --> 00:00:03.000'), isTrue);
    });
  });

  test('server only answers the allowed address and supports Range', () async {
    final dir = await Directory.systemTemp.createTemp('zebcast');
    final f = File('${dir.path}/clip.mp4')
      ..writeAsBytesSync(List.generate(1000, (i) => i % 256));
    final s = CastMediaServer();
    await s.start('127.0.0.1');
    final url = Uri.parse(s.addFile(f, 'video/mp4'));
    final http = HttpClient();
    // Not allowed yet: only 10.9.9.9 may download.
    s.allowOnly('10.9.9.9');
    var rq = await http.getUrl(url);
    var rs = await rq.close();
    expect(rs.statusCode, 403);
    await rs.drain<void>();
    s.allowOnly('127.0.0.1');
    rq = await http.getUrl(url);
    rq.headers.set('Range', 'bytes=10-19');
    rs = await rq.close();
    expect(rs.statusCode, 206);
    expect(rs.headers.value('content-range'), 'bytes 10-19/1000');
    final got = await rs.fold<List<int>>([], (a, b) => a..addAll(b));
    expect(got, List.generate(10, (i) => (10 + i) % 256));
    http.close(force: true);
    await s.stop();
    await dir.delete(recursive: true);
  });
}
