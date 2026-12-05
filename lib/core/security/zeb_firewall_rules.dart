import 'dart:io' show InternetAddress, InternetAddressType;

/// Verdict codes. They are the SAME numbers as the Rust engine (native/zebfw/rust/src/lib.rs).
class FwCode {
  FwCode._();
  static const int allowed = 0;
  static const int badLength = 1;
  static const int badChars = 2;
  static const int badScheme = 3;
  static const int userInfo = 4;
  static const int noHost = 5;
  static const int badPort = 6;
  static const int loopback = 7;
  static const int linkLocal = 8;
  static const int privateLan = 9;
  static const int dangerousPort = 10;
  static const int disguisedIp = 12;
  static const int reservedIp = 13;
  static const int badHost = 14;

  static String text(int code) {
    switch (code) {
      case allowed:
        return 'allowed';
      case badLength:
        return 'empty or too long address';
      case badChars:
        return 'control characters, or a space / backslash in the host part';
      case badScheme:
        return 'address type not allowed (file, intent, javascript ...)';
      case userInfo:
        return 'fake host in the login part (good.com@evil.com trick)';
      case noHost:
        return 'no real host name';
      case badPort:
        return 'invalid port';
      case loopback:
        return 'points back at this phone (localhost)';
      case linkLocal:
        return 'link-local / cloud metadata address';
      case privateLan:
        return 'home-network address (not allowed here)';
      case dangerousPort:
        return 'port used by mail / file sharing / remote login';
      case disguisedIp:
        return 'disguised IP address';
      case reservedIp:
        return 'reserved / multicast address';
      case badHost:
        return 'host name with characters a real name never has';
      default:
        return 'blocked ($code)';
    }
  }
}

/// One self-test sample: the address, whether home-network is allowed, and what must happen.
class FwVector {
  const FwVector(this.url, this.allowLan, this.mustAllow);
  final String url;
  final bool allowLan;
  final bool mustAllow;
}

/// The pure-Dart twin of the Rust rule engine. It is used when the native library is not inside
/// the app (old phone, library failed to load) and as the reference for the self-test: if the
/// native engine ever disagrees with this list, the app stops using the native one by itself.
class ZebFwRules {
  ZebFwRules._();

  /// Signed CDN / token links are often longer than 2048, so V6 allows up to 8192.
  static const int maxUrlLength = 8192;
  static const Set<String> _schemes = <String>{
    'http',
    'https',
    'ws',
    'wss',
    'rtsp',
    'rtsps',
    'rtsph',
    'rtspt',
    'rtspu',
    'rtmp',
    'rtmps',
    'rtmpe',
    'rtmpt',
    'rtmpte',
    'rtp',
    'udp',
    'srt',
    'mms',
    'mmsh',
    'mmst',
  };
  static const Set<int> _badPorts = <int>{
    1,
    7,
    9,
    11,
    13,
    15,
    17,
    19,
    20,
    21,
    22,
    23,
    25,
    37,
    42,
    43,
    53,
    69,
    77,
    79,
    87,
    95,
    101,
    102,
    103,
    104,
    109,
    110,
    111,
    113,
    115,
    117,
    119,
    123,
    135,
    137,
    139,
    143,
    161,
    179,
    389,
    427,
    445,
    465,
    512,
    513,
    514,
    515,
    526,
    530,
    531,
    532,
    540,
    548,
    556,
    563,
    587,
    601,
    636,
    993,
    995,
    3389,
    5060, 5061,
    // V6: databases, remote desktop and container/admin ports. No media server ever uses these.
    873,
    1433,
    1521,
    2049,
    2375,
    2376,
    3306,
    5432,
    5900,
    6379,
    9200,
    11211,
    27017,
  };

  static final RegExp _digits = RegExp(r'^[0-9]+$');

  /// Scheme prefix of the cleartext test addresses below (kept in one constant: they are test inputs for the
  /// rule engine, never opened as network requests).
  static const String _http = 'http:';

  /// Self-test list. The Rust unit tests cover the same cases.
  static const List<FwVector> vectors = <FwVector>[
    FwVector('https://example.com/video.mp4', false, true),
    FwVector('$_http//radio.example.org:8000/live', false, true),
    FwVector('rtsp://camera.example.com:554/stream', false, true),
    FwVector('rtmp://live.example.com:1935/app/key', false, true),
    FwVector('https://01.cdn.example.com/x', false, true),
    FwVector(
      'http://192.168.1.20:8008/',
      true,
      true,
    ), // zeb-ignore: test vector for the firewall, never opened
    FwVector(
      'http://192.168.1.20:8008/',
      false,
      false,
    ), // zeb-ignore: test vector for the firewall, never opened
    FwVector(
      'http://10.0.0.5/',
      false,
      false,
    ), // zeb-ignore: test vector for the firewall, never opened
    FwVector('file:///etc/passwd', false, false),
    FwVector('javascript:alert(1)', false, false),
    FwVector('intent://x#Intent;end', false, false),
    FwVector('https://good.com@evil.com/x', false, false),
    FwVector('https://a.com/x\ty', false, false),
    FwVector('https://a.com x/y', false, false),
    FwVector('https://a.com:22/', false, false),
    FwVector(
      'http://localhost/x',
      false,
      false,
    ), // zeb-ignore: test vector for the firewall, never opened
    FwVector(
      'http://127.0.0.1:8080/',
      true,
      false,
    ), // zeb-ignore: test vector for the firewall, never opened
    FwVector('$_http//169.254.169.254/latest/meta-data', true, false),
    FwVector('$_http//[::1]/', false, false),
    FwVector('$_http//[fe80::1]/', true, false),
    FwVector('$_http//2130706433/', false, false),
    FwVector('$_http//0x7f.0.0.1/', false, false),
    FwVector('$_http//127.1/', false, false),
    FwVector('$_http//010.0.0.1/', false, false),
    FwVector('$_http//224.0.0.1/', false, false),
    FwVector('https://example.com/my video.mp4', false, true),
    FwVector('rtsp://admin:pass@cam.example.com/stream', false, true),
    FwVector('rtsp://admin:12345@192.168.1.10:554/s', true, true),
    FwVector('rtsp://admin:12345@192.168.1.10:554/s', false, false),
    FwVector('$_http//user:pw@127.0.0.1/', true, false),
    FwVector('https://good.com:443@evil.com/x', false, false),
    FwVector('$_http//127%2e0%2e0%2e1/', false, false),
    FwVector('$_http//[64:ff9b::7f00:1]/', false, false),
    FwVector('$_http//[2002:7f00:1::]/', false, false),
    FwVector(
      'http://127.0.0.1.nip.io/',
      false,
      false,
    ), // zeb-ignore: test vector for the firewall, never opened
    FwVector('$_http//localtest.me/', false, false),
    FwVector('https://a.com:6379/', false, false),
    FwVector('rtmpe://live.example.com/app/key', false, true),
  ];

  /// Control characters are never allowed anywhere. (A space inside a path or query is normal in
  /// playlists; spaces and backslashes in the HOST part are checked in [checkUrl].)
  static bool hasBadChars(String url) {
    for (final u in url.codeUnits) {
      if (u < 0x20 || u == 0x7f) return true;
    }
    return false;
  }

  /// `good.com@evil.com` and `good.com:443@evil.com` are fake hosts. Normal logins such as
  /// `admin:pass@camera` pass: the REAL host (after the last '@') is still checked in full.
  static bool _deceptiveUserInfo(String u) {
    if (u.contains('@')) return true;
    final i = u.indexOf(':');
    final user = i >= 0 ? u.substring(0, i) : u;
    final String? pass = i >= 0 ? u.substring(i + 1) : null;
    if (!user.contains('.')) return false;
    if (pass == null) return true;
    return pass.isNotEmpty && pass.length <= 5 && _digits.hasMatch(pass);
  }

  static const Set<String> _loopbackNames = <String>{
    'localhost',
    'ip6-localhost',
    'ip6-loopback',
    'localtest.me',
    'lvh.me',
    'vcap.me',
  };
  static const List<String> _loopbackSuffixes = <String>[
    '.localhost',
    '.localtest.me',
    '.lvh.me',
    '.vcap.me',
  ];
  static const List<String> _wildcardDns = <String>[
    '.nip.io',
    '.sslip.io',
    '.xip.io',
  ];

  static int? _octet(String l) {
    if (l.isEmpty || l.length > 3 || !_digits.hasMatch(l)) return null;
    if (l.length > 1 && l.startsWith('0')) return null;
    final n = int.parse(l);
    return n > 255 ? null : n;
  }

  static List<int>? _lastFour(List<String> parts) {
    if (parts.length < 4) return null;
    final t = parts.sublist(parts.length - 4);
    final out = <int>[];
    for (final p in t) {
      final n = _octet(p);
      if (n == null) return null;
      out.add(n);
    }
    return out;
  }

  /// `127.0.0.1.nip.io` / `10-0-0-5.sslip.io` simply point at the IP written inside them.
  static List<int>? _wildcardDnsIp(String host) {
    String? name;
    for (final suffix in _wildcardDns) {
      if (host.endsWith(suffix)) {
        name = host.substring(0, host.length - suffix.length);
        break;
      }
    }
    if (name == null) return null;
    final labels = name.split('.');
    final dotted = _lastFour(labels);
    if (dotted != null) return dotted;
    return _lastFour(labels.last.split('-'));
  }

  /// Returns a [FwCode]. 0 means the address may be opened.
  static int checkUrl(String url, {bool allowLan = false}) {
    if (url.isEmpty || url.length > maxUrlLength) return FwCode.badLength;
    if (hasBadChars(url)) return FwCode.badChars;
    final sep = url.indexOf('://');
    if (sep < 0) return FwCode.badScheme;
    final scheme = url.substring(0, sep).toLowerCase();
    if (!_schemes.contains(scheme)) return FwCode.badScheme;

    final rest = url.substring(sep + 3);
    var end = rest.length;
    for (var i = 0; i < rest.length; i++) {
      final c = rest[i];
      if (c == '/' || c == '?' || c == '#') {
        end = i;
        break;
      }
    }
    final authorityFull = rest.substring(0, end);
    if (authorityFull.contains(' ') || authorityFull.contains('\\'))
      return FwCode.badChars;
    var authority = authorityFull;
    final at = authorityFull.lastIndexOf('@');
    if (at >= 0) {
      if (_deceptiveUserInfo(authorityFull.substring(0, at)))
        return FwCode.userInfo;
      authority = authorityFull.substring(at + 1);
    }

    String hostRaw;
    String? portRaw;
    var bracketed = false;
    if (authority.startsWith('[')) {
      bracketed = true;
      final close = authority.indexOf(']');
      if (close < 0) return FwCode.noHost;
      final after = authority.substring(close + 1);
      if (after.isEmpty) {
        portRaw = null;
      } else if (after.startsWith(':')) {
        portRaw = after.substring(1);
      } else {
        return FwCode.badPort;
      }
      hostRaw = authority.substring(1, close);
    } else {
      final i = authority.lastIndexOf(':');
      if (i >= 0) {
        hostRaw = authority.substring(0, i);
        portRaw = authority.substring(i + 1);
      } else {
        hostRaw = authority;
        portRaw = null;
      }
    }

    if (portRaw != null) {
      final p = portRaw;
      if (p.isEmpty || p.length > 5 || !_digits.hasMatch(p))
        return FwCode.badPort;
      final n = int.parse(p);
      if (n < 1 || n > 65535) return FwCode.badPort;
      if (_badPorts.contains(n) || (n >= 6665 && n <= 6669))
        return FwCode.dangerousPort;
    }

    var host = hostRaw;
    while (host.endsWith('.')) {
      host = host.substring(0, host.length - 1);
    }
    host = host.toLowerCase();
    if (host.isEmpty) return FwCode.noHost;

    if (bracketed) {
      final a6 = InternetAddress.tryParse(host);
      if (a6 != null && a6.type == InternetAddressType.IPv6) {
        return _classifyV6(a6.rawAddress, allowLan);
      }
      return FwCode.noHost;
    }
    // Real host names only contain letters, digits, '-', '_' and '.'. Other ASCII characters are a
    // way to confuse a filter. Non-ASCII (international names) is fine.
    for (final u in host.codeUnits) {
      final ok =
          u >= 0x80 ||
          (u >= 0x30 && u <= 0x39) ||
          (u >= 0x61 && u <= 0x7a) ||
          u == 0x2d ||
          u == 0x2e ||
          u == 0x5f;
      if (!ok) return FwCode.badHost;
    }
    if (_loopbackNames.contains(host) || _loopbackSuffixes.any(host.endsWith))
      return FwCode.loopback;
    final v4 = _parseV4(host);
    if (v4 != null) return _classifyV4(v4, allowLan);
    final wild = _wildcardDnsIp(host);
    if (wild != null) {
      final w = _classifyV4(wild, allowLan);
      if (w != FwCode.allowed) return w;
    }
    if (_looksDisguised(host)) return FwCode.disguisedIp;
    return FwCode.allowed;
  }

  static List<int>? _parseV4(String h) {
    final parts = h.split('.');
    if (parts.length != 4) return null;
    final out = <int>[];
    for (final p in parts) {
      if (p.isEmpty || p.length > 3 || !_digits.hasMatch(p)) return null;
      if (p.length > 1 && p.startsWith('0')) return null;
      final n = int.parse(p);
      if (n > 255) return null;
      out.add(n);
    }
    return out;
  }

  static bool _looksDisguised(String host) {
    if (host.isEmpty) return false;
    final labels = host.split('.');
    for (final l in labels) {
      if (l.length > 2 && (l.startsWith('0x') || l.startsWith('0X')))
        return true;
    }
    final allNumeric = labels.every((l) => l.isNotEmpty && _digits.hasMatch(l));
    if (allNumeric) {
      return labels.length != 4 ||
          labels.any((l) => l.length > 1 && l.startsWith('0'));
    }
    return false;
  }

  static int _classifyV4(List<int> o, bool allowLan) {
    if (o[0] == 127 || o[0] == 0) return FwCode.loopback;
    if (o[0] == 169 && o[1] == 254) return FwCode.linkLocal;
    if (o[0] >= 224) return FwCode.reservedIp;
    final isPrivate =
        o[0] == 10 ||
        (o[0] == 172 && o[1] >= 16 && o[1] <= 31) ||
        (o[0] == 192 && o[1] == 168) ||
        (o[0] == 100 && o[1] >= 64 && o[1] <= 127);
    if (isPrivate) return allowLan ? FwCode.allowed : FwCode.privateLan;
    return FwCode.allowed;
  }

  static int _classifyV6(List<int> b, bool allowLan) {
    if (b.length != 16) return FwCode.noHost;
    int seg(int i) => (b[i * 2] << 8) | b[i * 2 + 1];
    List<int> v4of(int hi, int lo) => <int>[
      hi >> 8,
      hi & 0xff,
      lo >> 8,
      lo & 0xff,
    ];
    var zeroPrefix = true;
    for (var i = 0; i < 10; i++) {
      if (b[i] != 0) zeroPrefix = false;
    }
    if (zeroPrefix && b[10] == 0xff && b[11] == 0xff) {
      return _classifyV4(<int>[b[12], b[13], b[14], b[15]], allowLan);
    }
    var allZeroButLast = true;
    for (var i = 0; i < 15; i++) {
      if (b[i] != 0) allZeroButLast = false;
    }
    if (allZeroButLast && (b[15] == 0 || b[15] == 1)) return FwCode.loopback;
    // V6: an IPv4 address hidden inside an IPv6 one (NAT64, 6to4, IPv4-compatible) is judged as the
    // IPv4 address it really is.
    if (seg(0) == 0x0064 &&
        seg(1) == 0xff9b &&
        seg(2) == 0 &&
        seg(3) == 0 &&
        seg(4) == 0 &&
        seg(5) == 0) {
      return _classifyV4(v4of(seg(6), seg(7)), allowLan);
    }
    if (seg(0) == 0x2002) return _classifyV4(v4of(seg(1), seg(2)), allowLan);
    var firstSixZero = true;
    for (var i = 0; i < 6; i++) {
      if (seg(i) != 0) firstSixZero = false;
    }
    if (firstSixZero) return _classifyV4(v4of(seg(6), seg(7)), allowLan);
    if (b[0] == 0xfe && (b[1] & 0xc0) == 0x80) return FwCode.linkLocal;
    if (b[0] == 0xff) return FwCode.reservedIp;
    if ((b[0] & 0xfe) == 0xfc || (b[0] == 0xfe && (b[1] & 0xc0) == 0xc0)) {
      return allowLan ? FwCode.allowed : FwCode.privateLan;
    }
    return FwCode.allowed;
  }

  /// Dart twin of zebfw_scan_bytes (C). Codes: 0 clean, 1 ELF, 2 DEX, 3 ZIP/APK, 4 script, 5 PE,
  /// 6 Mach-O, 7 HTML/JS page.
  static int scanBytes(List<int> b) {
    final n = b.length;
    if (n < 2) return 0;
    if (n >= 4 && b[0] == 0x7f && b[1] == 0x45 && b[2] == 0x4c && b[3] == 0x46)
      return 1;
    if (n >= 4 && b[0] == 0x64 && b[1] == 0x65 && b[2] == 0x78 && b[3] == 0x0a)
      return 2;
    if (n >= 4 &&
        b[0] == 0x50 &&
        b[1] == 0x4b &&
        (b[2] == 3 || b[2] == 5 || b[2] == 7) &&
        (b[3] == 4 || b[3] == 6 || b[3] == 8)) {
      return 3;
    }
    if (b[0] == 0x23 && b[1] == 0x21) return 4;
    if (b[0] == 0x4d && b[1] == 0x5a) return 5;
    if (n >= 4) {
      final m = (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3];
      if (m == 0xFEEDFACE ||
          m == 0xFEEDFACF ||
          m == 0xCEFAEDFE ||
          m == 0xCFFAEDFE ||
          m == 0xCAFEBABE) {
        return 6;
      }
    }
    var i = 0;
    if (n >= 3 && b[0] == 0xef && b[1] == 0xbb && b[2] == 0xbf) i = 3;
    while (i < n &&
        (b[i] == 0x20 || b[i] == 0x09 || b[i] == 0x0d || b[i] == 0x0a)) {
      i++;
    }
    if (i < n) {
      final tail = String.fromCharCodes(b.sublist(i, n < i + 9 ? n : i + 9));
      final low = tail.toLowerCase();
      if (low.startsWith('<!doctype') ||
          low.startsWith('<html') ||
          low.startsWith('<script'))
        return 7;
    }
    return 0;
  }

  static String scanKind(int code) {
    switch (code) {
      case 1:
        return 'ELF program';
      case 2:
        return 'DEX code';
      case 3:
        return 'zip/apk';
      case 4:
        return 'script';
      case 5:
        return 'Windows program';
      case 6:
        return 'Apple program';
      case 7:
        return 'html/js page';
      default:
        return 'clean';
    }
  }
}
