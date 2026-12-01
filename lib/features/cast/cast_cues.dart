import '../player/subtitles.dart';

/// Subtitle cues (from a file, or made on this phone by the offline speech model, in any
/// language / translated) -> WebVTT, the only subtitle format a Chromecast reads.
String cuesToVtt(List<Cue> cues) {
  String two(int n) => n.toString().padLeft(2, '0');
  String stamp(Duration d) {
    final ms = d.inMilliseconds < 0 ? 0 : d.inMilliseconds;
    final x = (ms % 1000).toString().padLeft(3, '0');
    return '${two(ms ~/ 3600000)}:${two((ms ~/ 60000) % 60)}:${two((ms ~/ 1000) % 60)}.$x';
  }

  String clean(String t) => t
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('-->', '- >')
      .replaceAll(RegExp(r'\n{2,}'), '\n')
      .trim();

  final sorted = [...cues]..sort((a, b) => a.start.compareTo(b.start));
  final b = StringBuffer('WEBVTT\n\n');
  var n = 1;
  for (final c in sorted) {
    final text = clean(c.text);
    if (text.isEmpty) continue;
    var end = c.end;
    if (end <= c.start) end = c.start + const Duration(milliseconds: 1500);
    b
      ..writeln(n++)
      ..writeln('${stamp(c.start)} --> ${stamp(end)}')
      ..writeln(text)
      ..writeln();
  }
  return b.toString();
}
