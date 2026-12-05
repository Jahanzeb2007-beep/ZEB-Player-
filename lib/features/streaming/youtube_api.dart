import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// What the official YouTube Data API v3 (`videos.list`) says about one video.
class YoutubeVideoInfo {
  const YoutubeVideoInfo({
    required this.id,
    required this.title,
    required this.embeddable,
    required this.privacyStatus,
    required this.madeForKids,
    required this.liveState,
    required this.blockedIn,
    required this.allowedIn,
    required this.viewers,
  });

  final String id;
  final String title;

  /// `status.embeddable`. false means YouTube will refuse to play it inside the app.
  final bool embeddable;

  /// `public`, `unlisted` or `private`.
  final String privacyStatus;

  /// `status.madeForKids` (the owner's or YouTube's own decision).
  final bool madeForKids;

  /// `snippet.liveBroadcastContent`: `live`, `upcoming` or `none`.
  final String liveState;

  /// `contentDetails.regionRestriction` (upper-case country codes).
  final Set<String> blockedIn;
  final Set<String> allowedIn;

  /// `liveStreamingDetails.concurrentViewers`, 0 when unknown.
  final int viewers;

  bool get isLive => liveState == 'live';

  bool visibleIn(String? country) {
    final cc = (country ?? '').toUpperCase();
    if (cc.isEmpty) return true;
    if (blockedIn.contains(cc)) return false;
    if (allowedIn.isNotEmpty && !allowedIn.contains(cc)) return false;
    return true;
  }

  static Set<String> _set(Object? v) => v is List
      ? v.map((e) => '$e'.trim().toUpperCase()).where((e) => e.isNotEmpty).toSet()
      : const <String>{};

  /// Reads one `items[]` entry of the API answer. null when it has no id.
  static YoutubeVideoInfo? fromItem(Object? raw) {
    if (raw is! Map) return null;
    final id = '${raw['id'] ?? ''}';
    if (id.isEmpty) return null;
    final snippet = raw['snippet'] is Map ? raw['snippet'] as Map : const {};
    final status = raw['status'] is Map ? raw['status'] as Map : const {};
    final content = raw['contentDetails'] is Map
        ? raw['contentDetails'] as Map
        : const {};
    final region = content['regionRestriction'] is Map
        ? content['regionRestriction'] as Map
        : const {};
    final live = raw['liveStreamingDetails'] is Map
        ? raw['liveStreamingDetails'] as Map
        : const {};
    return YoutubeVideoInfo(
      id: id,
      title: '${snippet['title'] ?? ''}',
      // When the field is missing we do not claim the video is blocked.
      embeddable: status['embeddable'] != false,
      privacyStatus: '${status['privacyStatus'] ?? 'public'}',
      madeForKids: status['madeForKids'] == true,
      liveState: '${snippet['liveBroadcastContent'] ?? 'none'}',
      blockedIn: _set(region['blocked']),
      allowedIn: _set(region['allowed']),
      viewers: int.tryParse('${live['concurrentViewers'] ?? ''}') ?? 0,
    );
  }
}

/// Talks to the real YouTube Data API v3. The key is NOT in the source code: it is given at build
/// time with `--dart-define=ZEB_YT_API_KEY=...` (see docs/YOUTUBE_API.md). With no key every call
/// quietly returns null and the app works as before.
///
/// Cost: `videos.list` is 1 quota unit for up to 50 ids, so even a long channel list is cheap.
class YoutubeApi {
  YoutubeApi._();
  static final YoutubeApi instance = YoutubeApi._();

  static const String _key = String.fromEnvironment('ZEB_YT_API_KEY');
  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _keep = Duration(minutes: 10);

  bool get isConfigured => _key.isNotEmpty;

  final Map<String, ({YoutubeVideoInfo? info, DateTime at})> _memo = {};

  /// Info for [ids]. An id that YouTube did not return (deleted or private) is absent from the
  /// map. Returns null when the API could not be asked at all (no key, no internet, quota used up).
  Future<Map<String, YoutubeVideoInfo>?> videos(List<String> ids) async {
    if (!isConfigured || ids.isEmpty) return null;
    final now = DateTime.now();
    final out = <String, YoutubeVideoInfo>{};
    final todo = <String>[];
    for (final id in ids.toSet()) {
      final m = _memo[id];
      if (m != null && now.difference(m.at) < _keep) {
        final info = m.info;
        if (info != null) out[id] = info;
      } else {
        todo.add(id);
      }
    }
    for (var i = 0; i < todo.length; i += 50) {
      final batch = todo.sublist(i, i + 50 > todo.length ? todo.length : i + 50);
      final got = await _fetch(batch);
      if (got == null) return null; // be honest: we do not know, so nobody gets filtered
      for (final id in batch) {
        _memo[id] = (info: got[id], at: now);
        final info = got[id];
        if (info != null) out[id] = info;
      }
    }
    return out;
  }

  Future<YoutubeVideoInfo?> video(String id) async {
    final m = await videos([id]);
    return m?[id];
  }

  Future<Map<String, YoutubeVideoInfo>?> _fetch(List<String> batch) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..autoUncompress = true;
    try {
      final uri = Uri.https('www.googleapis.com', '/youtube/v3/videos', {
        'part': 'snippet,status,contentDetails,liveStreamingDetails',
        'id': batch.join(','),
        'maxResults': '50',
        'key': _key,
      });
      final req = await client.getUrl(uri).timeout(_timeout);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final resp = await req.close().timeout(_timeout);
      if (resp.statusCode != 200) {
        await resp.drain<void>();
        return null;
      }
      final body = await resp.transform(utf8.decoder).join().timeout(_timeout);
      final decoded = jsonDecode(body);
      final items = decoded is Map ? decoded['items'] : null;
      if (items is! List) return null;
      final out = <String, YoutubeVideoInfo>{};
      for (final raw in items) {
        final info = YoutubeVideoInfo.fromItem(raw);
        if (info != null) out[info.id] = info;
      }
      return out;
    } on Object catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
