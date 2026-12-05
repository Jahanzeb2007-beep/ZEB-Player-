// =============================================================================
// ZEB Music Module — LRC / Synced Lyrics Parser, Writer & RTL Detector
// =============================================================================

/// One word of an "Enhanced LRC" line: `[00:12.00]<00:12.00>Hello <00:12.50>world`.
class LyricWord {
  final Duration start;
  final String text;

  const LyricWord({required this.start, required this.text});
}

class LyricLine {
  final Duration? timestamp;
  final String text;
  final bool isRtl;

  /// Word-level timings (only for Enhanced LRC). Null for ordinary LRC lines.
  final List<LyricWord>? words;

  const LyricLine({
    this.timestamp,
    required this.text,
    this.isRtl = false,
    this.words,
  });

  LyricLine copyWith({
    Duration? timestamp,
    String? text,
    bool? isRtl,
    List<LyricWord>? words,
  }) => LyricLine(
    timestamp: timestamp ?? this.timestamp,
    text: text ?? this.text,
    isRtl: isRtl ?? this.isRtl,
    words: words ?? this.words,
  );

  /// 0.0 .. 1.0 karaoke fill for this line at [posMs] (already offset-adjusted).
  /// [nextStartMs] is the start of the following timed line (or null for the last).
  double karaokeProgress(int posMs, int? nextStartMs) {
    final Duration? start = timestamp;
    if (start == null) return 0.0;
    final int startMs = start.inMilliseconds;
    if (posMs <= startMs) return 0.0;

    // Word-level timing available: fill proportionally to characters spoken.
    final List<LyricWord>? w = words;
    if (w != null && w.isNotEmpty) {
      final int totalChars = w.fold<int>(
        0,
        (int a, LyricWord e) => a + e.text.length,
      );
      if (totalChars == 0) return 0.0;
      int done = 0;
      for (int i = 0; i < w.length; i++) {
        final int ws = w[i].start.inMilliseconds;
        final int we = i + 1 < w.length
            ? w[i + 1].start.inMilliseconds
            : (nextStartMs ?? ws + 1500);
        if (posMs >= we) {
          done += w[i].text.length;
        } else if (posMs > ws) {
          final double part = (posMs - ws) / (we - ws <= 0 ? 1 : we - ws);
          return ((done + w[i].text.length * part) / totalChars).clamp(
            0.0,
            1.0,
          );
        } else {
          break;
        }
      }
      return (done / totalChars).clamp(0.0, 1.0);
    }

    // Plain LRC: sweep across the line's own duration (capped so very long
    // instrumental gaps don't make the fill crawl).
    final int endMs = nextStartMs ?? startMs + 4000;
    int span = endMs - startMs;
    if (span <= 0) span = 1;
    if (span > 8000) span = 8000;
    // finish slightly before the next line so the last words look "sung"
    final double usable = span * 0.92;
    return ((posMs - startMs) / usable).clamp(0.0, 1.0);
  }
}

class LyricsDocument {
  final String title;
  final String artist;
  final String album;
  final int offsetMs;
  final List<LyricLine> lines;
  final bool isSynced;

  const LyricsDocument({
    this.title = '',
    this.artist = '',
    this.album = '',
    this.offsetMs = 0,
    required this.lines,
    required this.isSynced,
  });

  int activeLineIndex(Duration position) {
    if (!isSynced || lines.isEmpty) return -1;
    final int posMs = position.inMilliseconds - offsetMs;
    int active = -1;
    for (int i = 0; i < lines.length; i++) {
      final Duration? ts = lines[i].timestamp;
      if (ts != null && ts.inMilliseconds <= posMs) {
        active = i;
      }
    }
    return active;
  }

  String toLrcString() {
    final StringBuffer sb = StringBuffer();
    if (title.isNotEmpty) sb.writeln('[ti:$title]');
    if (artist.isNotEmpty) sb.writeln('[ar:$artist]');
    if (album.isNotEmpty) sb.writeln('[al:$album]');
    if (offsetMs != 0) sb.writeln('[offset:$offsetMs]');
    for (final LyricLine line in lines) {
      if (line.timestamp != null) {
        final int totalMs = line.timestamp!.inMilliseconds;
        final int mins = totalMs ~/ 60000;
        final int secs = (totalMs % 60000) ~/ 1000;
        final int centis = (totalMs % 1000) ~/ 10;
        final String tag =
            '[${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}.${centis.toString().padLeft(2, '0')}]';
        sb.writeln('$tag${line.text}');
      } else {
        sb.writeln(line.text);
      }
    }
    return sb.toString().trimRight();
  }
}

class LrcParser {
  static final RegExp _timeTagRx = RegExp(
    r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]',
  );
  static final RegExp _wordTagRx = RegExp(
    r'<(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?>',
  );
  static final RegExp _metaTagRx = RegExp(
    r'^\[(ti|ar|al|offset):(.+)\]$',
    caseSensitive: false,
  );
  static final RegExp _rtlCharRx = RegExp(
    r'[\u0590-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
  );

  static bool containsRtl(String text) => _rtlCharRx.hasMatch(text);

  static int _fracToMs(String? frac) {
    final String f = frac ?? '0';
    return f.length == 3
        ? int.parse(f)
        : f.length == 2
        ? int.parse(f) * 10
        : int.parse(f) * 100;
  }

  /// Splits "<00:12.00>Hello <00:12.50>world" into words. Returns null when the
  /// line has no enhanced tags.
  static List<LyricWord>? _parseWords(String body) {
    final List<RegExpMatch> tags = _wordTagRx.allMatches(body).toList();
    if (tags.isEmpty) return null;
    final List<LyricWord> out = <LyricWord>[];
    for (int i = 0; i < tags.length; i++) {
      final RegExpMatch m = tags[i];
      final int end = i + 1 < tags.length ? tags[i + 1].start : body.length;
      final String word = body.substring(m.end, end);
      if (word.trim().isEmpty) continue;
      out.add(
        LyricWord(
          start: Duration(
            minutes: int.parse(m.group(1)!),
            seconds: int.parse(m.group(2)!),
            milliseconds: _fracToMs(m.group(3)),
          ),
          text: word,
        ),
      );
    }
    return out.isEmpty ? null : out;
  }

  static LyricsDocument parse(String raw) {
    if (raw.trim().isEmpty) {
      return const LyricsDocument(lines: <LyricLine>[], isSynced: false);
    }

    String title = '';
    String artist = '';
    String album = '';
    int offsetMs = 0;
    final List<LyricLine> parsed = <LyricLine>[];
    bool anyTimestamp = false;

    for (final String rawLine in raw.split(RegExp(r'\r?\n'))) {
      final String line = rawLine.trim();
      if (line.isEmpty) continue;

      final RegExpMatch? meta = _metaTagRx.firstMatch(line);
      if (meta != null) {
        final String key = meta.group(1)!.toLowerCase();
        final String val = meta.group(2)!.trim();
        if (key == 'ti') title = val;
        if (key == 'ar') artist = val;
        if (key == 'al') album = val;
        if (key == 'offset') offsetMs = int.tryParse(val) ?? 0;
        continue;
      }

      final List<RegExpMatch> matches = _timeTagRx.allMatches(line).toList();
      if (matches.isEmpty) {
        parsed.add(LyricLine(text: line, isRtl: containsRtl(line)));
      } else {
        anyTimestamp = true;
        final String bodyRaw = line.replaceAll(_timeTagRx, '');
        final List<LyricWord>? wordTimings = _parseWords(bodyRaw.trim());
        final String lyricText = bodyRaw.replaceAll(_wordTagRx, '').trim();
        for (final RegExpMatch m in matches) {
          final int mins = int.parse(m.group(1)!);
          final int secs = int.parse(m.group(2)!);
          final String fracStr = m.group(3) ?? '0';
          final int millis = _fracToMs(fracStr);
          final Duration ts = Duration(
            minutes: mins,
            seconds: secs,
            milliseconds: millis,
          );
          parsed.add(
            LyricLine(
              timestamp: ts,
              text: lyricText,
              isRtl: containsRtl(lyricText),
              words: wordTimings,
            ),
          );
        }
      }
    }

    if (anyTimestamp) {
      parsed.sort((LyricLine a, LyricLine b) {
        final int am = a.timestamp?.inMilliseconds ?? 1 << 30;
        final int bm = b.timestamp?.inMilliseconds ?? 1 << 30;
        return am.compareTo(bm);
      });
    }

    return LyricsDocument(
      title: title,
      artist: artist,
      album: album,
      offsetMs: offsetMs,
      lines: parsed,
      isSynced: anyTimestamp,
    );
  }
}
