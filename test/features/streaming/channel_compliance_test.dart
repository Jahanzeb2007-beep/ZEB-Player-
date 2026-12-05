import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/channel_compliance.dart';

/// The cases live in tool/compliance_samples.json, made by tool/streaming_compliance.py, so the
/// Python checks and the app judge the SAME channels the SAME way.
void main() {
  final Map<String, dynamic> samples =
      jsonDecode(File('tool/compliance_samples.json').readAsStringSync())
          as Map<String, dynamic>;
  final List<Map<String, dynamic>> cases = (samples['cases'] as List)
      .cast<Map<String, dynamic>>();

  test('there are real samples to judge', () {
    expect(cases.length > 20, isTrue);
  });

  for (final Map<String, dynamic> c in cases) {
    test('compliance: ${c['name']}', () {
      final Map<String, dynamic> channel = (c['channel'] as Map)
          .cast<String, dynamic>();
      final Set<String> got = ChannelCompliance.issues(
        channel,
      ).map((ComplianceIssue i) => i.gate).toSet();
      final Set<String> want = (c['expect'] as List).cast<String>().toSet();
      expect(got, want, reason: ChannelCompliance.issues(channel).join(' | '));
      expect(ChannelCompliance.isClear(channel), want.isEmpty);
    });
  }

  test(
    'a channel is shown ONLY when licence, public and legal are all clear',
    () {
      final Map<String, dynamic> good = (cases.first['channel'] as Map)
          .cast<String, dynamic>();
      expect(ChannelCompliance.isClear(good), isTrue);
      for (final String key in <String>[
        'licensed',
        'publicFree',
        'legalClear',
      ]) {
        final Map<String, dynamic> broken = <String, dynamic>{
          ...good,
          key: false,
        };
        expect(
          ChannelCompliance.isClear(broken),
          isFalse,
          reason: 'one failing answer ($key) must hide the channel',
        );
      }
    },
  );

  test(
    'the deny list in the app is the same as the one in official_broadcasters.json',
    () {
      final Map<String, dynamic> rules =
          jsonDecode(
                File(
                  'assets/streaming/official_broadcasters.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      final Set<String> fromFile = (rules['deny'] as List)
          .map((dynamic e) => (e as Map<String, dynamic>)['domain'] as String)
          .toSet();
      expect(ChannelCompliance.denyDomains.toSet(), fromFile);
    },
  );
}
