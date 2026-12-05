import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'cast_models.dart';
import '../../core/stability/ignored_error.dart';

/// Finds Roku sticks, boxes and TVs on the Wi-Fi: SSDP question for `roku:ecp`, then a look at
/// `/query/device-info` for the name. Pure Dart (dart:io), no plugin.
class RokuDiscovery {
  static const _group = '239.255.255.250';
  static const searchTarget = 'roku:ecp';

  RawDatagramSocket? _sock;
  Timer? _resend;
  final _hosts = <String>{};
  final _found = <String, CastDevice>{};
  final _ctl = StreamController<List<CastDevice>>.broadcast();

  Stream<List<CastDevice>> get stream => _ctl.stream;
  List<CastDevice> get devices => _found.values.toList();

  Future<void> start({String? bindIp}) async {
    await stop();
    _hosts.clear();
    _found.clear();
    RawDatagramSocket s;
    try {
      s = await RawDatagramSocket.bind(
        bindIp != null ? InternetAddress(bindIp) : InternetAddress.anyIPv4,
        0,
      );
    } on Object catch (_) {
      s = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    }
    _sock = s;
    s.multicastHops = 2;
    s.listen((ev) {
      if (ev != RawSocketEvent.read) return;
      Datagram? d;
      while ((d = s.receive()) != null) {
        final loc = parseLocation(utf8.decode(d!.data, allowMalformed: true));
        final host = loc == null ? null : Uri.tryParse(loc)?.host;
        if (host != null && host.isNotEmpty && _hosts.add(host))
          unawaited(_describe(host));
      }
    }, onError: (_) {});
    void ask() {
      try {
        s.send(utf8.encode(searchMessage), InternetAddress(_group), 1900);
      } on Object catch (caught) {
        ignoredError('roku_discovery.start', caught);
      }
    }

    ask();
    _resend = Timer.periodic(const Duration(seconds: 2), (_) => ask());
  }

  Future<void> stop() async {
    _resend?.cancel();
    _resend = null;
    _sock?.close();
    _sock = null;
  }

  Future<void> dispose() async {
    await stop();
    await _ctl.close();
  }

  static const searchMessage =
      'M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: "ssdp:discover"\r\nMX: 2\r\nST: roku:ecp\r\n\r\n';

  /// The LOCATION line of an SSDP answer, or null.
  static String? parseLocation(String packet) {
    for (final line in packet.split(RegExp(r'\r?\n'))) {
      final i = line.indexOf(':');
      if (i <= 0) continue;
      if (line.substring(0, i).trim().toLowerCase() == 'location') {
        final v = line.substring(i + 1).trim();
        return v.startsWith('http') ? v : null;
      }
    }
    return null;
  }

  static String _tag(String xml, String name) {
    final m = RegExp(
      '<$name[^>]*>(.*?)</$name>',
      dotAll: true,
      caseSensitive: false,
    ).firstMatch(xml);
    return m == null
        ? ''
        : m
              .group(1)!
              .trim()
              .replaceAll('&amp;', '&')
              .replaceAll('&lt;', '<')
              .replaceAll('&gt;', '>');
  }

  /// Turns `/query/device-info` into a [CastDevice] (a Roku).
  static CastDevice parseDeviceInfo(String xml, String host) {
    final name = _tag(xml, 'user-device-name').isNotEmpty
        ? _tag(xml, 'user-device-name')
        : _tag(xml, 'friendly-device-name');
    final model = _tag(xml, 'model-name');
    final id = _tag(xml, 'serial-number').isNotEmpty
        ? _tag(xml, 'serial-number')
        : host;
    return CastDevice(
      id: 'roku:$id',
      name: name.isNotEmpty
          ? name
          : (model.isNotEmpty ? 'Roku $model' : 'Roku $host'),
      host: host,
      port: 8060,
      model: model.isNotEmpty ? 'Roku $model' : 'Roku',
      roku: true,
    );
  }

  Future<void> _describe(String host) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req = await client
          .getUrl(
            Uri(
              scheme: 'http',
              host: host,
              port: 8060,
              path: '/query/device-info',
            ),
          )
          .timeout(const Duration(seconds: 4));
      final res = await req.close().timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return;
      final bytes = await res
          .fold<List<int>>(<int>[], (a, b) => a..addAll(b))
          .timeout(const Duration(seconds: 5));
      final dev = parseDeviceInfo(
        utf8.decode(bytes, allowMalformed: true),
        host,
      );
      _found[dev.id] = dev;
      if (!_ctl.isClosed) _ctl.add(devices);
    } on Object catch (_) {
      // a slow or odd device is left out
    } finally {
      client.close(force: true);
    }
  }
}
