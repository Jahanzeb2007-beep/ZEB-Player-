// ZEB live-channels check: downloads the REAL live_now.json (and the hub's master list and
// status), runs it through the SAME code the app uses, and reports in plain words what works.
// Used by tool/live_check/live_network_check_test.dart (the workflow "ZEB Player - LIVE CHANNELS CHECK").
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' show Icons;
import 'package:zeb_player/features/live/live_channel.dart';
import 'package:zeb_player/features/live/live_geo.dart';

enum CheckState { ok, warn, fail }

class LiveCheck {
  const LiveCheck(this.state, this.name, this.detail);
  final CheckState state;
  final String name;
  final String detail;
}

class LiveCheckResult {
  LiveCheckResult(this.checks, this.markdown);
  final List<LiveCheck> checks;
  final String markdown;

  bool get ok => checks.every((c) => c.state != CheckState.fail);
  int count(CheckState s) => checks.where((c) => c.state == s).length;
}

class _Http {
  const _Http(this.status, this.body, this.error, this.ms);
  final int status;
  final String body;
  final String? error;
  final int ms;
  bool get ok => status == 200 && error == null;
}

Future<_Http> _get(String url, {Duration timeout = const Duration(seconds: 25)}) async {
  final sw = Stopwatch()..start();
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final req = await client.getUrl(Uri.parse(url)).timeout(timeout);
    final res = await req.close().timeout(timeout);
    final body = await res.transform(utf8.decoder).join().timeout(timeout);
    return _Http(res.statusCode, body, null, sw.elapsedMilliseconds);
  } on Object catch (e) {
    return _Http(0, '', '$e', sw.elapsedMilliseconds);
  } finally {
    client.close(force: true);
  }
}

Future<bool> _imageOk(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 10));
    final res = await req.close().timeout(const Duration(seconds: 10));
    await res.drain<void>();
    final type = res.headers.contentType?.mimeType ?? '';
    return res.statusCode == 200 && type.startsWith('image/');
  } on Object catch (_) {
    return false;
  } finally {
    client.close(force: true);
  }
}

/// 'ok' (can be embedded), 'noembed' (owner switched embedding off), 'gone' (removed/private),
/// or 'unknown' (YouTube did not give a clear answer, e.g. rate limit). Uses YouTube's public
/// oEmbed endpoint, so no API key is needed. 401 normally means "embedding not allowed".
Future<String> _embedState(String videoId) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final uri = Uri.https('www.youtube.com', '/oembed', {
      'url': 'https://www.youtube.com/watch?v=$videoId',
      'format': 'json',
    });
    final req = await client.getUrl(uri).timeout(const Duration(seconds: 12));
    final res = await req.close().timeout(const Duration(seconds: 12));
    await res.drain<void>();
    return switch (res.statusCode) {
      200 => 'ok',
      401 || 403 => 'noembed',
      404 => 'gone',
      _ => 'unknown',
    };
  } on Object catch (_) {
    return 'unknown';
  } finally {
    client.close(force: true);
  }
}

String _flag(String iso) => iso.isEmpty ? '\u{1F310}' : LiveGeo.flagEmoji(iso);
String _cell(String s) => s.replaceAll('|', '/').replaceAll('\n', ' ');
String _list(Iterable<String> items, {int max = 12}) {
  final l = items.toList();
  if (l.isEmpty) return '';
  final shown = l.take(max).join(', ');
  return l.length > max ? '$shown, +${l.length - max} more' : shown;
}

/// Runs every check. Never throws: a problem becomes a failed or warning check.
Future<LiveCheckResult> runLiveCheck({
  required String liveUrl,
  String? masterUrl,
  String? statusUrl,
  int maxAgeMinutes = 120,
  int thumbSample = 20,
  int embedSample = 30,
}) async {
  final checks = <LiveCheck>[];
  void add(CheckState s, String name, String detail) => checks.add(LiveCheck(s, name, detail));

  const tail = 'live_now.json';
  final base = liveUrl.endsWith(tail) ? liveUrl.substring(0, liveUrl.length - tail.length) : null;
  masterUrl ??= base == null ? null : '${base}master_channels.json';
  statusUrl ??= base == null ? null : '${base}status.json';

  final extra = StringBuffer();
  LiveSnapshot snap = LiveSnapshot.empty;
  int rawCount = 0;
  var parsed = false;
  final rawCountryNames = <String>[];

  // ---- 1) download live_now.json
  final live = await _get(liveUrl);
  if (!live.ok) {
    add(CheckState.fail, 'Download live_now.json', live.error != null ? 'Could not connect: ${live.error}' : 'HTTP ${live.status} (the link is wrong, or the repo is private)');
  } else {
    add(CheckState.ok, 'Download live_now.json', 'HTTP 200, ${(live.body.length / 1024).toStringAsFixed(1)} KB in ${live.ms} ms');
    Object? decoded;
    try {
      decoded = jsonDecode(live.body);
      add(CheckState.ok, 'File is valid JSON', 'Read without errors');
    } on Object catch (e) {
      add(CheckState.fail, 'File is valid JSON', 'Broken JSON: $e');
    }
    if (decoded != null) {
      final map = decoded is Map ? decoded : <dynamic, dynamic>{};
      final countries = map['countries'];
      final flat = map['channels'];
      if (countries is! List && flat is! List) {
        add(CheckState.fail, 'File shape', 'Neither "countries" nor "channels" list found');
      } else {
        add(CheckState.ok, 'File shape', countries is List ? '"countries" list with ${countries.length} group(s)' : '"channels" list');
        if (countries is List) {
          for (final g in countries) {
            if (g is Map) {
              rawCountryNames.add('${g['country'] ?? ''}');
              final l = g['channels'];
              if (l is List) rawCount += l.length;
            }
          }
        }
        if (flat is List) rawCount += flat.length;
      }

      // freshness: is the 30-minute robot alive?
      final gen = DateTime.tryParse('${map['generated_at'] ?? ''}');
      if (gen == null) {
        add(CheckState.warn, 'Robot is alive', 'No generated_at time in the file');
      } else {
        final age = DateTime.now().toUtc().difference(gen.toUtc()).inMinutes;
        // GitHub does not promise to start scheduled workflows on time (gaps of several hours
        // happen), so a late file is only a warning. It fails only when the robot has been
        // silent for a long time (12 hours).
        const failAfterMinutes = 720;
        final state = age <= maxAgeMinutes
            ? CheckState.ok
            : (age <= failAfterMinutes ? CheckState.warn : CheckState.fail);
        add(state, 'Robot is alive',
            'File was written $age min ago (normal limit $maxAgeMinutes min)${age <= maxAgeMinutes ? '' : ' - GitHub ran the hub schedule late, or the workflow in the hub repo has stopped or is failing'}');
      }

      // the app's own parser
      try {
        snap = LiveSnapshot.parse(decoded);
        parsed = true;
        final dropped = rawCount - snap.channels.length;
        if (dropped > 0) {
          add(CheckState.warn, 'App reads every entry', '${snap.channels.length} of $rawCount entries are playable; $dropped skipped (no YouTube video id, or the same video twice)');
        } else {
          add(CheckState.ok, 'App reads every entry', 'All $rawCount entries were understood');
        }
        if (snap.skipped.isNotEmpty) {
          add(CheckState.warn, 'Skipped entries (not shown to people)',
              _list(snap.skipped.map((e) => '${e.name} (${e.reason})'), max: 8));
        }
      } on Object catch (e) {
        add(CheckState.fail, 'App reads every entry', 'The app code crashed on this file: $e');
      }

      final declared = map['total_channels'];
      if (declared is num && declared.toInt() != rawCount) {
        add(CheckState.warn, 'Count matches', 'File says total_channels=${declared.toInt()} but contains $rawCount');
      }
    }
  }

  // ---- 2) what the app would show
  final channels = snap.channels;
  final countryKeys = channels.map((c) => c.countryKey).toSet();
  final categoryKeys = channels.map((c) => c.categoryKey).toSet();
  if (live.ok && parsed) {
    if (channels.isEmpty) {
      add(CheckState.warn, 'Live channels to show', 'ZERO channels are live right now. The download and the app code work, but nothing is live (the app will show "Nothing is live right now")');
    } else {
      add(CheckState.ok, 'Live channels to show', '${channels.length} live channel(s) in ${countryKeys.length} countr${countryKeys.length == 1 ? 'y' : 'ies'} and ${categoryKeys.length} categor${categoryKeys.length == 1 ? 'y' : 'ies'}');
    }
    if (rawCountryNames.isNotEmpty) {
      final distinctRaw = rawCountryNames.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();
      final merged = rawCountryNames.map((e) => LiveGeo.norm(e)).where((e) => e.isNotEmpty).toSet();
      add(CheckState.ok, 'Spelling is merged', '${distinctRaw.length} country spelling(s) in the file became ${merged.length} country group(s) in the app');
    }
    final unknownCountries = {for (final c in channels.where((c) => c.iso.isEmpty)) c.countryName};
    if (unknownCountries.isNotEmpty) {
      add(CheckState.warn, 'Country flags', 'No flag for: ${_list(unknownCountries)} (shown with a globe). Fix the spelling in master_channels.json if it is a real country');
    } else if (channels.isNotEmpty) {
      add(CheckState.ok, 'Country flags', 'Every country has its flag');
    }
  }

  // ---- 2b) kids channels
  if (live.ok && parsed && channels.isNotEmpty) {
    final kids = channels.where((c) => c.treatAsKids).toList();
    final flagged = kids.where((c) => c.madeForKids).length;
    add(CheckState.ok, 'Kids channels',
        '${kids.length} kids channel(s) among ${channels.length} ($flagged marked made_for_kids in the file). Kids channels do not auto-play.');
    final unflagged = kids.where((c) => !c.madeForKids).map((c) => c.name).toList();
    if (unflagged.isNotEmpty) {
      add(CheckState.warn, 'Kids flag in file',
          'In the Kids category but without made_for_kids:true: ${_list(unflagged)}. The app still treats them as kids (no auto-play); let the hub robot write the flag.');
    }
  }

  // ---- 2c) can YouTube embed every live video? (oEmbed, no API key)
  if (embedSample > 0 && channels.isNotEmpty) {
    final pick = channels.take(embedSample).toList();
    final states = await Future.wait(pick.map((c) => _embedState(c.videoId)));
    final noEmbed = <String>[for (var i = 0; i < pick.length; i++) if (states[i] == 'noembed') pick[i].name];
    final gone = <String>[for (var i = 0; i < pick.length; i++) if (states[i] == 'gone') pick[i].name];
    final unknown = states.where((e) => e == 'unknown').length;
    if (noEmbed.isEmpty && gone.isEmpty) {
      add(CheckState.ok, 'YouTube embedding',
          '${pick.length - unknown} of ${pick.length} checked videos can be embedded${unknown > 0 ? ' ($unknown gave no clear answer)' : ''}');
    } else {
      add(CheckState.warn, 'YouTube embedding',
          '${noEmbed.length} embedding switched off${noEmbed.isEmpty ? '' : ': ${_list(noEmbed, max: 6)}'}; ${gone.length} removed or private${gone.isEmpty ? '' : ': ${_list(gone, max: 6)}'}. People would see the error screen on these');
    }
  }

  // ---- 3) thumbnails
  if (thumbSample > 0 && channels.isNotEmpty) {
    final step = channels.length <= thumbSample ? 1 : channels.length / thumbSample;
    final picked = <LiveChannel>[
      for (var i = 0; i < (channels.length <= thumbSample ? channels.length : thumbSample); i++) channels[(i * step).floor()],
    ];
    final results = await Future.wait(picked.map((c) async => (await _imageOk(c.thumbnail)) || (await _imageOk(c.thumbnailFallback))));
    final bad = <String>[for (var i = 0; i < picked.length; i++) if (!results[i]) picked[i].name];
    add(bad.isEmpty ? CheckState.ok : CheckState.warn, 'Preview pictures', bad.isEmpty ? 'All ${picked.length} checked pictures load' : '${bad.length} of ${picked.length} pictures did not load (${_list(bad, max: 6)}); the card shows a coloured fallback instead');
  }

  // ---- 4) master list (your full list)
  var masterTotal = 0;
  if (masterUrl != null) {
    final m = await _get(masterUrl);
    if (!m.ok) {
      add(CheckState.warn, 'Master list', 'Could not read master_channels.json (HTTP ${m.status}${m.error != null ? ', ${m.error}' : ''}). Spelling of your master list was not checked');
    } else {
      try {
        final decoded = jsonDecode(m.body);
        final list = decoded is Map ? decoded['channels'] : null;
        if (list is! List) {
          add(CheckState.fail, 'Master list', 'master_channels.json has no "channels" list');
        } else {
          masterTotal = list.length;
          final badCountry = <String>{};
          final custom = <String>{};
          final noName = <String>[];
          final seen = <String>{};
          final dup = <String>[];
          for (final e in list) {
            if (e is! Map) continue;
            final name = '${e['name'] ?? ''}'.trim();
            final url = '${e['url'] ?? ''}'.trim();
            if (name.isEmpty || url.isEmpty) noName.add(name.isEmpty ? '(no name)' : name);
            if (url.isNotEmpty && !seen.add(url.toLowerCase())) dup.add(name.isEmpty ? url : name);
            final cRaw = '${e['country'] ?? ''}'.trim();
            if (cRaw.isEmpty || LiveGeo.country(cRaw) == null) badCountry.add(cRaw.isEmpty ? '(empty)' : cRaw);
            final catRaw = '${e['category'] ?? ''}';
            final cat = LiveGeo.category(catRaw);
            if (cat.icon == Icons.live_tv && cat.key != 'general') custom.add(cat.name);
          }
          add(CheckState.ok, 'Master list', '$masterTotal channels in your master list');
          if (noName.isNotEmpty) add(CheckState.warn, 'Master: name and url', '${noName.length} entr${noName.length == 1 ? 'y' : 'ies'} without name or url: ${_list(noName)}');
          if (dup.isNotEmpty) add(CheckState.warn, 'Master: duplicates', 'Same link twice: ${_list(dup)}');
          add(badCountry.isEmpty ? CheckState.ok : CheckState.warn, 'Master: countries',
              badCountry.isEmpty ? 'Every country name is understood' : 'Not a known country (these get a globe, no flag): ${_list(badCountry)}');
          add(CheckState.ok, 'Master: categories', custom.isEmpty ? 'Every category is a standard one' : 'Your own categories (shown with their own name and a TV icon): ${_list(custom)}');
          if (masterTotal > 0 && live.ok) {
            extra.writeln('\n**Live now:** ${channels.length} of $masterTotal master channels are live (the other ${masterTotal - channels.length} are offline, not embeddable, or filtered out by the robot).');
          }
        }
      } on Object catch (e) {
        add(CheckState.fail, 'Master list', 'master_channels.json is not valid JSON: $e');
      }
    }
  }

  // ---- 5) robot's last run
  if (statusUrl != null) {
    final st = await _get(statusUrl);
    if (!st.ok) {
      add(CheckState.warn, 'Robot status', 'Could not read status.json (HTTP ${st.status})');
    } else {
      try {
        final s = jsonDecode(st.body);
        if (s is Map) {
          final stale = s['stale'] == true;
          add(stale ? CheckState.warn : CheckState.ok, 'Robot status',
              'master ${s['master_total'] ?? s['scanned'] ?? '?'}, live found ${s['live_found'] ?? '?'}, published ${s['published'] ?? '?'}, took ${s['seconds'] ?? '?'} s${stale ? ' - STALE: it kept the previous file' : ''}');
          final notes = s['notes'];
          if (notes is List && notes.isNotEmpty) extra.writeln('\n**Robot notes:** ${_list(notes.map((e) => '$e'), max: 8)}');
          final rej = s['rejected'];
          if (rej is List && rej.isNotEmpty) {
            extra.writeln('\n### Why some channels are not live (robot\'s last run)\n');
            for (final r in rej.take(25)) {
              if (r is Map) {
                final who = '${r['name'] ?? r['url'] ?? r['id'] ?? ''}';
                final why = '${r['reason'] ?? r['why'] ?? r['verdict'] ?? r}';
                extra.writeln('- ${_cell(who)}: ${_cell(why)}');
              } else {
                extra.writeln('- ${_cell('$r')}');
              }
            }
          }
        }
      } on Object catch (e) {
        add(CheckState.warn, 'Robot status', 'status.json could not be read: $e');
      }
    }
  }

  // ---- report
  final fails = checks.where((c) => c.state == CheckState.fail).length;
  final warns = checks.where((c) => c.state == CheckState.warn).length;
  final md = StringBuffer()
    ..writeln('# ZEB Live Channels - check report\n')
    ..writeln(fails == 0
        ? (channels.isEmpty ? '## OK - the pipeline works, but nothing is live right now\n' : '## OK - the app can fetch and show the live channels\n')
        : '## FAIL - $fails problem(s) found\n')
    ..writeln('Source: `$liveUrl`\n')
    ..writeln('| | Check | Result |')
    ..writeln('|---|---|---|');
  for (final c in checks) {
    final icon = switch (c.state) { CheckState.ok => 'OK', CheckState.warn => 'WARN', CheckState.fail => 'FAIL' };
    md.writeln('| $icon | ${_cell(c.name)} | ${_cell(c.detail)} |');
  }
  md.writeln('\n$fails failed, $warns warning(s), ${checks.length - fails - warns} ok.');
  if (channels.isNotEmpty) {
    md.writeln('\n### What the app shows (${channels.length})\n');
    md.writeln('| Country | Category | Channel |');
    md.writeln('|---|---|---|');
    for (final c in channels.take(80)) {
      md.writeln('| ${_flag(c.iso)} ${_cell(c.countryName)} | ${_cell(c.category.name)} | ${_cell(c.name)} |');
    }
    if (channels.length > 80) md.writeln('\n...and ${channels.length - 80} more.');
  }
  md.write(extra);
  return LiveCheckResult(checks, md.toString());
}
