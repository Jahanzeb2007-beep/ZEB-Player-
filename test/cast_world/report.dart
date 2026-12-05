// Collects results of the CAST WORLD checks and writes them to build/cast_world/<name>.json
import 'dart:convert';
import 'dart:io';

class CastWorldReport {
  CastWorldReport(this.name);

  final String name;
  final List<Map<String, String>> rows = <Map<String, String>>[];

  /// status: ok | warn (finding: app may break on real TVs) | fail (broken)
  void add(String tv, String check, String status, [String detail = '']) {
    rows.add(<String, String>{
      'tv': tv,
      'check': check,
      'status': status,
      'detail': detail,
    });
  }

  void write() {
    final Directory d = Directory('build/cast_world')
      ..createSync(recursive: true);
    File(
      '${d.path}/$name.json',
    ).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(rows));
  }
}
