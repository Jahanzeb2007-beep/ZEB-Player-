import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'channel_rules.dart';
import 'link_repair.dart';
import 'stream_prober.dart';
import 'stream_security.dart';

class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.country,
    required this.countryName,
    required this.url,
    this.category = '',
    this.proof,
    this.raw = const <String, dynamic>{},
  });
  final String id, name, country, countryName, url, category;

  /// The entry exactly as it is in the list file: the compliance gate is run on it again on every re-check.
  final Map<String, dynamic> raw;

  /// Page where the broadcaster itself publishes this stream (kept for the owner's records).
  final String? proof;

  factory Channel.fromJson(Map<String, dynamic> j) => Channel(
    id: '${j['id']}',
    name: '${j['name']}',
    country: '${j['country']}',
    countryName: '${j['countryName'] ?? j['country']}',
    url: '${j['url']}',
    category: '${j['category'] ?? ''}',
    proof: j['proof'] as String?,
    raw: j,
  );
}

/// The bundled channel list. A channel is shown ONLY if it meets [ChannelRules] (licensed,
/// proof page, its own country, safe link) AND it answers right now.
class ChannelCatalog {
  ChannelCatalog._();

  static const assetPath = 'assets/streaming/channels.json';

  /// Filled by the WORLD CHANNELS workflow (tool/streaming_world.py). Same format and the
  /// very same rules as [assetPath]; it only ever holds channels that already passed every check.
  static const worldAssetPath = 'assets/streaming/world_channels.json';

  /// Channels shown by the app. Sources, newest first:
  ///  1. the list the app downloaded by itself ([RemoteChannelList], refreshed while the app is used),
  ///  2. the list bundled in the APK (only if nothing was ever downloaded; a downloaded list REPLACES
  ///     the bundled world list, so a channel that was taken down is not brought back by an old APK).
  /// [assetPath] (the small hand-checked list) is always read. Every entry, from every source, must
  /// pass [ChannelRules.isShowable] (licence + public + legal gate, strict security) before it is shown.
  static Future<List<Channel>> loadLicensed() async {
    final out = <Channel>[];
    final seen = <String>{};

    void addFrom(String raw) {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      for (final m in (j['channels'] as List).cast<Map<String, dynamic>>()) {
        if (!ChannelRules.isShowable(m))
          continue; // licensed + proof + own country + safe link
        final c = Channel.fromJson(m);
        if (seen.add(c.id)) out.add(c);
      }
    }

    var haveDownloaded = false;
    try {
      final cached = await RemoteChannelList.readCached();
      if (cached != null) {
        addFrom(cached);
        haveDownloaded = true;
      }
    } on Object catch (_) {
      // a broken downloaded file must never hide the bundled lists
    }
    for (final path in [assetPath, if (!haveDownloaded) worldAssetPath]) {
      try {
        addFrom(await rootBundle.loadString(path));
      } on Object catch (_) {
        // a missing or broken list file must never hide the other one
      }
    }
    return out;
  }
}

/// The channel list the WORLD CHANNELS workflow publishes (assets/streaming/world_channels.json in the
/// repository). The app downloads it by itself, so new or removed channels reach people WITHOUT a new APK.
///
/// Safety: the download is only ever used as DATA. It is checked as JSON, kept in the app's private
/// folder, and every entry still has to pass the same compliance + security gate as a bundled channel
/// ([ChannelRules.isShowable]) and the 30-second live re-check. A broken, empty or unreachable download
/// changes nothing (the last good copy, or the bundled list, stays in use).
class RemoteChannelList {
  RemoteChannelList._();

  /// https raw link of world_channels.json in the repository (branch main). Empty = downloading is off.
  static const url =
      'https://raw.githubusercontent.com/Jahanzeb2007-beep/ZEB-Player-/main/assets/streaming/world_channels.json';

  static const refreshEvery = Duration(minutes: 30);
  static const maxBytes = 2 * 1024 * 1024;
  static const _prefKey = 'streaming.downloaded_world_channels';

  /// The last good downloaded list, or null. (Kept in the app's private settings, never as a loose file.)
  static Future<String?> readCached() async {
    try {
      return (await SharedPreferences.getInstance()).getString(_prefKey);
    } on Object catch (_) {
      return null;
    }
  }

  /// A downloaded body is accepted only if it is a JSON object with a "channels" list.
  static bool looksValid(String body) {
    try {
      final j = jsonDecode(body);
      return j is Map<String, dynamic> && j['channels'] is List;
    } on Object catch (_) {
      return false;
    }
  }

  /// Downloads the list. Returns true only when a NEW, valid list was saved (so the screen reloads).
  static Future<bool> refresh({
    String? from,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final link = from ?? url;
    if (link.isEmpty) return false;
    final uri = Uri.tryParse(link);
    if (uri == null || !StreamSecurity.vetUri(uri, strict: true).allowed)
      return false;
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client.getUrl(uri).timeout(timeout);
      req.followRedirects = false;
      req.headers.set(HttpHeaders.userAgentHeader, 'ZEBPlayer/1.0 (Android)');
      final res = await req.close().timeout(timeout);
      if (res.statusCode != 200) {
        await res.drain<void>();
        return false;
      }
      final bytes = <int>[];
      await for (final chunk in res.timeout(timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > maxBytes) return false; // far too big: not our list
      }
      final body = utf8.decode(bytes);
      if (!looksValid(body)) return false;
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_prefKey) == body) return false; // nothing new
      await prefs.setString(_prefKey, body);
      return true;
    } on Object catch (_) {
      return false; // offline / slow / blocked: keep what we have
    } finally {
      client.close(force: true);
    }
  }
}

/// Hides channels whose stream does not work right now.
class ChannelHealth {
  ChannelHealth._();

  static final Map<String, ({bool ok, DateTime at})> _memo = {};
  static const _ttl = Duration(minutes: 30);

  /// Checks [all] a few at a time. [onAlive] is called as soon as a channel is confirmed.
  static Future<List<Channel>> alive(
    List<Channel> all, {
    void Function(Channel)? onAlive,
    int concurrency = 4,
  }) async {
    final alive = <Channel>[];
    var next = 0;
    Future<void> worker() async {
      while (true) {
        final i = next++;
        if (i >= all.length) return;
        final c = all[i];
        if (await _check(c)) {
          alive.add(c);
          onAlive?.call(c);
        }
      }
    }

    await Future.wait(List.generate(concurrency, (_) => worker()));
    return alive;
  }

  /// The FULL re-check, run by the channel watcher every 30 seconds (ignores the 30-minute memory).
  /// A channel stays in the list only if ALL of these still hold:
  ///  1. the compliance gate: licence + public + legal are all clear,
  ///  2. the security gate accepts the stream link,
  ///  3. the broadcaster's proof page is still there (a 404 / 410 / no such site means: hide),
  ///  4. the stream really answers as a video or playlist right now.
  static Future<bool> checkNow(Channel c) async {
    if (!ChannelRules.isShowable(c.raw))
      return false; // an entry without its raw data cannot prove anything: hidden
    if (!StreamSecurity.vetUrl(c.url, strict: true).allowed) return false;
    final proof = c.proof;
    if (proof != null && !await ProofPage.stillThere(proof)) return false;
    _memo.remove(c.id);
    return _check(c);
  }

  static Future<bool> _check(Channel c) async {
    final memo = _memo[c.id];
    if (memo != null && DateTime.now().difference(memo.at) < _ttl)
      return memo.ok;
    var ok = false;
    final r = LinkRepair.repair(c.url);
    if (r.ok) {
      final p = await StreamProber.probe(
        r.source!,
        timeout: const Duration(seconds: 6),
      );
      ok = p.usable;
    }
    _memo[c.id] = (ok: ok, at: DateTime.now());
    return ok;
  }
}

/// Is the broadcaster's own page (the proof that the stream is official and free) still there?
/// Only a clear "gone" counts against the channel (404, 410, the site does not exist); a site that
/// merely refuses robots (403, 429, 5xx) or is slow does not hide the channel, because that says
/// nothing about the licence.
class ProofPage {
  ProofPage._();

  static Future<bool> stillThere(
    String url, {
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !StreamSecurity.vetUri(uri, strict: true).allowed)
      return false;
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client.getUrl(uri).timeout(timeout);
      req.followRedirects =
          false; // a redirect still means the page exists; never follow it anywhere
      req.headers.set(HttpHeaders.userAgentHeader, 'ZEBPlayer/1.0 (Android)');
      final res = await req.close().timeout(timeout);
      await res.drain<void>();
      return res.statusCode != 404 && res.statusCode != 410;
    } on SocketException {
      return false; // no such site
    } on Object catch (_) {
      return true; // timeout / TLS hiccup: unknown, not proof of a problem
    } finally {
      client.close(force: true);
    }
  }
}
