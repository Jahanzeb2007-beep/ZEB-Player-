enum SafetyReason { adult, darkWeb, unsupportedScheme }

class SafetyVerdict {
  const SafetyVerdict.allowed() : allowed = true, reason = null;
  const SafetyVerdict.blocked(SafetyReason this.reason) : allowed = false;
  final bool allowed;
  final SafetyReason? reason;
}

/// Keeps adult and dark-web links out of the player. A word list can never be perfect:
/// it blocks the obvious and well-known cases, and it is deliberately stricter while a VPN
/// is active (the caller passes [strict]). Everything else plays normally.
class LinkSafety {
  LinkSafety._();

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

  static const _darkSuffixes = ['.onion', '.i2p', '.loki', '.exit'];
  static const _darkTokens = {
    'onion',
    'tor2web',
    'darknet',
    'darkweb',
    'deepweb',
  };

  /// Matched anywhere inside the host or path.
  static const _strongWords = [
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
    'nhentai',
    'rule34',
    'pornhub',
    'xxnx',
  ];

  /// Matched only as a whole word, so "essex" or "sussex" are never blocked.
  static const _weakTokens = {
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
  };

  /// Extra words used only in strict mode (VPN active), and then in the query string too.
  static const _strictTokens = {
    'adult',
    'adults',
    '18plus',
    'nsfw18',
    'lewd',
    'hotgirl',
    'hotgirls',
    'camshow',
    'camshows',
    'webcamsex',
  };

  static final _split = RegExp(r'[^a-z0-9]+');

  static String _decode(String s) {
    try {
      return Uri.decodeFull(s).toLowerCase();
    } on Object catch (_) {
      return s.toLowerCase();
    }
  }

  static SafetyVerdict check(Uri u, {bool strict = false}) {
    final scheme = u.scheme.toLowerCase();
    if (!allowedSchemes.contains(scheme))
      return const SafetyVerdict.blocked(SafetyReason.unsupportedScheme);

    final host = u.host.toLowerCase();
    for (final s in _darkSuffixes) {
      if (host.endsWith(s))
        return const SafetyVerdict.blocked(SafetyReason.darkWeb);
    }

    final hostPath = '$host${_decode(u.path)}';
    final tokens = hostPath.split(_split).where((e) => e.isNotEmpty).toSet();
    if (tokens.any(_darkTokens.contains))
      return const SafetyVerdict.blocked(SafetyReason.darkWeb);

    for (final w in _strongWords) {
      if (hostPath.contains(w))
        return const SafetyVerdict.blocked(SafetyReason.adult);
    }
    if (tokens.any(_weakTokens.contains))
      return const SafetyVerdict.blocked(SafetyReason.adult);

    if (strict) {
      final query = u.query.isEmpty ? '' : _decode(u.query);
      final all = {
        ...tokens,
        ...query.split(_split).where((e) => e.isNotEmpty),
      };
      if (all.any(_strictTokens.contains) || all.any(_weakTokens.contains)) {
        return const SafetyVerdict.blocked(SafetyReason.adult);
      }
      for (final w in _strongWords) {
        if (query.contains(w))
          return const SafetyVerdict.blocked(SafetyReason.adult);
      }
    }
    return const SafetyVerdict.allowed();
  }
}
