import 'dart:convert';
import 'stream_models.dart';

enum RepairError { empty, noLink, badLink }

class RepairResult {
  const RepairResult.ok(StreamSource this.source, this.notes) : error = null;
  const RepairResult.fail(RepairError this.error)
    : source = null,
      notes = const [];

  final StreamSource? source;
  final RepairError? error;

  /// Keys of what was fixed: 'scheme', 'extracted', 'spaces', 'https', 'trailing', 'headers', 'cloud'.
  final List<String> notes;
  bool get ok => source != null;
}

/// Turns what a person pastes (often messy) into a link a player can open.
/// It only repairs obvious typing / copy-paste damage. A link that is really dead
/// cannot be revived by any player.
class LinkRepair {
  LinkRepair._();

  static const supportedSchemes = {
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

  static const _typos = {
    'htp': 'http',
    'htpp': 'http',
    'htttp': 'http',
    'hxxp': 'http',
    'ttp': 'http',
    'http': 'http',
    'htps': 'https',
    'htpps': 'https',
    'htttps': 'https',
    'hxxps': 'https',
    'ttps': 'https',
    'https': 'https',
  };

  static final _zeroWidth = RegExp(r'[\u200B-\u200F\u202A-\u202E\u2060\uFEFF]');
  static final _wrapper = RegExp('''^[\\s"'<\\[(]+|[\\s"'>\\])]+\$''');
  static final _finder = RegExp(
    r'(?:https?|rtsps?|rtmps?|rtmpt|rtp|udp|srt|mms)://[^\s<>"]+',
    caseSensitive: false,
  );
  static final _schemeHead = RegExp(r'^([a-zA-Z]{2,8})(:/{0,2}|//)(?=\S)');
  static final _hostLike = RegExp(
    r'^(?:[A-Za-z0-9\-]+\.)+[A-Za-z]{2,}(?::\d+)?(?:[/?#]|$)',
  );
  static final _ipLike = RegExp(
    r'^\d{1,3}(?:\.\d{1,3}){3}(?::\d+)?(?:[/?#]|$)',
  );
  static final _ytId = RegExp(r'^[A-Za-z0-9_\-]{11}$');
  // A link like "x.com/my video.mp4" (with its http scheme): what follows the first space still looks like the end of a file name.
  static final _spacedTail = RegExp(
    r'^[^:\n]{1,120}\.[A-Za-z0-9]{2,5}(?:[?#].*)?$',
  );

  static RepairResult repair(String raw) {
    final notes = <String>[];
    var t = raw.replaceAll(_zeroWidth, '').trim();
    t = t.replaceAll(_wrapper, '');
    if (t.isEmpty) return const RepairResult.fail(RepairError.empty);
    t = _joinBrokenLink(t);

    // 1) scheme typos: "http//x", "https:/x", "htps://x"
    final head = _schemeHead.firstMatch(t);
    if (head != null) {
      final typed = head.group(1)!.toLowerCase();
      final fixed = _typos[typed] ?? typed;
      if (supportedSchemes.contains(fixed)) {
        if (fixed != typed || head.group(2) != '://') notes.add('scheme');
        t = '$fixed://${t.substring(head.end)}';
      }
    } else if (t.startsWith('//')) {
      t = 'https:$t';
      notes.add('https');
    } else if (_ipLike.hasMatch(t)) {
      t = 'http://$t';
      notes.add('https');
    } else if (_hostLike.hasMatch(t)) {
      t = 'https://$t';
      notes.add('https');
    }

    // 2) pull the link out of surrounding text
    final matches = _finder.allMatches(t).toList();
    if (matches.isEmpty) return const RepairResult.fail(RepairError.noLink);
    final first = matches.first;
    var candidate = first.group(0)!;
    final rest = t.substring(first.end);
    if (first.start == 0 &&
        matches.length == 1 &&
        rest.startsWith(RegExp(r'\s')) &&
        _spacedTail.hasMatch(rest.trim())) {
      // One link that contains spaces (for example "x.com/my video.mp4").
      candidate = t;
      notes.add('spaces');
    } else if (first.start != 0 || first.end != t.length) {
      notes.add('extracted');
    }

    // 3) Kodi-style "url|User-Agent=x&Referer=y"
    final headers = <String, String>{};
    final pipe = candidate.indexOf('|');
    if (pipe > 0) {
      for (final part in candidate.substring(pipe + 1).split('&')) {
        final eq = part.indexOf('=');
        if (eq <= 0) continue;
        final key = _headerName(Uri.decodeComponent(part.substring(0, eq)));
        final val = Uri.decodeComponent(part.substring(eq + 1));
        if (key.isNotEmpty && val.isNotEmpty) headers[key] = val;
      }
      candidate = candidate.substring(0, pipe);
      if (headers.isNotEmpty) notes.add('headers');
    }

    // 4) clean the end, decode &amp;, encode unsafe characters
    final trimmed = candidate.replaceAll(RegExp(r'[),.;\]]+$'), '');
    if (trimmed != candidate) notes.add('trailing');
    candidate = trimmed.replaceAll('&amp;', '&');
    candidate = _encodeUnsafe(candidate);
    final direct = _directLink(candidate);
    if (direct != candidate) {
      candidate = direct;
      notes.add('cloud');
    }

    final uri = Uri.tryParse(candidate);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !supportedSchemes.contains(uri.scheme.toLowerCase())) {
      return const RepairResult.fail(RepairError.badLink);
    }

    final yt = youtubeId(uri);
    final isYoutubeHost = _isYoutubeHost(uri.host);
    final kind = isYoutubeHost ? StreamKind.youtube : kindOf(uri);
    return RepairResult.ok(
      StreamSource(
        original: raw,
        url: uri.toString(),
        kind: kind,
        headers: headers,
        title: _titleOf(uri),
        youtubeId: yt,
      ),
      notes,
    );
  }

  static final _startsWithScheme = RegExp(
    r'^(?:https?|rtsps?|rtmps?|rtmpt|rtp|udp|srt|mms)://',
    caseSensitive: false,
  );

  /// A long link copied from a wrapped line can arrive with a line break inside it
  /// ("https://host-\ncdn.example.com/a.m3u8"). That used to end as "No video link was found".
  /// Joins the pieces back into one link, only when it is clearly one link cut in two.
  static String _joinBrokenLink(String t) {
    final parts = t
        .split(RegExp(r'\s*[\r\n]+\s*'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length < 2 || parts.length > 6) return t;
    if (parts.any((p) => RegExp(r'\s').hasMatch(p)))
      return t; // real text with spaces: leave it alone
    if (!_startsWithScheme.hasMatch(parts.first)) return t;
    if (parts.skip(1).any(_startsWithScheme.hasMatch))
      return t; // several links: not one broken link
    final joined = parts.join();
    final u = Uri.tryParse(joined);
    if (u == null || !u.hasAuthority || !u.host.contains('.')) return t;
    final first = Uri.tryParse(parts.first);
    final firstIsComplete =
        first != null &&
        first.host.contains('.') &&
        !RegExp(r'[-./_~%=&?:]$').hasMatch(parts.first);
    return firstIsComplete ? t : joined;
  }

  /// Every link inside a pasted message, in order, without repeats. A whole chat message
  /// with five links gives five entries (the single-link repair above only needs the first).
  static List<String> extractLinks(String raw) {
    final text = raw.replaceAll(_zeroWidth, '');
    final seen = <String>{};
    final out = <String>[];
    for (final m in _finder.allMatches(text)) {
      final link = m.group(0)!.replaceAll(RegExp(r'[),.;\]]+$'), '');
      if (link.isNotEmpty && seen.add(link)) out.add(link);
    }
    return out;
  }

  /// Share links that open a web page are turned into the link of the file itself:
  /// Dropbox (?dl=0 -> ?dl=1), Google Drive (/file/d/ID/view) and GitHub (/blob/ -> raw).
  static String _directLink(String link) {
    final u = Uri.tryParse(link);
    if (u == null || !u.hasAuthority) return link;
    final host = u.host.toLowerCase();
    if (host == 'dropbox.com' || host == 'www.dropbox.com') {
      final q = Map<String, String>.of(u.queryParameters);
      q['dl'] = '1';
      return u.replace(queryParameters: q).toString();
    }
    if (host == 'drive.google.com') {
      final segs = u.pathSegments;
      String? id;
      if (segs.length >= 3 && segs[0] == 'file' && segs[1] == 'd') id = segs[2];
      if (id == null && u.path == '/open') id = u.queryParameters['id'];
      if (id != null && id.isNotEmpty)
        return 'https://drive.google.com/uc?export=download&id=$id';
    }
    if (host == 'github.com' || host == 'www.github.com') {
      final segs = u.pathSegments;
      if (segs.length >= 5 && segs[2] == 'blob') {
        return 'https://raw.githubusercontent.com/${segs[0]}/${segs[1]}/${segs[3]}/${segs.sublist(4).join('/')}';
      }
    }
    return link;
  }

  static StreamKind kindOf(Uri u) {
    final s = u.scheme.toLowerCase();
    if (s == 'rtsp' || s == 'rtsps') return StreamKind.rtsp;
    if (s == 'rtmp' || s == 'rtmps' || s == 'rtmpt') return StreamKind.rtmp;
    if (s == 'udp' || s == 'rtp' || s == 'srt' || s == 'mms')
      return StreamKind.udp;
    final p = u.path.toLowerCase();
    if (p.endsWith('.m3u8') || p.contains('.m3u8/')) return StreamKind.hls;
    if (p.endsWith('.mpd')) return StreamKind.dash;
    if (p.endsWith('.m3u') || p.endsWith('.pls')) return StreamKind.playlist;
    return StreamKind.http;
  }

  static bool _isYoutubeHost(String host) {
    final h = host.toLowerCase();
    return h == 'youtu.be' ||
        h == 'youtube.com' ||
        h.endsWith('.youtube.com') ||
        h == 'youtube-nocookie.com';
  }

  /// The 11-character video id of a YouTube link, or null (channel pages, playlists ...).
  static String? youtubeId(Uri u) {
    if (!_isYoutubeHost(u.host)) return null;
    final host = u.host.toLowerCase();
    String? id;
    if (host == 'youtu.be') {
      id = u.pathSegments.isNotEmpty ? u.pathSegments.first : null;
    } else if (u.queryParameters['v'] != null) {
      id = u.queryParameters['v'];
    } else if (u.pathSegments.length >= 2 &&
        const {'embed', 'live', 'shorts', 'v'}.contains(u.pathSegments.first)) {
      id = u.pathSegments[1];
    }
    return (id != null && _ytId.hasMatch(id)) ? id : null;
  }

  static String _headerName(String k) {
    switch (k.trim().toLowerCase()) {
      case 'user-agent':
      case 'useragent':
        return 'User-Agent';
      case 'referer':
      case 'referrer':
        return 'Referer';
      case 'origin':
        return 'Origin';
      case 'cookie':
        return 'Cookie';
      case 'authorization':
        return 'Authorization';
      default:
        return '';
    }
  }

  static String _encodeUnsafe(String s) {
    const unsafe = '"<>`{}\\^ ';
    final out = StringBuffer();
    for (final rune in s.runes) {
      final ch = String.fromCharCode(rune);
      if (rune <= 0x20 || rune >= 0x7F || unsafe.contains(ch)) {
        for (final b in utf8.encode(ch)) {
          out.write('%${b.toRadixString(16).toUpperCase().padLeft(2, '0')}');
        }
      } else {
        out.write(ch);
      }
    }
    return out.toString();
  }

  static String _titleOf(Uri u) {
    if (u.pathSegments.isNotEmpty) {
      final last = u.pathSegments.lastWhere(
        (e) => e.isNotEmpty,
        orElse: () => '',
      );
      if (last.isNotEmpty) {
        try {
          return Uri.decodeComponent(last);
        } on Object catch (_) {
          return last;
        }
      }
    }
    return u.host;
  }
}
