import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'channel_rules.dart';
import 'link_repair.dart';
import 'stream_prober.dart';

class Channel {
  const Channel({required this.id, required this.name, required this.country, required this.countryName, required this.url, this.category = '', this.proof});
  final String id, name, country, countryName, url, category;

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

  static Future<List<Channel>> loadLicensed() async {
    final out = <Channel>[];
    final seen = <String>{};
    for (final path in const [assetPath, worldAssetPath]) {
      try {
        final raw = await rootBundle.loadString(path);
        final j = jsonDecode(raw) as Map<String, dynamic>;
        for (final m in (j['channels'] as List).cast<Map<String, dynamic>>()) {
          if (!ChannelRules.isShowable(m)) continue; // licensed + proof + own country + safe link
          final c = Channel.fromJson(m);
          if (seen.add(c.id)) out.add(c);
        }
      } catch (_) {
        // a missing or broken list file must never hide the other one
      }
    }
    return out;
  }
}

/// Hides channels whose stream does not work right now.
class ChannelHealth {
  ChannelHealth._();

  static final Map<String, ({bool ok, DateTime at})> _memo = {};
  static const _ttl = Duration(minutes: 30);

  /// Checks [all] a few at a time. [onAlive] is called as soon as a channel is confirmed.
  static Future<List<Channel>> alive(List<Channel> all, {void Function(Channel)? onAlive, int concurrency = 4}) async {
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

  static Future<bool> _check(Channel c) async {
    final memo = _memo[c.id];
    if (memo != null && DateTime.now().difference(memo.at) < _ttl) return memo.ok;
    var ok = false;
    final r = LinkRepair.repair(c.url);
    if (r.ok) {
      final p = await StreamProber.probe(r.source!, timeout: const Duration(seconds: 6));
      ok = p.usable;
    }
    _memo[c.id] = (ok: ok, at: DateTime.now());
    return ok;
  }
}
