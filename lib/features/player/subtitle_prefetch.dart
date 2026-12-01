import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'auto_subtitle_generator.dart';
import 'language_confirm.dart';
import 'languages/language_profile.dart';
import 'subtitle_script.dart';
import 'subtitles.dart';

/// ZEB Player - background subtitle recognition (starts BEFORE the CC button is tapped).
///
/// How it works:
///  1. A few moments after the film starts, the speech model is loaded into a worker and the
///     sound at the playhead is recognized in the background, then up to about a minute ahead.
///     The language of the film is detected from the sound itself (any of Whisper's languages).
///     A film whose file name says its language (see languages/) starts in that language
///     at once, with no detection step.
///  2. For English a second pass (Whisper "translate") runs in the background too, on phones
///     with enough memory. Hindi and Urdu are written from the first pass by a local letter
///     conversion (see subtitle_script.dart), so they cost no extra recognition at all.
///  3. When the person taps a language the lines that are already recognized are shown in the
///     same moment (milliseconds). Recognition simply carries on from there.
///
/// Everything is offline. The speech model is the one inside the app.

/// Seconds of sound per full window, and the short first piece at the playhead.
const int kSubtitleWindowMs = 20000;
const int kSubtitleQuickMs = 6000;

/// One speech model worker (an isolate) shared by the background job and the live subtitles.
/// Requests run strictly one after the other.
class AsrEngine {
  AsrEngine._(this._port, this._replies, this._worker, this.guardPath);

  final ReceivePort _port;
  final StreamIterator<Object?> _replies;
  final SendPort _worker;
  final String guardPath;
  Future<void> _tail = Future<void>.value();
  bool _closed = false;
  int _successes = 0;

  bool get closed => _closed;

  /// Loads the model(s) named in [preload] ('language|task') and returns when the worker is
  /// ready for requests.
  static Future<AsrEngine> start({required AsrPlan plan, required List<String> preload}) async {
    await AutoSubtitleGenerator.prepareModels();
    final dir = (await AutoSubtitleGenerator.modelDirectory()).path;
    final port = ReceivePort();
    final isolate = await Isolate.spawn(asrLiveWorker, <Object>[
      port.sendPort,
      '$dir/tiny-encoder.int8.onnx',
      '$dir/tiny-decoder.int8.onnx',
      '$dir/tiny-tokens.txt',
      plan.threads,
      plan.path,
      preload,
    ], onExit: port.sendPort);
    final replies = StreamIterator<Object?>(port);
    try {
      if (!await replies.moveNext().timeout(const Duration(minutes: 3))) {
        throw StateError('Speech model could not start.');
      }
      final first = replies.current;
      if (first is String) throw StateError(first);
      if (first is! SendPort) throw StateError('Speech model could not start.');
      return AsrEngine._(port, replies, first, plan.path);
    } catch (_) {
      isolate.kill();
      port.close();
      AsrGuard.mark(plan.path, 'idle');
      rethrow;
    }
  }

  /// Raw segments of one WAV file: [{startMs, endMs, text, lang}], times relative to the file.
  Future<List<Map<String, Object>>> transcribe(
    String wav, {
    required bool relaxed,
    required String language,
    required String task,
  }) {
    final job = _tail.then((_) async {
      if (_closed) throw StateError('Speech engine closed.');
      _worker.send(<Object>[wav, relaxed, language, task]);
      if (!await _replies.moveNext().timeout(const Duration(minutes: 2))) {
        throw StateError('Speech recognition stopped.');
      }
      final reply = _replies.current;
      if (reply is String) throw StateError(reply);
      if (reply is! List) throw StateError('Speech recognition stopped.');
      unawaited(AsrGuard.windowSucceeded(guardPath, ++_successes));
      return <Map<String, Object>>[for (final m in reply) Map<String, Object>.from(m as Map)];
    });
    _tail = job.then<void>((_) {}, onError: (Object _) {});
    return job;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _worker.send(null);
    // The worker frees its models and ends by itself; the port is closed a little later.
    Future<void>.delayed(const Duration(seconds: 5), _port.close);
  }
}

class _Track {
  const _Track(this.id, this.language, this.task);
  final String id, language, task;
}

class _Quick {
  _Quick(this.startMs, this.endMs, this.segments);
  final int startMs, endMs;
  final List<Map<String, Object>> segments;
}

class _TrackData {
  final Set<int> done = <int>{};
  final Map<int, List<Map<String, Object>>> windows = <int, List<Map<String, Object>>>{};
  final List<_Quick> quick = <_Quick>[];
}

/// Background recognition + live subtitles for one film. Create one per player screen,
/// call [start] when the film starts, [select] when a language is tapped, [dispose] at the end.
class SubtitlePrefetcher {
  SubtitlePrefetcher({
    required this.videoUri,
    required this.position,
    required this.duration,
    required this.isReady,
    required this.onCues,
    required this.onMessage,
    required this.onComplete,
    this.videoName = '',
    this.allowBackground,
  }) {
    // The file name (or folder) may already say which language the film is in: then nothing has
    // to be detected and the engine starts in that language at once (see languages/).
    _hint = LanguageHints.detect(videoName, videoUri);
    _srcArg = _hint?.code ?? '';
    _srcLang = _hint?.code;
    _relaxed = _hint?.relaxed ?? false;
    _confirmer = LanguageConfirmer(nameGuess: _hint?.code);
  }

  final String videoUri, videoName;
  final Duration Function() position, duration;
  final bool Function() isReady;

  /// False while the phone is in battery-saver mode: no background work then (a tapped
  /// language still works).
  final bool Function()? allowBackground;
  final void Function(List<Cue>) onCues;
  final void Function(String) onMessage;
  final void Function(List<Cue>) onComplete;

  /// Also run the English pass in the background (phones with plenty of memory only).
  static const bool kPrefetchEnglishToo = true;
  static const int _chosenAhead = 4; // windows ahead for the tapped language
  static const int _backgroundAhead = 3; // windows ahead before / next to a tapped language

  LanguageProfile? _hint;
  late final LanguageConfirmer _confirmer;
  bool _confirmDone = false;
  static const int _probeMs = 5000;
  static const List<int> _probeOffsets = <int>[0, 30000, 75000];
  String _srcArg = '';
  String? _srcLang;
  bool _relaxed = false;
  final Map<String, int> _langVotes = <String, int>{};

  bool _running = true;
  bool _started = false;
  bool _loopActive = false;
  bool _both = false;
  AsrEngine? _engine;
  String? _note;
  bool _told = false;
  String? _completedTrack;
  String? _choice;
  Future<String?>? _firstQuick;
  int _firstQuickStart = 0;
  final Map<String, _TrackData> _data = <String, _TrackData>{};

  /// The tapped language ('en' | 'ur' | 'hi') or null.
  String? get language => _choice;

  /// How sure the app is about the film's language: 0, 70 (name only), 85, 100 (name and
  /// sound agree, or the sound alone said it twice).
  int get languageConfidence => _confirmer.verdict.percent;

  /// Language the film was recognized as (for example 'pa', 'hi', 'en'), or null yet.
  String? get detectedLanguage => _srcLang;

  /// Called when the film starts playing. Safe to call many times.
  void start() {
    if (_started || !_running) return;
    _started = true;
    _launch();
  }

  /// Called when a language is tapped: shows what is already recognized at once.
  void select(String language) {
    if (!_running) return;
    _choice = AutoSubtitleGenerator.safeLanguage(language);
    _told = false;
    _completedTrack = null;
    final note = _note;
    if (note != null) onMessage(note);
    _emit();
    _started = true;
    _launch();
  }

  void off() {
    _choice = null;
  }

  void dispose() {
    _running = false;
    _choice = null;
    _engine?.close();
    _engine = null;
    AutoSubtitleGenerator.cancel();
  }

  // ---------------------------------------------------------------- tracks

  _Track _srcTrack() => _Track('src', _srcArg, 'transcribe');
  _Track _trTrack() => _Track('tr', _srcArg, 'translate');

  /// Which recognized track gives the tapped language.
  _Track? _choiceTrack() {
    final c = _choice;
    if (c == null) return null;
    final s = _srcLang;
    if (c == 'en') return s == 'en' ? _srcTrack() : _trTrack();
    // Hindi / Urdu: Punjabi, Hindi and Urdu speech are written from the first pass.
    if (s == null || s == 'pa' || s == c || (s == 'hi' && c == 'ur')) return _srcTrack();
    // Any other language of the film: the engine writes the words in the tapped language.
    return _Track('forced-$c', c, 'transcribe');
  }

  bool _backgroundAllowed() {
    try {
      return allowBackground?.call() ?? true;
    } catch (_) {
      return true;
    }
  }

  List<_Track> _wantedTracks(_Track? chosen) {
    final out = <_Track>[];
    if (chosen != null) out.add(chosen);
    if (!_backgroundAllowed()) return out;
    final others = <_Track>[];
    if (chosen == null || _both) {
      others.add(_srcTrack());
      if (_both && kPrefetchEnglishToo && _srcLang != 'en') others.add(_trTrack());
    }
    for (final t in others) {
      if (!out.any((o) => o.id == t.id)) out.add(t);
    }
    return out;
  }

  _TrackData _dataFor(_Track t) => _data.putIfAbsent(t.id, _TrackData.new);

  bool _covered(_TrackData d, int ms) {
    if (d.done.contains(ms ~/ kSubtitleWindowMs)) return true;
    for (final q in d.quick) {
      if (ms >= q.startMs && ms < q.endMs - 1000) return true;
    }
    return false;
  }

  // ---------------------------------------------------------------- cues

  List<Cue> _cuesFor(_Track t, String choice) {
    final d = _data[t.id];
    if (d == null) return const <Cue>[];
    final segs = <Map<String, Object>>[];
    for (final w in d.windows.values) {
      segs.addAll(w);
    }
    for (final q in d.quick) {
      if (!d.done.contains(q.startMs ~/ kSubtitleWindowMs)) segs.addAll(q.segments);
    }
    segs.sort((a, b) => (a['startMs'] as int).compareTo(b['startMs'] as int));
    final adapted = <Map<String, Object>>[
      for (final s in segs)
        <String, Object>{...s, 'text': adaptScript(s['text'] as String, choice)},
    ];
    final cues = segmentsToCues(adapted)..sort((a, b) => a.start.compareTo(b.start));
    return cues;
  }

  void _emit() {
    final choice = _choice;
    if (!_running || choice == null) return;
    final track = _choiceTrack();
    if (track == null) return;
    onCues(_cuesFor(track, choice));
  }

  // ---------------------------------------------------------------- engine loop

  void _launch() {
    if (_loopActive || !_running) return;
    _loopActive = true;
    unawaited(_run().whenComplete(() { _loopActive = false; }));
  }

  Future<String?> _extract(AsrEngine? engine, int startMs, int durationMs) async {
    final guard = engine?.guardPath;
    if (guard != null) AsrGuard.mark(guard, 'extract');
    try {
      return await AutoSubtitleGenerator.extractWav(videoUri, startMs, durationMs);
    } catch (_) {
      return null;
    } finally {
      if (guard != null) AsrGuard.mark(guard, 'between');
    }
  }

  Future<void> _waitUntilFilmReady() async {
    for (var i = 0; i < 400 && _running && !isReady(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  Future<void> _run() async {
    try {
      if (!await AutoSubtitleGenerator.isSupported()) return;
      await _waitUntilFilmReady();
      if (!_running || !isReady()) return;

      var engine = _engine;
      if (engine == null || engine.closed) {
        final plan = await AsrGuard.plan();
        _note = plan.note;
        if (plan.refuse) {
          if (_choice != null && plan.note != null) onMessage(plan.note!);
          return;
        }
        final caps = await AutoSubtitleGenerator.capabilities();
        int num0(String k) => (caps[k] is num) ? (caps[k] as num).toInt() : 0;
        final totalMb = num0('totalMemMb');
        final availMb = num0('availMemMb');
        // A film whose language is known from its name needs the English pass too, so it also
        // runs on phones with less memory (3 GB and up, no earlier crash, not a low-RAM phone).
        final lowRam = caps['lowRam'] == true;
        final needMb = _hint != null ? 3000 : 5000;
        _both = !plan.gentle && !lowRam && totalMb >= needMb && (availMb == 0 || availMb >= 800);

        // Cut the first piece of sound NOW, in parallel with the model loading.
        _firstQuickStart = math.max(0, position().inMilliseconds);
        _firstQuick = _extract(null, _firstQuickStart, kSubtitleQuickMs);

        // First the automatic recognizer: it listens to the real sound and tells the language.
        // The language-specific recognizers are loaded after that, when the verdict is known.
        engine = await AsrEngine.start(plan: plan, preload: const <String>['|transcribe']);
        if (!_running) {
          engine.close();
          return;
        }
        _engine = engine;
      }
      await _confirmLanguage(engine);
      await _loop(engine);
    } catch (e) {
      final engine = _engine;
      _engine = null;
      engine?.close();
      if (_running && _choice != null) onMessage('Live subtitles stopped: $e');
    }
  }

  /// Step 2 of the language decision (step 1 is the name, see language_confirm.dart): listens to
  /// a few seconds of the film's real sound - at most three short pieces - and lets
  /// LanguageConfirmer decide. Takes a second or two and runs before any tapping.
  Future<void> _confirmLanguage(AsrEngine engine) async {
    if (_confirmDone) return;
    _confirmDone = true;
    final total = duration().inMilliseconds;
    for (final extra in _probeOffsets) {
      if (!_running || _confirmer.settled) break;
      final start = _firstQuickStart + extra;
      if (extra > 0 && total > 0 && start + _probeMs > total) break;
      String? wav;
      if (extra == 0) {
        wav = await _firstQuick; // cut while the model was loading
        _firstQuick = null;
      } else {
        wav = await _extract(engine, start, _probeMs);
      }
      if (wav == null) {
        _confirmer.clipSilent();
        continue;
      }
      var segs = const <Map<String, Object>>[];
      try {
        segs = await engine.transcribe(wav, relaxed: true, language: '', task: 'transcribe');
      } finally {
        try { await File(wav).delete(); } catch (_) {}
      }
      if (segs.isEmpty) {
        _confirmer.clipSilent();
      } else {
        _confirmer.clipHeard(<Object?>[for (final s in segs) s['lang']]);
      }
    }
    final verdict = _confirmer.verdict;
    final code = verdict.code;
    if (code == null) return; // nothing known: the sound is detected window by window
    _srcLang = code;
    final profile = LanguageHints.profileFor(code);
    final arg = profile != null ? code : '';
    if (arg != _srcArg) {
      _srcArg = arg;
      _data.remove('src');
      _data.remove('tr');
    }
    if (profile != null && profile.relaxed) _relaxed = true;
  }

  Future<void> _loop(AsrEngine engine) async {
    while (_running && !engine.closed) {
      final total = duration().inMilliseconds;
      if (!isReady() || total <= 0) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        continue;
      }
      final chosen = _choiceTrack();
      final tracks = _wantedTracks(chosen);
      if (tracks.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        continue;
      }
      final pos = position().inMilliseconds;
      final here = pos ~/ kSubtitleWindowMs;
      var worked = false;

      // 1) A short piece right at the playhead (also after a seek): first lines fast.
      for (final t in tracks) {
        final d = _dataFor(t);
        if (!d.done.contains(here) && !_covered(d, pos)) {
          await _runQuick(engine, t, pos);
          worked = true;
          break;
        }
      }
      if (worked) continue;

      // 2) Full windows ahead, the tapped language first.
      search:
      for (var k = 0; k < _chosenAhead; k++) {
        for (final t in tracks) {
          final depth = (chosen != null && t.id == chosen.id) ? _chosenAhead : _backgroundAhead;
          if (k >= depth) continue;
          final i = here + k;
          if (i * kSubtitleWindowMs >= total) continue;
          if (_dataFor(t).done.contains(i)) continue;
          await _runWindow(engine, t, i);
          worked = true;
          break search;
        }
      }
      if (worked) continue;

      _maybeComplete(chosen, total);
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
  }

  List<Map<String, Object>> _shift(List<Map<String, Object>> segs, int offset) {
    return <Map<String, Object>>[
      for (final s in segs)
        <String, Object>{
          ...s,
          'startMs': (s['startMs'] as int) + offset,
          'endMs': (s['endMs'] as int) + offset,
        },
    ];
  }

  Future<void> _runQuick(AsrEngine engine, _Track t, int posMs) async {
    final d = _dataFor(t);
    String? wav;
    var start = posMs;
    final pre = _firstQuick;
    if (pre != null && t.id == 'src' && (posMs - _firstQuickStart).abs() < 2000) {
      _firstQuick = null;
      start = _firstQuickStart;
      wav = await pre;
    } else {
      wav = await _extract(engine, posMs, kSubtitleQuickMs);
    }
    var segs = const <Map<String, Object>>[];
    if (wav != null && _running) {
      try {
        segs = _shift(
            await engine.transcribe(wav, relaxed: _relaxed, language: t.language, task: t.task),
            start);
      } finally {
        try { await File(wav).delete(); } catch (_) {}
      }
    }
    // Recorded even when nothing was heard, so the same spot is not tried again and again.
    d.quick.add(_Quick(start, start + kSubtitleQuickMs, segs));
    _learnLanguage(t, segs);
    if (_choice != null && segs.isEmpty && !_told) {
      _told = true;
      onMessage('Listening... no clear speech yet');
    }
    _afterWork(t);
  }

  Future<void> _runWindow(AsrEngine engine, _Track t, int index) async {
    final d = _dataFor(t);
    final offset = index * kSubtitleWindowMs;
    final wav = await _extract(engine, offset, kSubtitleWindowMs);
    if (!_running) return;
    if (wav == null) {
      d.done.add(index); // no sound to read here; do not try this window again
      return;
    }
    List<Map<String, Object>> segs;
    try {
      segs = _shift(
          await engine.transcribe(wav, relaxed: _relaxed, language: t.language, task: t.task),
          offset);
    } finally {
      try { await File(wav).delete(); } catch (_) {}
    }
    d.windows[index] = segs;
    d.done.add(index);
    d.quick.removeWhere((q) => q.startMs ~/ kSubtitleWindowMs == index);
    _learnLanguage(t, segs);
    _afterWork(t);
  }

  static String _normLang(Object? raw) =>
      '${raw ?? ''}'.replaceAll('<|', '').replaceAll('|>', '').trim().toLowerCase();

  /// The film's language, from what the engine detected (only when it was left on automatic).
  void _learnLanguage(_Track t, List<Map<String, Object>> segs) {
    if (t.language != '') return;
    for (final s in segs) {
      final l = _normLang(s['lang']);
      if (l.isEmpty) continue;
      _langVotes[l] = (_langVotes[l] ?? 0) + 1;
    }
    if (_langVotes.isEmpty) return;
    String? best;
    var bestVotes = 0;
    _langVotes.forEach((k, v) {
      if (v > bestVotes) { best = k; bestVotes = v; }
    });
    _srcLang = best;
  }

  void _afterWork(_Track t) {
    final d = _dataFor(t);
    // Nothing recognized in three windows: a Punjabi guess from the file name was wrong, or the
    // audio is difficult. Switch to automatic language detection and the relaxed quality limits.
    if (t.id == 'src' &&
        d.done.length >= 3 &&
        d.windows.values.every((w) => w.isEmpty) &&
        d.quick.every((q) => q.segments.isEmpty)) {
      _relaxed = true;
      if (_srcArg != '') {
        _srcArg = '';
        _srcLang = null;
        _langVotes.clear();
        _data.remove('src');
        _data.remove('tr');
        if (_choice != null) onMessage('Listening for the language of the film...');
        return;
      }
    }
    _emit();
  }

  void _maybeComplete(_Track? chosen, int total) {
    if (chosen == null || _completedTrack == chosen.id) return;
    final d = _data[chosen.id];
    if (d == null || total <= 0) return;
    if (d.done.length >= (total / kSubtitleWindowMs).ceil()) {
      _completedTrack = chosen.id;
      final choice = _choice;
      if (choice != null) onComplete(_cuesFor(chosen, choice));
    }
  }
}
