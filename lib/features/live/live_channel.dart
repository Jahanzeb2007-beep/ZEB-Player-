import 'live_geo.dart';

/// One live channel from `live_now.json`, with the country and category already tidied,
/// so "pakistan", "PAKISTAN" and "Pakistan" are one country with one flag.
class LiveChannel {
  const LiveChannel({
    required this.id,
    required this.name,
    required this.url,
    required this.videoId,
    required this.countryName,
    required this.countryKey,
    required this.iso,
    required this.category,
    required this.logo,
    required this.subscribers,
    required this.verified,
    required this.score,
    required this.language,
    required this.blockedIn,
    required this.availableIn,
    required this.showIn,
    required this.hideIn,
  });

  final String id;
  final String name;
  final String url;
  final String videoId;

  /// Display name ("Pakistan"), a lookup key ("pakistan") and the flag code ("PK", may be empty).
  final String countryName;
  final String countryKey;
  final String iso;
  final CategoryInfo category;
  final String logo;
  final int subscribers;
  final bool verified;
  final double score;
  final String language;
  final Set<String> blockedIn, availableIn, showIn, hideIn;

  String get flag => iso.isEmpty ? '\u{1F310}' : LiveGeo.flagEmoji(iso);
  String get categoryKey => category.key;

  /// The picture shown on the card: YouTube's own live thumbnail of this stream.
  String get thumbnail => 'https://i.ytimg.com/vi/$videoId/hqdefault_live.jpg';
  String get thumbnailFallback =>
      'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

  /// A channel is shown unless the phone's country is excluded (README rules of the live hub).
  bool visibleIn(String? countryCode) {
    final cc = (countryCode ?? '').toUpperCase();
    if (cc.isEmpty) return true;
    if (blockedIn.contains(cc)) return false;
    if (availableIn.isNotEmpty && !availableIn.contains(cc)) return false;
    if (hideIn.contains(cc)) return false;
    if (showIn.isNotEmpty && !showIn.contains(cc)) return false;
    return true;
  }

  static final RegExp _ytId = RegExp(r'^[A-Za-z0-9_\-]{11}$');

  static Set<String> _codes(Object? v) {
    if (v is! List) return const {};
    return v
        .map((e) => '$e'.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  static int _int(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? 0;
  }

  static double _double(Object? v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }

  /// null when the entry cannot be played (no video id and no YouTube id inside its links).
  static LiveChannel? fromJson(
    Map<String, dynamic> m, {
    String groupCountry = '',
  }) {
    final name = '${m['name'] ?? ''}'.trim();
    final url = '${m['url'] ?? ''}'.trim();

    var vid = '${m['video_id'] ?? ''}'.trim();
    if (!_ytId.hasMatch(vid)) vid = _idFrom('${m['embed_url_direct'] ?? ''}');
    if (!_ytId.hasMatch(vid)) vid = _idFrom('${m['embed_url'] ?? ''}');
    if (!_ytId.hasMatch(vid)) vid = _idFrom(url);
    if (!_ytId.hasMatch(vid)) return null;

    final rawCountry = '${m['country'] ?? ''}'.trim().isNotEmpty
        ? '${m['country']}'
        : groupCountry;
    final info = LiveGeo.country(rawCountry);
    final tidyName =
        info?.name ??
        (rawCountry.trim().isEmpty ? 'Other' : LiveGeo.titleCase(rawCountry));
    final key = info != null ? LiveGeo.norm(info.name) : LiveGeo.norm(tidyName);

    final logoRaw = '${m['logo'] ?? ''}'.trim();
    final logo = logoRaw.startsWith('http') ? logoRaw : '';

    return LiveChannel(
      id: vid,
      name: name.isEmpty ? (url.isEmpty ? 'Live' : url) : name,
      url: url,
      videoId: vid,
      countryName: tidyName,
      countryKey: key,
      iso: info?.iso ?? '',
      category: LiveGeo.category('${m['category'] ?? ''}'),
      logo: logo,
      subscribers: _int(m['subscribers']),
      verified: m['verified'] == true,
      score: _double(m['score']),
      language: '${m['language'] ?? ''}'.trim(),
      blockedIn: _codes(m['blocked_in']),
      availableIn: _codes(m['available_in']),
      showIn: _codes(m['show_in']),
      hideIn: _codes(m['hide_in']),
    );
  }

  static String _idFrom(String link) {
    final u = Uri.tryParse(link);
    if (u == null) return '';
    final q = u.queryParameters['v'];
    if (q != null && _ytId.hasMatch(q)) return q;
    final segs = u.pathSegments;
    if (u.host.toLowerCase() == 'youtu.be' && segs.isNotEmpty)
      return segs.first;
    final i = segs.indexWhere(
      (e) => e == 'embed' || e == 'live' || e == 'shorts',
    );
    if (i >= 0 && i + 1 < segs.length) return segs[i + 1];
    return '';
  }
}

/// The whole list, read from `live_now.json`.
class LiveSnapshot {
  const LiveSnapshot({required this.channels, required this.generatedAt});

  static const LiveSnapshot empty = LiveSnapshot(
    channels: [],
    generatedAt: null,
  );

  final List<LiveChannel> channels;
  final DateTime? generatedAt;

  /// Reads both shapes: `{"countries":[{"country":..,"channels":[..]}]}` and `{"channels":[..]}`.
  /// Never throws: a broken entry is skipped, a broken file gives an empty list.
  static LiveSnapshot parse(Object? decoded) {
    final out = <LiveChannel>[];
    final seen = <String>{};
    void add(Object? raw, String group) {
      if (raw is! Map) return;
      final c = LiveChannel.fromJson(
        Map<String, dynamic>.from(raw),
        groupCountry: group,
      );
      if (c != null && seen.add(c.id)) out.add(c);
    }

    DateTime? when;
    if (decoded is Map) {
      when = DateTime.tryParse('${decoded['generated_at'] ?? ''}');
      final countries = decoded['countries'];
      if (countries is List) {
        for (final g in countries) {
          if (g is! Map) continue;
          final name = '${g['country'] ?? ''}';
          final list = g['channels'];
          if (list is List) {
            for (final raw in list) {
              add(raw, name);
            }
          }
        }
      }
      final flat = decoded['channels'];
      if (flat is List) {
        for (final raw in flat) {
          add(raw, '');
        }
      }
    }
    out.sort((a, b) {
      final c = a.countryName.compareTo(b.countryName);
      return c != 0 ? c : b.score.compareTo(a.score);
    });
    return LiveSnapshot(channels: out, generatedAt: when);
  }
}
