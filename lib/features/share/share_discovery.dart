// ZEB Share - finding nearby phones. Pure Dart, UDP broadcast on the local network
// (Wi-Fi, hotspot or Wi-Fi Direct group). No internet, no server.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'zsp_protocol.dart';

class ShareDevice {
  const ShareDevice(
      {required this.id,
      required this.name,
      required this.address,
      required this.port});
  final String id;
  final String name;
  final InternetAddress address;
  final int port;

  @override
  bool operator ==(Object other) =>
      other is ShareDevice &&
      other.id == id &&
      other.address.address == address.address &&
      other.port == port;

  @override
  int get hashCode => Object.hash(id, address.address, port);
}

class ShareDiscovery {
  ShareDiscovery({this.discoveryPort = Zsp.discoveryPort});

  final int discoveryPort;
  RawDatagramSocket? _tx;
  RawDatagramSocket? _rx;
  Timer? _beat;
  Timer? _sweep;
  final Map<String, ({ShareDevice dev, DateTime seen})> _seen =
      <String, ({ShareDevice dev, DateTime seen})>{};
  final StreamController<List<ShareDevice>> _out =
      StreamController<List<ShareDevice>>.broadcast();

  Stream<List<ShareDevice>> get devices => _out.stream;
  List<ShareDevice> get current =>
      <ShareDevice>[for (final v in _seen.values) v.dev];

  /// Receiver side: announce this phone every second.
  /// [targets] overrides where beacons go (tests use loopback).
  Future<void> advertise({
    required String id,
    required String name,
    required int port,
    List<InternetAddress>? targets,
  }) async {
    _tx ??= await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    _tx!.broadcastEnabled = true;
    final List<int> payload = utf8.encode(jsonEncode(
        <String, Object?>{'z': 'ZSP1', 'id': id, 'name': name, 'port': port}));
    Future<void> beat() async {
      final List<InternetAddress> to = targets ?? await _broadcastTargets();
      for (final InternetAddress a in to) {
        try {
          _tx?.send(payload, a, discoveryPort);
        } on Object {
          // Interface vanished; the next beat tries again.
        }
      }
    }

    _beat?.cancel();
    await beat();
    _beat = Timer.periodic(const Duration(seconds: 1), (_) => beat());
  }

  /// Sender side: collect beacons from other phones (own beacons, matching [selfId], are ignored).
  Future<void> listen({String selfId = ''}) async {
    try {
      _rx = await RawDatagramSocket.bind(InternetAddress.anyIPv4, discoveryPort,
          reuseAddress: true);
    } on SocketException {
      // Another ZEB window already owns the port: the list simply stays empty.
      return;
    }
    _rx!.listen((RawSocketEvent e) {
      if (e != RawSocketEvent.read) return;
      Datagram? d;
      while ((d = _rx?.receive()) != null) {
        _onBeacon(d!, selfId);
      }
    });
    _sweep?.cancel();
    _sweep = Timer.periodic(const Duration(seconds: 1), (_) => _expire());
  }

  void _onBeacon(Datagram d, String selfId) {
    if (d.data.length > 1024) return;
    try {
      final Object? j = jsonDecode(utf8.decode(d.data));
      if (j is! Map<String, dynamic> || j['z'] != 'ZSP1') return;
      final Object? id = j['id'], name = j['name'], port = j['port'];
      if (id is! String ||
          name is! String ||
          port is! int ||
          port < 1 ||
          port > 65535) {
        return;
      }
      if (id == selfId) return;
      final ShareDevice dev = ShareDevice(
        id: id,
        name: name.length > 40 ? name.substring(0, 40) : name,
        address: d.address,
        port: port,
      );
      final bool isNew = _seen[id]?.dev != dev;
      _seen[id] = (dev: dev, seen: DateTime.now());
      if (isNew && !_out.isClosed) _out.add(current);
    } on Object {
      // Not one of ours.
    }
  }

  void _expire() {
    final DateTime limit = DateTime.now().subtract(const Duration(seconds: 5));
    final int before = _seen.length;
    _seen.removeWhere((String _, v) => v.seen.isBefore(limit));
    if (_seen.length != before && !_out.isClosed) _out.add(current);
  }

  static Future<List<InternetAddress>> _broadcastTargets() async {
    final Set<String> out = <String>{'255.255.255.255'};
    try {
      for (final NetworkInterface i
          in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
        for (final InternetAddress a in i.addresses) {
          if (a.isLoopback) continue;
          final List<String> p = a.address.split('.');
          if (p.length == 4) {
            out.add('${p[0]}.${p[1]}.${p[2]}.255');
          } // typical /24 phone networks
        }
      }
    } on Object {
      // Fall back to the global broadcast only.
    }
    return <InternetAddress>[for (final String s in out) InternetAddress(s)];
  }

  /// This phone's own IPv4 addresses (shown to the user as a manual-connect fallback).
  static Future<List<String>> localAddresses() async {
    final List<String> out = <String>[];
    try {
      for (final NetworkInterface i
          in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
        for (final InternetAddress a in i.addresses) {
          if (!a.isLoopback) out.add(a.address);
        }
      }
    } on Object {
      // None known.
    }
    return out;
  }

  Future<void> stop() async {
    _beat?.cancel();
    _sweep?.cancel();
    _tx?.close();
    _rx?.close();
    _tx = null;
    _rx = null;
    if (!_out.isClosed) await _out.close();
  }
}
