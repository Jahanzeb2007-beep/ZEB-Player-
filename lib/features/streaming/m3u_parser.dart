/// One line of an M3U / M3U8 channel list.
class M3uEntry {
  const M3uEntry({
    required this.name,
    required this.url,
    this.group = '',
    this.logo = '',
    this.tvgId = '',
    this.country = '',
    this.headers = const {},
  });
  final String name, url, group, logo, tvgId, country;
  final Map<String, String> headers;
}

class M3uParser {
  M3uParser._();

  static final _attr = RegExp(r'([A-Za-z0-9_\-]+)="([^"]*)"');

  static List<M3uEntry> parse(String text) {
    final out = <M3uEntry>[];
    String? info;
    final attrs = <String, String>{};
    final opts = <String, String>{};
    for (final rawLine
        in text.replaceFirst('\uFEFF', '').split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#EXTINF')) {
        info = line;
        attrs
          ..clear()
          ..addEntries(
            _attr
                .allMatches(line)
                .map((m) => MapEntry(m.group(1)!.toLowerCase(), m.group(2)!)),
          );
        opts.clear();
        continue;
      }
      if (line.startsWith('#EXTVLCOPT:')) {
        final kv = line.substring(11);
        final eq = kv.indexOf('=');
        if (eq > 0) {
          final k = kv.substring(0, eq).toLowerCase();
          final v = kv.substring(eq + 1);
          if (k == 'http-user-agent') opts['User-Agent'] = v;
          if (k == 'http-referrer' || k == 'http-referer') opts['Referer'] = v;
        }
        continue;
      }
      if (line.startsWith('#')) continue;
      // A URL line.
      var name = '';
      if (info != null) {
        final stripped = info.replaceAll(_attr, '');
        final comma = stripped.indexOf(',');
        if (comma >= 0) name = stripped.substring(comma + 1).trim();
      }
      if (name.isEmpty) name = attrs['tvg-name'] ?? '';
      if (name.isEmpty) name = line;
      out.add(
        M3uEntry(
          name: name,
          url: line,
          group: attrs['group-title'] ?? '',
          logo: attrs['tvg-logo'] ?? '',
          tvgId: attrs['tvg-id'] ?? '',
          country: attrs['tvg-country'] ?? '',
          headers: Map.of(opts),
        ),
      );
      info = null;
      attrs.clear();
      opts.clear();
    }
    return out;
  }
}
