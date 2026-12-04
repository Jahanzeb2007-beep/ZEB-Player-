// ignore_for_file: avoid_print, avoid_relative_lib_imports
//
// Checks assets/streaming/channels.json the way the app will read it, then (with internet)
// asks every channel's stream and proof page whether they answer right now.
//   ERROR   = a channel marked licensed:true that the app would HIDE (fix the entry), duplicate ids
//   WARNING = a stream or proof page that did not answer (the app hides a dead stream by itself)
// Run:  dart run tool/streaming_channels_check.dart      Exit code 1 only when there is an ERROR.
import 'dart:convert';
import 'dart:io';

import '../lib/features/streaming/channel_rules.dart';
import '../lib/features/streaming/link_repair.dart';
import '../lib/features/streaming/stream_prober.dart';

Future<String> proofStatus(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 12));
    req.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0 (compatible; ZEBPlayerCheck/1.0)');
    final res = await req.close().timeout(const Duration(seconds: 12));
    await res.drain<void>();
    final code = res.statusCode;
    return (code >= 200 && code < 400) ? 'ok ($code)' : 'HTTP $code';
  } on Object catch (e) {
    return 'no answer';
  } finally {
    client.close(force: true);
  }
}

Future<void> main() async {
  final file = File('assets/streaming/channels.json');
  if (!file.existsSync()) {
    print('## Channel list check\n\n**ERROR**: assets/streaming/channels.json not found');
    exit(1);
  }
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final channels = (json['channels'] as List).cast<Map<String, dynamic>>();

  var errors = 0, warnings = 0, shown = 0;
  final seen = <String>{};
  final lines = <String>[];
  for (final m in channels) {
    final id = '${m['id']}';
    final name = '${m['name']}';
    final country = '${m['countryName'] ?? m['country']} (${m['country']})';
    final problem = ChannelRules.problem(m);
    var rule = 'shown';
    if (!seen.add(id)) {
      rule = '**ERROR** duplicate id';
      errors++;
    } else if (problem != null) {
      if (m['licensed'] == true) {
        rule = '**ERROR** hidden: $problem';
        errors++;
      } else {
        rule = 'hidden (not licensed)';
      }
    } else {
      shown++;
    }

    final note = m['runnerNote'] as String?;
    var stream = '-', proof = '-';
    if (problem == null) {
      final r = LinkRepair.repair('${m['url']}');
      if (r.ok) {
        final p = await StreamProber.probe(r.source!, timeout: const Duration(seconds: 10));
        if (p.usable) {
          stream = 'ok (${p.kind.name}${p.hls?.isLive == true ? ', live' : ''})';
        } else {
          final why = p.notVideo ? 'not a video' : p.error.name;
          if (note != null) {
            stream = 'NOTE: $why (checked from a US server: $note)';
          } else {
            stream = 'WARNING: $why';
            warnings++;
          }
        }
      } else {
        stream = '**ERROR** link cannot be repaired';
        errors++;
      }
      proof = await proofStatus('${m['proof']}');
      if (!proof.startsWith('ok')) {
        if (note != null) {
          proof = 'NOTE: $proof (checked from a US server: $note)';
        } else {
          proof = 'WARNING: $proof';
          warnings++;
        }
      }
    }
    lines.add('| ${name.replaceAll('|', '/')} | $country | $rule | $stream | $proof |');
  }

  final verdict = errors > 0 ? '$errors ERROR(S)' : (warnings > 0 ? 'OK, $warnings warning(s)' : 'ALL OK');
  print('## Channel list check: $verdict');
  print('');
  print('${channels.length} channels in the file, $shown meet the rules (licensed, proof page, own country, safe link).');
  print('Dead streams are hidden by the app at run time; this table shows which ones, right now.');
  print('');
  print('| Channel | Country | Rules | Stream answers? | Proof page answers? |');
  print('|---|---|---|---|---|');
  lines.forEach(print);
  exit(errors > 0 ? 1 : 0);
}
