import 'package:flutter/material.dart';

import '../../engines/player_engine.dart';
import '../player/player_screen.dart';
import 'buffer_policy.dart';
import 'link_repair.dart';
import 'link_safety.dart';
import 'm3u_parser.dart';
import 'playlist_screen.dart';
import 'stream_history.dart';
import 'stream_models.dart';
import 'stream_prober.dart';
import 'stream_registry.dart';
import 'stream_security.dart';
import 'streaming_strings.dart';
import 'vpn_detector.dart';
import 'youtube_embed_page.dart';

/// The one entry point for "open this link": repair -> safety -> check -> play.
/// Playback itself is the normal ZEB [PlayerScreen], so Chromecast, subtitles, gestures,
/// engine fallback and every other player feature work for streams too.
class StreamOpener {
  StreamOpener._();

  /// Returns null when something was opened, otherwise a message for the user.
  static Future<String?> openRaw(
    BuildContext context,
    String raw, {
    Map<String, String> extraHeaders = const {},
    void Function(String status)? onStatus,

    /// A channel name and picture address when the caller knows them (M3U lists).
    String? title,
    String? imageUrl,

    /// Kept for old callers. The built-in channel list is gone, so nothing passes true any more.
    bool fromCatalog = false,
  }) async {
    final s = StreamingStrings.of(context);
    final repaired = LinkRepair.repair(raw);
    if (!repaired.ok) {
      return switch (repaired.error!) {
        RepairError.empty => s.t('errEmpty'),
        RepairError.noLink || RepairError.badLink => s.t('errNoLink'),
      };
    }
    var source = repaired.source!;
    final String? givenName = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : null;
    if (givenName != null) source = source.copyWith(title: givenName);
    if (extraHeaders.isNotEmpty) {
      source = source.copyWith(headers: {...extraHeaders, ...source.headers});
    }

    final strict = await VpnDetector.isActive();
    if (!LinkSafety.check(source.uri, strict: strict).allowed)
      return s.t('errBlocked');
    // Security gate: https + real domain (catalogue), no programs/archives, no loopback, no @ tricks.
    if (!StreamSecurity.vetUri(source.uri, strict: fromCatalog).allowed)
      return s.t('errBlocked');

    if (source.kind == StreamKind.youtube) {
      if (source.youtubeId == null) return s.t('errYoutube');
      if (!context.mounted) return null;
      await StreamHistory.add(
        source.url,
        name: givenName,
        imageUrl: imageUrl,
        headers: source.headers,
      );
      if (!context.mounted) return null;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              YoutubeEmbedPage(videoId: source.youtubeId!, title: source.title),
        ),
      );
      return null;
    }

    onStatus?.call(s.t('checking'));
    final probe = await StreamProber.probe(source);
    if (!context.mounted) return null;
    if (!probe.reachable) return _probeMessage(s, probe.error);
    if (probe.notVideo) return s.t('errNotVideo');

    // A redirect may lead to a different server: check that one too.
    final landed = Uri.tryParse(probe.finalUrl);
    if (landed != null &&
        landed.host != source.uri.host &&
        !LinkSafety.check(landed, strict: strict).allowed) {
      return s.t('errBlocked');
    }
    if (landed != null &&
        !StreamSecurity.vetUri(landed, strict: fromCatalog).allowed)
      return s.t('errBlocked');

    // Playlists (HLS / DASH): every link inside must pass the gate, or the whole stream is refused.
    if (probe.kind == StreamKind.hls || probe.kind == StreamKind.dash) {
      final manifest = await StreamProber.fetchText(
        source.copyWith(url: probe.finalUrl),
      );
      if (!context.mounted) return null;
      if (manifest == null) return s.t('errOffline');
      if (!StreamSecurity.vetPlaylist(
        manifest,
        landed ?? source.uri,
        strict: fromCatalog,
      ).allowed)
        return s.t('errBlocked');
    }

    if (probe.isChannelPlaylist) {
      final text = await StreamProber.fetchText(
        source.copyWith(url: probe.finalUrl),
      );
      if (!context.mounted) return null;
      if (text == null) return s.t('errOffline');
      final entries = M3uParser.parse(text).where((e) {
        final u = Uri.tryParse(e.url.split('|').first);
        return u != null &&
            u.hasAuthority &&
            LinkSafety.check(u, strict: strict).allowed &&
            StreamSecurity.vetUri(u).allowed;
      }).toList();
      if (entries.isEmpty) return s.t('errNoLink');
      await StreamHistory.add(
        source.url,
        name: givenName,
        imageUrl: imageUrl,
        headers: source.headers,
      );
      if (!context.mounted) return null;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PlaylistScreen(title: source.title, entries: entries),
        ),
      );
      return null;
    }

    await StreamHistory.add(
        source.url,
        name: givenName,
        imageUrl: imageUrl,
        headers: source.headers,
      );
    if (!context.mounted) return null;
    await _play(context, source, probe);
    return null;
  }

  static Future<void> _play(
    BuildContext context,
    StreamSource source,
    ProbeResult probe,
  ) async {
    final live = source.isLiveTransport || (probe.hls?.isLive ?? false);
    final plan = BufferPolicy.forNetwork(
      kbps: probe.kbps,
      streamKbps: probe.hls?.maxKbps ?? 0,
      live: live,
    );
    StreamRegistry.register(source, plan: plan, probe: probe);
    final video = Video({'name': source.title, 'uri': source.url, 'path': ''});
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => PlayerScreen(video: video)));
  }

  static String _probeMessage(StreamingStrings s, ProbeError e) => switch (e) {
    ProbeError.timeout => s.t('errTimeout'),
    ProbeError.denied => s.t('errDenied'),
    ProbeError.gone => s.t('errGone'),
    ProbeError.server => s.t('errServer'),
    ProbeError.tls => s.t('errTls'),
    ProbeError.blocked => s.t('errBlocked'),
    _ => s.t('errOffline'),
  };
}
