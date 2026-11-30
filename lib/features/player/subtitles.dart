import 'package:flutter/foundation.dart';

typedef Cue = ({Duration start, Duration end, String text});

/// Parses SRT, WebVTT and ASS/SSA text. Offline, no packages.
List<Cue> parseSubtitles(String raw) {
  try {
  raw = raw.replaceFirst('\uFEFF', '').replaceAll('\r', '');
  if (raw.contains('[Events]')) return _ass(raw);
  final time = RegExp(r'(?:(\d+):)?(\d\d):(\d\d)[,.](\d{3})');
  Duration d(RegExpMatch m) => Duration(
      hours: int.parse(m[1] ?? '0'), minutes: int.parse(m[2]!),
      seconds: int.parse(m[3]!), milliseconds: int.parse(m[4]!));
  final cues = <Cue>[];
  for (final block in raw.split(RegExp(r'\n\s*\n'))) {
    final lines = block.split('\n');
    final i = lines.indexWhere((l) => l.contains('-->'));
    if (i < 0) continue;
    final t = time.allMatches(lines[i]).toList();
    if (t.length < 2) continue;
    final text = lines.skip(i + 1).join('\n').replaceAll(RegExp(r'<[^>]+>'), '').replaceAll(RegExp(r'\{\\[^}]*\}'), '').trim();
    if (text.isNotEmpty) cues.add((start: d(t[0]), end: d(t[1]), text: text));
  }
  return cues;
  } catch (_) {
    return <Cue>[];
  }
}

/// Text to draw at [pos]. The subtitle switch is the only control: when it is
/// off nothing is returned, so no subtitle line is drawn.
String activeSubtitleText(List<Cue> cues, Duration pos, {required bool on}) {
  if (!on || cues.isEmpty) return '';
  return cues.where((c) => pos >= c.start && pos <= c.end).map((c) => c.text).join('\n');
}

Future<List<Cue>> parseSubtitlesOffThread(String raw) => compute(parseSubtitles, raw);

List<Cue> _ass(String raw) {
  final cues = <Cue>[];
  var startI = 1, endI = 2, textI = 9;
  Duration t(String s) {
    final m = RegExp(r'(\d+):(\d\d):(\d\d)[.](\d+)').firstMatch(s.trim());
    if (m == null) return Duration.zero;
    final frac = m[4]!.padRight(3, '0').substring(0, 3);
    return Duration(hours: int.parse(m[1]!), minutes: int.parse(m[2]!), seconds: int.parse(m[3]!), milliseconds: int.parse(frac));
  }
  for (final line in raw.split('\n')) {
    if (line.startsWith('Format:') && line.contains('Text')) {
      final f = line.substring(7).split(',').map((e) => e.trim().toLowerCase()).toList();
      startI = f.indexOf('start'); endI = f.indexOf('end'); textI = f.indexOf('text');
    } else if (line.startsWith('Dialogue:')) {
      final parts = line.substring(9).split(',');
      if (parts.length <= textI || textI < 0) continue;
      final text = parts.skip(textI).join(',').replaceAll(RegExp(r'\{[^}]*\}'), '').replaceAll(r'\N', '\n').replaceAll(r'\n', '\n').trim();
      if (text.isNotEmpty) cues.add((start: t(parts[startI]), end: t(parts[endI]), text: text));
    }
  }
  cues.sort((a, b) => a.start.compareTo(b.start));
  return cues;
}
