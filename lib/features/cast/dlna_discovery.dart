import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'cast_models.dart';
import '../../core/stability/ignored_error.dart';

/// Finds DLNA / UPnP "MediaRenderer" TVs and Android TV boxes on the Wi-Fi (SSDP).
/// Pure Dart (dart:io), no plugin. Many TV boxes that do NOT have "Chromecast built-in"
/// still answer here, so the owner can play on them without installing anything.
class DlnaDiscovery {
  static const _group = '239.255.255.250';
  static const _searchTargets = [
    'urn:schemas-upnp-org:device:MediaRenderer:1',
    'urn:schemas-upnp-org:service:AVTransport:1',
  ];

  RawDatagramSocket? _sock;
  Timer? _resend;
  final _locations = <String>{};
  final _found = <String, CastDevice>{};
  final _ctl = StreamController<List<CastDevice>>.broadcast();

  Stream<List<CastDevice>> get stream => _ctl.stream;
  List<CastDevice> get devices => _found.values.toList();

  Future<void> start({String? bindIp}) async {
    await stop();
    _locations.clear();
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
        final location = parseLocation(
          utf8.decode(d!.data, allowMalformed: true),
        );
        if (location != null && _locations.add(location))
          unawaited(_describe(location));
      }
    }, onError: (_) {});
    void ask() {
      for (final st in _searchTargets) {
        try {
          s.send(utf8.encode(searchMessage(st)), InternetAddress(_group), 1900);
        } on Object catch (caught) {
          ignoredError('dlna_discovery.start', caught);
        }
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

  // ------------------------------------------------------------ pieces (testable)

  static String searchMessage(String st) =>
      'M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: "ssdp:discover"\r\nMX: 2\r\nST: $st\r\n\r\n';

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
    return m == null ? '' : _unescape(m.group(1)!.trim());
  }

  static String _unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');

  /// Turns a UPnP device description into a [CastDevice], or null if it has no AVTransport.
  static CastDevice? parseDescription(String xml, String location) {
    final base = Uri.parse(location);
    final urlBase = _tag(xml, 'URLBase');
    final root = urlBase.isNotEmpty ? (Uri.tryParse(urlBase) ?? base) : base;
    String av = '', render = '';
    for (final m in RegExp(
      '<service>(.*?)</service>',
      dotAll: true,
      caseSensitive: false,
    ).allMatches(xml)) {
      final block = m.group(1)!;
      final type = _tag(block, 'serviceType');
      final control = _tag(block, 'controlURL');
      if (control.isEmpty) continue;
      final full = root.resolve(control).toString();
      if (type.contains('AVTransport')) av = full;
      if (type.contains('RenderingControl')) render = full;
    }
    if (av.isEmpty) return null;
    final name = _tag(xml, 'friendlyName');
    final udn = _tag(xml, 'UDN');
    final model = [
      _tag(xml, 'manufacturer'),
      _tag(xml, 'modelName'),
    ].where((e) => e.isNotEmpty).join(' ');
    return CastDevice(
      id: udn.isNotEmpty ? udn : base.host,
      name: name.isNotEmpty ? name : base.host,
      host: base.host,
      port: base.hasPort ? base.port : 80,
      model: model,
      dlna: true,
      avControlUrl: av,
      renderControlUrl: render,
    );
  }

  Future<void> _describe(String location) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req = await client
          .getUrl(Uri.parse(location))
          .timeout(const Duration(seconds: 4));
      final res = await req.close().timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return;
      final bytes = await res
          .fold<List<int>>(<int>[], (a, b) => a..addAll(b))
          .timeout(const Duration(seconds: 5));
      final dev = parseDescription(
        utf8.decode(bytes, allowMalformed: true),
        location,
      );
      if (dev == null) return;
      _found[dev.id] = dev;
      if (!_ctl.isClosed) _ctl.add(devices);
    } on Object catch (_) {
      // a broken or slow device is simply left out
    } finally {
      client.close(force: true);
    }
  }
}
