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
    this.madeForKids = false,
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

  /// `made_for_kids: true` in live_now.json (the hub robot reads it from YouTube).
  final bool madeForKids;

  /// Kids content is never auto-played. Also true for the "Kids" category even when the robot
  /// did not set the flag, because guessing wrong in that direction is the safe mistake.
  bool get treatAsKids => madeForKids || category.key == 'kids';

  /// Same channel, marked as made for kids (so it never auto-plays).
  LiveChannel withMadeForKids() => LiveChannel(
    id: id,
    name: name,
    url: url,
    videoId: videoId,
    countryName: countryName,
    countryKey: countryKey,
    iso: iso,
    category: category,
    logo: logo,
    subscribers: subscribers,
    verified: verified,
    score: score,
    language: language,
    blockedIn: blockedIn,
    availableIn: availableIn,
    showIn: showIn,
    hideIn: hideIn,
    madeForKids: true,
  );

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

  static bool _bool(Object? v) {
    if (v is bool) return v;
    final t = '$v'.trim().toLowerCase();
    return t == 'true' || t == '1' || t == 'yes';
  }

  /// An entry the hub switched off (`enabled: false`, `active: false` or `off: true`).
  static bool isSwitchedOff(Map<String, dynamic> m) {
    bool no(Object? v) => v != null && !_bool(v);
    return no(m['enabled']) || no(m['active']) || _bool(m['off']);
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
    if (isSwitchedOff(m)) return null;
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
      madeForKids: _bool(m['made_for_kids'] ?? m['madeForKids']),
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

/// An entry of `live_now.json` that the app did not show, and why (for the check report and logs).
class LiveSkip {
  const LiveSkip(this.name, this.reason);
  final String name;
  final String reason;
}

/// The whole list, read from `live_now.json`.
class LiveSnapshot {
  const LiveSnapshot({
    required this.channels,
    required this.generatedAt,
    this.skipped = const <LiveSkip>[],
  });

  static const LiveSnapshot empty = LiveSnapshot(
    channels: [],
    generatedAt: null,
  );

  final List<LiveChannel> channels;
  final DateTime? generatedAt;

  /// Entries that were left out. Nothing is hidden silently any more.
  final List<LiveSkip> skipped;

  /// Reads both shapes: `{"countries":[{"country":..,"channels":[..]}]}` and `{"channels":[..]}`.
  /// Never throws: a broken entry is skipped, a broken file gives an empty list.
  static LiveSnapshot parse(Object? decoded) {
    final out = <LiveChannel>[];
    final skipped = <LiveSkip>[];
    final seen = <String>{};
    void add(Object? raw, String group) {
      if (raw is! Map) return;
      final m = Map<String, dynamic>.from(raw);
      final label = '${m['name'] ?? m['url'] ?? '?'}'.trim();
      final c = LiveChannel.fromJson(m, groupCountry: group);
      if (c == null) {
        skipped.add(
          LiveSkip(
            label,
            LiveChannel.isSwitchedOff(m)
                ? 'switched off in the file (enabled/active false)'
                : 'no YouTube video id (only a channel or handle link)',
          ),
        );
      } else if (seen.add(c.id)) {
        out.add(c);
      } else {
        skipped.add(LiveSkip(label, 'same video appears twice'));
      }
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
    return LiveSnapshot(channels: out, generatedAt: when, skipped: skipped);
  }
}
