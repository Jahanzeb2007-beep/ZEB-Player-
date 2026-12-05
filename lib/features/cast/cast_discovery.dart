import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'cast_models.dart';
import '../../core/stability/ignored_error.dart';

/// Finds Chromecast / Google TV / Android TV (Chromecast built-in) devices on the Wi-Fi
/// with mDNS (`_googlecast._tcp`). Pure Dart (dart:io), no plugin and no Google Play services.
///
/// The question is sent from a normal (non-5353) port, so devices answer straight back to us
/// ("legacy unicast", RFC 6762 section 6.7). That avoids fighting Android's own mDNS service
/// for port 5353.
class CastDiscovery {
  static const service = '_googlecast._tcp.local';
  static final _group = InternetAddress('224.0.0.251');

  RawDatagramSocket? _sock;
  Timer? _resend;
  final _found = <String, CastDevice>{};
  final _ctl = StreamController<List<CastDevice>>.broadcast();

  Stream<List<CastDevice>> get stream => _ctl.stream;
  List<CastDevice> get devices =>
      _found.values.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Starts asking every 2 seconds. Call [stop] to end (the controller does it after ~12 s).
  Future<void> start({String? bindIp}) async {
    await stop();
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
    s.multicastHops = 1;
    s.listen((ev) {
      if (ev != RawSocketEvent.read) return;
      Datagram? d;
      while ((d = s.receive()) != null) {
        final list = parseResponse(d!.data, d.address);
        var changed = false;
        for (final dev in list) {
          if (_found[dev.id] != dev) {
            _found[dev.id] = dev;
            changed = true;
          }
        }
        if (changed && !_ctl.isClosed) _ctl.add(devices);
      }
    }, onError: (_) {});
    void ask() {
      try {
        s.send(buildQuery(), _group, 5353);
      } on Object catch (caught) {
        ignoredError('cast_discovery.start', caught);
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

  // ---------------------------------------------------------------- DNS packets

  /// A DNS question: "who offers _googlecast._tcp.local?" (type PTR, class IN).
  static Uint8List buildQuery() {
    final b = BytesBuilder();
    b.add([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]); // id 0, flags 0, 1 question
    for (final label in service.split('.')) {
      final bytes = utf8.encode(label);
      b.addByte(bytes.length);
      b.add(bytes);
    }
    b.addByte(0);
    b.add([0, 12, 0, 1]); // PTR, IN
    return b.toBytes();
  }

  /// Reads one DNS answer packet and returns the Cast devices in it (usually 0 or 1).
  /// Never throws: a broken packet gives an empty list.
  static List<CastDevice> parseResponse(Uint8List d, InternetAddress from) {
    try {
      if (d.length < 12) return const [];
      int u16(int o) => (d[o] << 8) | d[o + 1];
      final qd = u16(4);
      final total = u16(6) + u16(8) + u16(10);
      var pos = 12;
      for (var i = 0; i < qd; i++) {
        pos = _readName(d, pos).$2 + 4;
      }
      // lower-case key -> name as sent. Keyed in lower case so the PTR name and the
      // SRV/TXT names of the same device never count as two devices.
      final instances = <String, String>{};
      final srvPort = <String, int>{};
      final srvTarget = <String, String>{};
      final txt = <String, Map<String, String>>{};
      final addr = <String, String>{};
      for (var i = 0; i < total; i++) {
        final n = _readName(d, pos);
        pos = n.$2;
        final type = u16(pos);
        final rdLen = u16(pos + 8);
        final rd = pos + 10;
        pos = rd + rdLen;
        if (pos > d.length) break;
        final name = n.$1.toLowerCase();
        switch (type) {
          case 12: // PTR
            if (name == service) {
              final inst = _readName(d, rd).$1;
              instances[inst.toLowerCase()] = inst;
            }
          case 33: // SRV
            srvPort[name] = u16(rd + 4);
            srvTarget[name] = _readName(d, rd + 6).$1.toLowerCase();
          case 16: // TXT
            txt[name] = _readTxt(d, rd, rdLen);
          case 1: // A
            if (rdLen == 4)
              addr[name] = '${d[rd]}.${d[rd + 1]}.${d[rd + 2]}.${d[rd + 3]}';
        }
      }
      // Some devices send SRV/TXT without the PTR in the same packet.
      for (final k in {...srvPort.keys, ...txt.keys}) {
        if (k.endsWith('.$service')) instances.putIfAbsent(k, () => k);
      }
      final out = <CastDevice>[];
      for (final entry in instances.entries) {
        final key = entry.key;
        final inst = entry.value;
        final t = txt[key] ?? const <String, String>{};
        final label = inst.toLowerCase().endsWith('.$service')
            ? inst.substring(0, inst.length - service.length - 1)
            : inst;
        final host = addr[srvTarget[key] ?? ''] ?? from.address;
        final ca = int.tryParse(t['ca'] ?? '') ?? 1;
        final fn = (t['fn'] ?? '').trim();
        out.add(
          CastDevice(
            id: (t['id'] ?? '').isNotEmpty ? t['id']! : label,
            name: fn.isNotEmpty ? fn : label,
            host: host,
            port: srvPort[key] ?? 8009,
            model: t['md'] ?? '',
            // capability bit 0 = video out; bit 2 = audio out. A speaker has only audio.
            videoOut: (ca & 1) != 0 || (ca & 4) == 0,
          ),
        );
      }
      return out;
    } on Object catch (_) {
      return const [];
    }
  }

  static Map<String, String> _readTxt(Uint8List d, int off, int len) {
    final m = <String, String>{};
    var i = off;
    final end = off + len;
    while (i < end) {
      final l = d[i++];
      if (l == 0 || i + l > end) break;
      final s = utf8.decode(d.sublist(i, i + l), allowMalformed: true);
      i += l;
      final eq = s.indexOf('=');
      if (eq > 0) m[s.substring(0, eq).toLowerCase()] = s.substring(eq + 1);
    }
    return m;
  }

  /// DNS name with compression pointers. Returns (name, position after the name).
  static (String, int) _readName(Uint8List d, int off) {
    final parts = <String>[];
    var pos = off;
    int? end;
    var jumps = 0;
    while (true) {
      if (pos >= d.length) throw const FormatException('dns name');
      final len = d[pos];
      if (len == 0) {
        pos++;
        break;
      }
      if (len & 0xC0 == 0xC0) {
        if (pos + 1 >= d.length) throw const FormatException('dns pointer');
        end ??= pos + 2;
        pos = ((len & 0x3F) << 8) | d[pos + 1];
        if (++jumps > 20) throw const FormatException('dns loop');
        continue;
      }
      pos++;
      if (pos + len > d.length) throw const FormatException('dns label');
      parts.add(utf8.decode(d.sublist(pos, pos + len), allowMalformed: true));
      pos += len;
    }
    return (parts.join('.'), end ?? pos);
  }
}

/// Network helpers for casting.
class CastNet {
  /// The phone's own address on the Wi-Fi (or hotspot / Ethernet) the TV can reach.
  static Future<String?> lanIp() async {
    try {
      final ifs = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      String? fallback;
      for (final i in ifs) {
        final n = i.name.toLowerCase();
        for (final a in i.addresses) {
          if (!_isPrivate(a.address)) continue;
          if (n.startsWith('wlan') ||
              n.startsWith('eth') ||
              n.startsWith('ap') ||
              n.startsWith('swlan') ||
              n.startsWith('wifi')) {
            return a.address;
          }
          fallback ??= a.address;
        }
      }
      return fallback;
    } on Object catch (_) {
      return null;
    }
  }

  static bool _isPrivate(String ip) {
    final p = ip.split('.').map(int.tryParse).toList();
    if (p.length != 4 || p.contains(null)) return false;
    final a = p[0]!, b = p[1]!;
    return a == 10 ||
        (a == 192 && b == 168) ||
        (a == 172 && b >= 16 && b <= 31);
  }
}
