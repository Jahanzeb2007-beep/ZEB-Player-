import 'dart:async';
import 'dart:io';

class DlnaEndpoint {
  const DlnaEndpoint({
    required this.location,
    required this.host,
    required this.usn,
  });
  final Uri location;
  final String host, usn;
}

class DlnaDiscovery {
  const DlnaDiscovery({this.timeout = const Duration(seconds: 3)});
  final Duration timeout;
  static const searchTarget = 'urn:schemas-upnp-org:device:MediaRenderer:1';
  Future<List<DlnaEndpoint>> discover() async {
    RawDatagramSocket? s;
    final found = <String, DlnaEndpoint>{};
    StreamSubscription<dynamic>? sub;
    try {
      s = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      ).timeout(timeout);
      s.broadcastEnabled = true;
      s.send(
        'M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: "ssdp:discover"\r\nMX: 2\r\nST: $searchTarget\r\n\r\n'
            .codeUnits,
        InternetAddress('239.255.255.250'),
        1900,
      );
      sub = s.listen((e) {
        if (e != RawSocketEvent.read) return;
        final d = s?.receive();
        if (d == null) return;
        final t = String.fromCharCodes(d.data);
        final loc = _header(t, 'location'), usn = _header(t, 'usn');
        if (loc == null || usn == null) return;
        final u = Uri.tryParse(loc);
        if (u != null && u.host.isNotEmpty)
          found[usn] = DlnaEndpoint(location: u, host: u.host, usn: usn);
      });
      await Future<void>.delayed(timeout);
    } on Object {
      /* network error: return what was found */
    } finally {
      await sub?.cancel();
      s?.close();
    }
    return found.values.toList();
  }

  Future<DlnaEndpoint> manual(String host, {int port = 1400}) async =>
      DlnaEndpoint(
        location: Uri(scheme: 'http', host: host, port: port),
        host: host,
        usn: 'manual:$host',
      );
  String? _header(String t, String key) {
    for (final l in t.split(RegExp(r'\r?\n'))) {
      final i = l.indexOf(':');
      if (i > 0 && l.substring(0, i).trim().toLowerCase() == key)
        return l.substring(i + 1).trim();
    }
    return null;
  }
}
