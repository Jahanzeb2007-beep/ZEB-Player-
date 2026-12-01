import 'dart:async';

import 'package:flutter/services.dart';

/// Subtitle translation with on-device language packs (no API key).
class SubtitleTranslator {
  static const MethodChannel _native = MethodChannel('zeb/translate');

  static const Map<String, String> languages = <String, String>{
    'en': 'English',
    'ur': 'Urdu',
    'hi': 'Hindi',
    'ar': 'Arabic',
    'bn': 'Bengali',
    'fa': 'Persian',
    'es': 'Spanish',
    'fr': 'French',
    'de': 'German',
    'pt': 'Portuguese',
    'ru': 'Russian',
    'zh': 'Chinese',
    'ja': 'Japanese',
    'ko': 'Korean',
    'tr': 'Turkish',
    'id': 'Indonesian',
    'ms': 'Malay',
    'vi': 'Vietnamese',
    'th': 'Thai',
    'it': 'Italian',
    'nl': 'Dutch',
    'pl': 'Polish',
    'uk': 'Ukrainian',
    'ro': 'Romanian',
    'el': 'Greek',
    'cs': 'Czech',
    'sv': 'Swedish',
    'hu': 'Hungarian',
    'he': 'Hebrew',
    'ta': 'Tamil',
    'te': 'Telugu',
    'mr': 'Marathi',
    'gu': 'Gujarati',
    'kn': 'Kannada',
    'tl': 'Filipino',
    'sw': 'Swahili',
    'af': 'Afrikaans',
    'sq': 'Albanian',
    'be': 'Belarusian',
    'bg': 'Bulgarian',
    'ca': 'Catalan',
    'hr': 'Croatian',
    'da': 'Danish',
    'eo': 'Esperanto',
    'et': 'Estonian',
    'fi': 'Finnish',
    'gl': 'Galician',
    'ka': 'Georgian',
    'ht': 'Haitian Creole',
    'is': 'Icelandic',
    'ga': 'Irish',
    'lv': 'Latvian',
    'lt': 'Lithuanian',
    'mk': 'Macedonian',
    'mt': 'Maltese',
    'no': 'Norwegian',
    'sk': 'Slovak',
    'sl': 'Slovenian',
    'cy': 'Welsh',
  };

  /// Turns recognizer tags such as "<|en|>" into translator codes.
  static String normalize(String raw) {
    final code = raw.replaceAll(RegExp(r'[^a-zA-Z]'), '').toLowerCase();
    const aliases = {'iw': 'he', 'nn': 'no', 'nb': 'no', 'fil': 'tl'};
    return aliases[code] ?? code;
  }

  // ---- language-pack state (kept for the whole app session) -----------------
  static final Set<String> _ready = <String>{};
  static final Map<String, Future<void>> _pending = <String, Future<void>>{};
  static final Map<String, DateTime> _failedAt = <String, DateTime>{};
  static final Map<String, String> _failedWhy = <String, String>{};
  static final Set<String> _permanent = <String>{};

  /// Words the user can read, built from the real native error.
  static String _why(Object e) {
    if (e is PlatformException) {
      final msg = (e.message ?? '').trim();
      if (e.code == 'unsupported_android') return 'Translation needs Android 6 or newer.';
      return msg.isEmpty ? 'Language pack download failed (${e.code}).' : msg;
    }
    if (e is TimeoutException) return 'The download took too long. Check the internet and try again.';
    return e.toString().replaceFirst('Bad state: ', '');
  }

  static String _pair(String source, String target) => '$source>$target';

  /// True when the packs for this pair are already on the phone.
  static Future<bool> isReady(String source, String target) async {
    final key = _pair(source, target);
    if (_ready.contains(key)) return true;
    try {
      final ok = await _native
          .invokeMethod<bool>('status', {'source': source, 'target': target})
          .timeout(const Duration(seconds: 10));
      if (ok == true) _ready.add(key);
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  /// Makes sure the packs for [source] -> [target] exist. Several callers share one
  /// download. Throws a StateError that says WHY it failed.
  static Future<void> ensurePack(String source, String target) {
    final key = _pair(source, target);
    if (_ready.contains(key)) return Future<void>.value();
    if (_permanent.contains(key)) {
      return Future<void>.error(StateError(_failedWhy[key] ?? 'Translation is not available on this phone.'));
    }
    final running = _pending[key];
    if (running != null) return running;
    final job = () async {
      try {
        if (await isReady(source, target)) return;
        // ML Kit downloads the pack through Google Play services. On some phones that
        // download finishes but the "done" callback never reaches the app, so the dialog
        // would stay at 0 % for ever. Besides waiting for the callback, the phone is asked
        // every 2 seconds whether the pack is already there, and whichever answer comes
        // first wins.
        final done = Completer<void>();
        final download = _native
            .invokeMethod<Object?>('prepare', {'source': source, 'target': target})
            .timeout(const Duration(minutes: 10));
        download.then((_) {
          if (!done.isCompleted) done.complete();
        }, onError: (Object e, StackTrace s) {
          if (!done.isCompleted) done.completeError(e, s);
        });
        final poll = Timer.periodic(const Duration(seconds: 2), (_) async {
          if (done.isCompleted) return;
          if (await isReady(source, target) && !done.isCompleted) done.complete();
        });
        try {
          await done.future;
        } finally {
          poll.cancel();
        }
        _ready.add(key);
        _failedAt.remove(key);
        _failedWhy.remove(key);
      } catch (e) {
        final why = _why(e);
        _failedAt[key] = DateTime.now();
        _failedWhy[key] = why;
        if (e is PlatformException && (e.code == 'unsupported_android' || e.code == 'unsupported')) {
          _permanent.add(key);
        }
        throw StateError(why);
      } finally {
        _pending.remove(key);
      }
    }();
    _pending[key] = job;
    return job;
  }

  /// Downloads what translation will need BEFORE subtitles start, so the user sees a
  /// progress dialog and a real error instead of silence. With "auto" the spoken
  /// language is not known yet; English (the most common) is prepared and other packs
  /// follow in the background when they are really needed.
  static Future<void> preparePacks({
    required String sourceHint,
    required String target,
    void Function(String stage, double progress)? onProgress,
  }) async {
    final source = sourceHint == 'auto' ? 'en' : normalize(sourceHint);
    if (source == target || !languages.containsKey(source) || !languages.containsKey(target)) return;
    onProgress?.call('Getting ${languages[target]} language pack', 0);
    await ensurePack(source, target);
    onProgress?.call('Language pack ready', 1);
  }

  /// Replaces each segment's text in place.
  ///
  /// Segments already in the target language, or in a language without a pack, keep
  /// their original text. One bad line never stops the others.
  ///
  /// [background] = true (live subtitles): never waits for a download. Lines stay in the
  /// original language until the pack is ready, then switch to the translation, so
  /// subtitles are never held back by a slow or failed download.
  static Future<void> translateSegments(
    List<Map<String, Object>> segments, {
    required String sourceHint,
    required String target,
    void Function(String stage, double progress)? onProgress,
    void Function(String note)? onNote,
    bool background = false,
  }) async {
    var translated = 0;
    var alreadyTarget = 0;
    String? lastFailure;
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final source = normalize(
          sourceHint != 'auto' ? sourceHint : (seg['lang'] as String? ?? ''));
      if (source == target) {
        alreadyTarget++;
        continue;
      }
      if (!languages.containsKey(source) || !languages.containsKey(target)) continue;
      final key = _pair(source, target);

      if (!_ready.contains(key)) {
        // A pack that failed lately is not retried at once (no download storm), but it is
        // tried again after a minute so the internet coming back is noticed.
        final failed = _failedAt[key];
        if (failed != null && DateTime.now().difference(failed) < const Duration(seconds: 60)) {
          lastFailure = _failedWhy[key];
          continue;
        }
        if (background) {
          if (!_pending.containsKey(key)) {
            onNote?.call('Downloading ${languages[target]} translation pack… lines switch when it is ready');
            unawaited(ensurePack(source, target).then((_) {
              onNote?.call('${languages[target]} translation is ready');
            }).catchError((Object e) {
              onNote?.call('Translation pack failed: ${_why(e)}. Showing original text.');
            }));
          }
          continue;
        }
        onProgress?.call('Getting translation language pack', 0);
        try {
          await ensurePack(source, target);
        } catch (e) {
          lastFailure = _why(e);
          continue;
        }
      }

      try {
        final text = await _native.invokeMethod<String>(
            'translate', {'source': source, 'target': target, 'text': seg['text'] as String})
            .timeout(const Duration(seconds: 20));
        if (text != null && text.trim().isNotEmpty) {
          seg['text'] = text;
          translated++;
        }
      } catch (e) {
        lastFailure = _why(e);
        // The pack may have been removed by the phone: check again next time.
        _ready.remove(key);
      }
      onProgress?.call('Translating subtitles', (i + 1) / segments.length);
    }
    if (translated == 0 && alreadyTarget == 0 && !background) {
      throw StateError(lastFailure ??
          'The spoken language could not be translated. Choose the audio language and try again.');
    }
    if (translated == 0 && alreadyTarget == 0 && lastFailure != null) {
      onNote?.call('Translation unavailable: $lastFailure. Showing original text.');
    }
  }

  /// Frees ML Kit memory (call when subtitles stop on a low-RAM phone).
  static Future<void> release() async {
    try { await _native.invokeMethod<Object?>('release'); } catch (_) {}
    _ready.clear();
  }
}
