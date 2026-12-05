import 'dart:convert';
import 'dart:io' show InternetAddress, InternetAddressType;
import 'dart:typed_data';

/// Why a link, a download or a playlist was refused.
class SecurityVerdict {
  const SecurityVerdict.ok() : allowed = true, reason = '';
  const SecurityVerdict.blocked(this.reason) : allowed = false;
  final bool allowed;
  final String reason;
}

/// The security gate around everything that comes from the internet into the player.
///
/// Pure Dart, no Flutter: the app, the unit tests and the GitHub check use the very same rules.
/// It is the twin of tool/streaming_security.py; the GitHub "STREAMING SECURITY" check runs both
/// against the same list of bad and good samples.
///
/// What it closes (a stream is only ever *media bytes*, so these are the ways something else
/// could be smuggled in):
///  * links: only https + a real domain name for the built-in channel list ([strict]); no IP
///    addresses, `user@host` tricks, look-alike (punycode) domains, odd ports, other-app schemes
///    (`intent:`, `content:`, `file:`, `javascript:`), loopback/link-local, adult and dark-web;
///  * redirects: never https -> http, and the new place is checked again;
///  * files: programs, installers, scripts and archives are refused by name, by content type and
///    by their first bytes, so a "video" that is really an .apk/.exe/.zip never reaches a decoder;
///  * playlists (HLS/DASH): every link inside is checked; one bad link refuses the playlist.
///
/// Honest limit: this cannot promise "100% virus free". A bug inside the video decoder itself is
/// out of its reach, which is why the player libraries must be kept up to date.
class StreamSecurity {
  StreamSecurity._();

  static const allowedSchemes = {
    'http',
    'https',
    'rtsp',
    'rtsps',
    'rtmp',
    'rtmps',
    'rtmpt',
    'rtp',
    'udp',
    'srt',
    'mms',
  };
  static const maxUrlLength = 2048;
  static const maxRedirects = 4;
  static const maxPlaylistBytes = 2000000;
  static const maxPlaylistLines = 50000;
  static const maxPlaylistHostsStrict = 8;

  static const dangerousExt = {
    '.apk',
    '.xapk',
    '.apks',
    '.aab',
    '.exe',
    '.msi',
    '.dll',
    '.so',
    '.dex',
    '.jar',
    '.bat',
    '.cmd',
    '.sh',
    '.ps1',
    '.vbs',
    '.scr',
    '.com',
    '.zip',
    '.rar',
    '.7z',
    '.tar',
    '.dmg',
    '.iso',
    '.pkg',
    '.deb',
    '.rpm',
    '.js',
    '.wasm',
    '.lnk',
    '.jse',
    '.hta',
    '.reg',
    '.apkm',
  };
  static const strictExtraExt = {
    '.html',
    '.htm',
    '.php',
    '.asp',
    '.aspx',
    '.jsp',
    '.cgi',
    '.json',
    '.txt',
    '.pdf',
    '.doc',
    '.docx',
    '.xls',
    '.xlsx',
    '.ppt',
    '.pptx',
    '.svg',
    '.swf',
  };
  static const blockedMime = {
    'application/x-msdownload',
    'application/vnd.android.package-archive',
    'application/x-sh',
    'application/java-archive',
    'application/zip',
    'application/x-zip-compressed',
    'application/x-executable',
    'application/x-dosexec',
    'application/x-apple-diskimage',
    'application/x-msi',
    'application/x-rar-compressed',
    'application/x-7z-compressed',
    'application/x-tar',
    'application/javascript',
    'text/javascript',
    'application/x-javascript',
    'application/x-shockwave-flash',
    'application/x-bat',
    'application/x-csh',
    'application/vnd.microsoft.portable-executable',
    'application/x-msdos-program',
    'application/pdf',
  };
  static const _localSuffixes = [
    '.local',
    '.localhost',
    '.internal',
    '.lan',
    '.home',
    '.corp',
    '.intranet',
    '.home.arpa',
    '.localdomain',
  ];
  static const _darkSuffixes = ['.onion', '.i2p', '.loki', '.exit'];
  static const _badWords = [
    'porn',
    'xvideo',
    'xnxx',
    'xhamster',
    'hentai',
    'redtube',
    'youporn',
    'brazzers',
    'chaturbate',
    'stripchat',
    'bongacams',
    'livejasmin',
    'spankbang',
    'eporner',
    'onlyfans',
    'camgirl',
    'pornhub',
    'xxnx',
  ];
  static const _badTokens = {
    'xxx',
    'sex',
    'sexy',
    'nude',
    'nudes',
    'nsfw',
    'erotic',
    'erotica',
    'escort',
    'escorts',
    'milf',
    'topless',
    'onion',
    'tor2web',
    'darknet',
    'darkweb',
    'deepweb',
  };
  static const _badTextStarts = [
    '<script',
    '<?php',
    '<html',
    '<!doctype html',
    '<iframe',
    'javascript:',
    'powershell',
    '@echo off',
  ];

  static final _numericHost = RegExp(
    r'^(0x[0-9a-f]+|\d+)(\.(0x[0-9a-f]+|\d+)){0,3}$',
  );
  static final _split = RegExp(r'[^a-z0-9]+');
  static final _dangerousQuery = RegExp(
    r'(^|[=&])(javascript|data|file|content|intent):',
  );
  static final _uriAttr = RegExp(r'URI="([^"]*)"', caseSensitive: false);
  static final _baseUrl = RegExp(
    r'<BaseURL[^>]*>([^<]+)</BaseURL>',
    caseSensitive: false,
  );

  static String _extOf(String path) {
    final p = path.toLowerCase().split(';').first;
    final base = p.split('/').last;
    final i = base.lastIndexOf('.');
    return i < 0 ? '' : base.substring(i);
  }

  /// [strict] = the built-in channel list (every channel the app shows on its own).
  /// Not strict = a link the person pasted or opened themselves (their own home server is fine).
  static SecurityVerdict vetUrl(String raw, {bool strict = false}) {
    if (raw.trim().isEmpty) return const SecurityVerdict.blocked('empty link');
    if (raw.length > maxUrlLength)
      return const SecurityVerdict.blocked('link too long');
    for (final u in raw.runes) {
      if (u < 33 || u == 127)
        return const SecurityVerdict.blocked(
          'spaces or control characters in link',
        );
    }
    final Uri uri;
    try {
      uri = Uri.parse(raw);
    } on Object catch (_) {
      return const SecurityVerdict.blocked('malformed link');
    }
    return vetUri(uri, strict: strict);
  }

  /// [allowLoopback] is only for a redirect that stays on the very same host as the link it started from.
  static SecurityVerdict vetUri(
    Uri uri, {
    bool strict = false,
    bool allowLoopback = false,
  }) {
    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    if (strict && scheme != 'https')
      return const SecurityVerdict.blocked('catalogue links must be https');
    if (!allowedSchemes.contains(scheme))
      return SecurityVerdict.blocked("scheme '$scheme' not allowed");
    if (uri.userInfo.isNotEmpty || uri.authority.contains('@'))
      return const SecurityVerdict.blocked('login/@ trick in link');
    if (host.isEmpty) return const SecurityVerdict.blocked('no host');
    if (host == 'localhost' || _localSuffixes.any(host.endsWith))
      return const SecurityVerdict.blocked('local-network name');

    final ip = InternetAddress.tryParse(host);
    if (ip == null && _numericHost.hasMatch(host))
      return const SecurityVerdict.blocked('disguised IP address');
    if (ip != null) {
      if (strict)
        return const SecurityVerdict.blocked(
          'catalogue links must use a domain name, not an IP',
        );
      if ((!allowLoopback && ip.isLoopback) ||
          ip.isLinkLocal ||
          ip.isMulticast ||
          _isUnspecified(ip)) {
        return const SecurityVerdict.blocked('loopback/link-local address');
      }
    } else if (strict) {
      if (!host.contains('.'))
        return const SecurityVerdict.blocked('host is not a real domain');
      if (host.split('.').any((l) => l.startsWith('xn--')))
        return const SecurityVerdict.blocked('look-alike (punycode) domain');
      if (uri.hasPort && uri.port != 443)
        return const SecurityVerdict.blocked('unusual port');
    }

    if (_darkSuffixes.any(host.endsWith))
      return const SecurityVerdict.blocked('dark web address');
    final low = '$host${uri.path}'.toLowerCase();
    if (_badWords.any(low.contains))
      return const SecurityVerdict.blocked('adult word in link');
    if (low.split(_split).where((t) => t.isNotEmpty).any(_badTokens.contains)) {
      return const SecurityVerdict.blocked('adult/dark word in link');
    }

    final ext = _extOf(uri.path);
    if (dangerousExt.contains(ext))
      return SecurityVerdict.blocked('program/archive file ($ext)');
    if (strict && strictExtraExt.contains(ext))
      return SecurityVerdict.blocked('web page/document ($ext)');
    if (_dangerousQuery.hasMatch(uri.query.toLowerCase()))
      return const SecurityVerdict.blocked('dangerous scheme inside the link');
    return const SecurityVerdict.ok();
  }

  static bool _isUnspecified(InternetAddress a) {
    if (a.type == InternetAddressType.IPv4)
      return a.rawAddress.every((b) => b == 0);
    return a.rawAddress.every((b) => b == 0);
  }

  /// A redirect may never go from https to http, and the new place must pass the same rules.
  static SecurityVerdict vetRedirect(Uri from, Uri to, {bool strict = false}) {
    if (from.scheme.toLowerCase() == 'https' &&
        to.scheme.toLowerCase() != 'https') {
      return const SecurityVerdict.blocked('redirect downgrades https');
    }
    // A redirect to the loopback address is refused, unless the link already started on that same
    // host (never the case for a public site: public -> 127.0.0.1 stays blocked).
    final sameHost = from.host.toLowerCase() == to.host.toLowerCase();
    return vetUri(to, strict: strict, allowLoopback: sameHost && !strict);
  }

  /// Looks at the content type and the first bytes. A "video" that starts like a program,
  /// an archive or a web page is refused before any decoder sees it.
  static SecurityVerdict vetResponse(String? mime, Uint8List head) {
    final m = (mime ?? '').split(';').first.trim().toLowerCase();
    if (blockedMime.contains(m))
      return SecurityVerdict.blocked('content type $m');
    bool starts(List<int> magic) {
      if (head.length < magic.length) return false;
      for (var i = 0; i < magic.length; i++) {
        if (head[i] != magic[i]) return false;
      }
      return true;
    }

    const bad = <(List<int>, String)>[
      ([0x4D, 0x5A], 'Windows program'),
      ([0x7F, 0x45, 0x4C, 0x46], 'Linux/Android program'),
      ([0x50, 0x4B, 0x03, 0x04], 'zip/apk/jar archive'),
      ([0x50, 0x4B, 0x05, 0x06], 'zip archive'),
      ([0x64, 0x65, 0x78, 0x0A], 'Android dex code'),
      ([0x23, 0x21], 'script'),
      ([0x52, 0x61, 0x72, 0x21], 'rar archive'),
      ([0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C], '7z archive'),
      ([0x25, 0x50, 0x44, 0x46], 'pdf document'),
      ([0xCA, 0xFE, 0xBA, 0xBE], 'java class / fat binary'),
      ([0xCF, 0xFA, 0xED, 0xFE], 'Mac program'),
      ([0xFE, 0xED, 0xFA], 'Mac program'),
      ([0xD0, 0xCF, 0x11, 0xE0], 'old Office document'),
    ];
    for (final (magic, what) in bad) {
      if (starts(magic))
        return SecurityVerdict.blocked('file starts like a $what');
    }
    final text = latin1
        .decode(head.length > 512 ? head.sublist(0, 512) : head)
        .replaceFirst('\u00EF\u00BB\u00BF', '')
        .trimLeft()
        .toLowerCase();
    if (_badTextStarts.any(text.startsWith))
      return const SecurityVerdict.blocked('file is a web page or script');
    return const SecurityVerdict.ok();
  }

  /// Checks an HLS (.m3u8) or DASH (.mpd) playlist and EVERY link inside it.
  static SecurityVerdict vetPlaylist(
    String text,
    Uri base, {
    bool strict = false,
  }) {
    if (utf8.encode(text).length > maxPlaylistBytes)
      return const SecurityVerdict.blocked('playlist too big');
    if (text.contains('\u0000'))
      return const SecurityVerdict.blocked('binary data in playlist');
    final t = text.replaceFirst('\uFEFF', '').trimLeft();
    final head = (t.length > 512 ? t.substring(0, 512) : t).toLowerCase();

    if (head.startsWith('<?xml') || head.startsWith('<mpd')) {
      if (RegExp(
        r'<script|javascript:|<iframe',
        caseSensitive: false,
      ).hasMatch(t)) {
        return const SecurityVerdict.blocked('script inside DASH manifest');
      }
      for (final m in _baseUrl.allMatches(t)) {
        final v = vetUri(base.resolve(m.group(1)!.trim()), strict: strict);
        if (!v.allowed)
          return SecurityVerdict.blocked('manifest link: ${v.reason}');
      }
      return const SecurityVerdict.ok();
    }
    if (!t.startsWith('#EXTM3U'))
      return const SecurityVerdict.blocked('not a playlist');

    final lines = const LineSplitter().convert(t);
    if (lines.length > maxPlaylistLines)
      return const SecurityVerdict.blocked('playlist has too many lines');
    final hosts = <String>{};
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final links = <String>[];
      if (line.startsWith('#')) {
        for (final m in _uriAttr.allMatches(line)) {
          links.add(m.group(1)!);
        }
      } else {
        links.add(line);
      }
      for (final link in links) {
        final Uri full;
        try {
          full = base.resolve(link);
        } on Object catch (_) {
          return const SecurityVerdict.blocked('playlist link: malformed');
        }
        final v = vetUri(full, strict: strict);
        if (!v.allowed)
          return SecurityVerdict.blocked('playlist link: ${v.reason}');
        if (strict && base.scheme == 'https' && full.scheme != 'https') {
          return const SecurityVerdict.blocked(
            'playlist link downgrades to http',
          );
        }
        hosts.add(full.host.toLowerCase());
      }
    }
    if (strict && hosts.length > maxPlaylistHostsStrict)
      return const SecurityVerdict.blocked(
        'playlist uses too many different servers',
      );
    return const SecurityVerdict.ok();
  }
}
