import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'subtitles.dart';
import 'auto_subtitle_audio_enhancer.dart';

typedef SubtitleProgress = void Function(String stage, double progress);

/// Offline subtitle pipeline:
/// MediaExtractor/MediaCodec -> mono 16 kHz WAV -> sherpa-onnx Whisper -> SRT cues.
///
/// The speech model (Whisper tiny multilingual, INT8) is INSIDE the app: it is put into
/// assets/models/ at build time (tool/fetch_speech_model.sh). Nothing is downloaded, no internet
/// and no extra file or language pack is ever needed. Exactly three subtitle languages exist:
/// English, Urdu and Hindi. There is no translation and no other language anywhere in the app.
class AutoSubtitleGenerator {
  static const MethodChannel _native = MethodChannel('zeb/auto_subtitle');

  /// The only subtitle languages: international English, Pakistani Urdu, Hindi.
  static const Map<String, String> languages = {
    'en': 'English',
    'ur': 'Urdu',
    'hi': 'Hindi',
  };

  /// Anything that is not one of the three languages becomes English, so a wrong code can
  /// never reach the speech engine.
  static String safeLanguage(String code) => languages.containsKey(code) ? code : 'en';

  static Future<bool> isSupported() async {
    try {
      final result = await _native.invokeMapMethod<String, Object?>('capabilities');
      return result?['supported'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Device facts from the native side: RAM, free RAM, low-RAM flag, CPU type.
  static Future<Map<String, Object?>> capabilities() async {
    try {
      return await _native.invokeMapMethod<String, Object?>('capabilities') ?? const {};
    } catch (_) {
      return const {};
    }
  }

  static Future<Directory> modelDirectory() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/zeb_models/whisper_tiny_multilingual');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static const _encoderName = 'tiny-encoder.int8.onnx';
  static const _decoderName = 'tiny-decoder.int8.onnx';
  static const _tokensName = 'tiny-tokens.txt';

  /// The three model files shipped inside the app, with their exact SHA-256. The build checks
  /// the same values (tool/fetch_speech_model.sh); the phone checks them once while copying.
  static const Map<String, String> _files = {
    _encoderName: 'd24fb083ae3b1041fc24e97971d60e280c9342201fbb67b0ab428a8b4a51a434',
    _decoderName: 'd2fece8dd42771f1df975c6c0445770d0c292bf7547c2cae04a6c0cc57540925',
    _tokensName: 'b34b360dbb493e781e479794586d661700670d65564001f23024971d1f2fa126',
  };

  /// True when all three files are on the phone and were verified when they were copied.
  /// Only small marker files are read here (no hashing), so this is instant.
  static Future<bool> modelsReady() async {
    try {
      final dir = await modelDirectory();
      for (final e in _files.entries) {
        final file = File('${dir.path}/${e.key}');
        final marker = File('${file.path}.ok');
        if (!await file.exists() || !await marker.exists()) return false;
        final parts = (await marker.readAsString()).trim().split(':');
        if (parts.length != 2 || parts[0] != e.value) return false;
        if (await file.length() != int.tryParse(parts[1])) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void>? _preparing;

  /// Copies the speech model that is inside the app to private storage (sherpa-onnx needs real
  /// file paths). Done natively in small pieces, so even a phone with little RAM can do it.
  /// Needs no internet. Quick when the files are already there. Safe to call many times at once.
  static Future<void> prepareModels() {
    final running = _preparing;
    if (running != null) return running;
    final job = _prepare().whenComplete(() { _preparing = null; });
    _preparing = job;
    return job;
  }

  static Future<void> _prepare() async {
    if (await modelsReady()) return;
    final dir = await modelDirectory();
    try {
      await _native.invokeMethod<bool>('installModels', {
        'dir': dir.path,
        'files': [
          for (final e in _files.entries) {'name': e.key, 'sha256': e.value},
        ],
      });
    } on PlatformException catch (e) {
      throw StateError(e.message ?? 'The subtitle speech model could not be prepared.');
    }
    if (!await modelsReady()) {
      throw StateError('The subtitle speech model could not be prepared. Please reinstall ZEB Player.');
    }
    // A fresh, verified copy: earlier crashes were caused by the old files, forget them.
    await AsrGuard.reset();
  }

  static Future<File> saveSrt(String videoKey, List<Cue> cues) async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/zeb_subtitles');
    if (!await dir.exists()) await dir.create(recursive: true);
    final id = sha256.convert(utf8.encode(videoKey)).toString();
    final file = File('${dir.path}/$id.srt');
    await file.writeAsString(cuesToSrt(cues), flush: true);
    return file;
  }

  static Future<String?> loadSavedSrt(String videoKey) async {
    final support = await getApplicationSupportDirectory();
    final id = sha256.convert(utf8.encode(videoKey)).toString();
    final file = File('${support.path}/zeb_subtitles/$id.srt');
    return await file.exists() ? file.readAsString() : null;
  }

  static String _asUri(String raw) {
    if (raw.startsWith('content://') || raw.startsWith('file://')) return raw;
    return Uri.file(raw).toString();
  }

  static Future<void> cancel() async {
    try { await _native.invokeMethod<void>('cancel'); } catch (_) {}
  }
}

Future<List<Map<String, Object>>> _transcribeFile(
  sherpa.OfflineRecognizer recognizer, String wavPath, SendPort? progress,
) async {
  final RandomAccessFile file = await File(wavPath).open();
  final output = <Map<String, Object>>[];
  const audioEnhancer = AutoSubtitleAudioEnhancer();
  // Unclear audio shows no line at all rather than a guessed one.
  const qualityFilter = SubtitleConfidenceFilter(minimumSpeechFrameRatio: 0.06, minimumSnrDb: 2.0);
  try {
    final length = await file.length();
    if (length < 44) throw const FormatException('Invalid WAV audio.');
    final header = await file.read(44);
    if (String.fromCharCodes(header.sublist(0, 4)) != 'RIFF' ||
        String.fromCharCodes(header.sublist(8, 12)) != 'WAVE') {
      throw const FormatException('Audio decoder did not create a valid WAV file.');
    }
    final sampleRate = _u32(header, 24);
    final channels = _u16(header, 22);
    final bits = _u16(header, 34);
    if (sampleRate != 16000 || channels != 1 || bits != 16) {
      throw const FormatException('Audio must be mono 16 kHz PCM16.');
    }
    final sampleCount = (length - 44) ~/ 2;
    const chunkSamples = 16000 * 20;
    var offset = 0;
    while (offset < sampleCount) {
      final int count = math.min<int>(chunkSamples, sampleCount - offset);
      final bytes = await file.read(count * 2);
      if (bytes.length < 2) break;
      var n = bytes.length ~/ 2;
      var samples = Float32List(n);
      var energy = 0.0;
      for (var i = 0; i < n; i++) {
        final lo = bytes[i * 2];
        final hi = bytes[i * 2 + 1];
        var v = (lo | (hi << 8));
        if (v >= 0x8000) v -= 0x10000;
        final f = v / 32768.0;
        samples[i] = f;
        energy += f * f;
      }
      // End the chunk at the quietest moment of its last 6 s, so words are not cut in half.
      if (offset + n < sampleCount && n == chunkSamples) {
        var cut = n;
        var quietest = double.infinity;
        for (var s = n - 16000 * 6; s + 3200 <= n; s += 1600) {
          var e = 0.0;
          for (var i = s; i < s + 3200; i++) {
            e += samples[i] * samples[i];
          }
          if (e < quietest) {
            quietest = e;
            cut = s + 1600;
          }
        }
        samples = Float32List.sublistView(samples, 0, cut);
        n = cut;
        await file.setPosition(44 + (offset + n) * 2);
        energy = 0.0;
        for (final v in samples) {
          energy += v * v;
        }
      }
      final rms = math.sqrt(energy / math.max(1, n));
      final chunkStartMs = (offset / 16000 * 1000).round();
      final chunkEndMs = ((offset + n) / 16000 * 1000).round();
      offset += n;
      progress?.send(offset / math.max(1, sampleCount));
      if (rms < 0.00035 || n < 16000 ~/ 2) continue;

      // Speech-band cleanup + adaptive low-level noise attenuation on ASR input.
      final enhanced = audioEnhancer.process(samples);
      if (enhanced.speechFrameRatio < 0.025 || enhanced.outputRms < 0.00025) continue;
      final gain = (0.12 / math.max(0.0005, enhanced.outputRms)).clamp(0.5, 4.0);
      for (var i = 0; i < enhanced.samples.length; i++) {
        enhanced.samples[i] = (enhanced.samples[i] * gain).clamp(-0.98, 0.98).toDouble();
      }

      final stream = recognizer.createStream();
      try {
        stream.acceptWaveform(samples: enhanced.samples, sampleRate: 16000);
        recognizer.decode(stream);
        // Drop sound tags such as [Music] or (applause).
        final text = recognizer.getResult(stream).text.replaceAll(RegExp(r'\[[^\]]*\]|\([^)]*\)'), '').trim();
        if (text.isEmpty) continue;
        final decision = qualityFilter.evaluate(
          text: text,
          speechFrameRatio: enhanced.speechFrameRatio,
          estimatedSnrDb: enhanced.estimatedSnrDb,
        );
        if (!decision.accepted) continue;
        output.add({
          'startMs': chunkStartMs,
          'endMs': chunkEndMs,
          'text': text,
          'lang': recognizer.getResult(stream).lang,
        });
      } finally {
        stream.free();
      }
    }
  } finally {
    await file.close();
  }
  return output;
}

List<Cue> _toCues(List<Map<String, Object>> segments) {
  final out = <Cue>[];
  for (final seg in segments) {
    final chunkStartMs = seg['startMs'] as int;
    final chunkEndMs = seg['endMs'] as int;
    final phrases = _captionPhrases(seg['text'] as String);
    if (phrases.isEmpty) continue;
    final weights = phrases.map((p) => p.length.clamp(1, 1000).toInt()).toList();
    final total = weights.fold<int>(0, (a, b) => a + b);
    var cursor = chunkStartMs;
    for (var i = 0; i < phrases.length; i++) {
      final duration = (chunkEndMs - chunkStartMs) * weights[i] / total;
      final end = i == phrases.length - 1
          ? chunkEndMs
          : math.max(cursor + 700, (cursor + duration).round()).toInt();
      final safeEnd = math.min(chunkEndMs, end).toInt();
      out.add((
        start: Duration(milliseconds: cursor),
        end: Duration(milliseconds: safeEnd),
        text: phrases[i],
      ));
      cursor = safeEnd;
    }
  }
  return out;
}

List<String> _captionPhrases(String text) {
  final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (cleaned.isEmpty) return const [];
  final words = cleaned.split(' ');
  final phrases = <String>[];
  var current = <String>[];
  var chars = 0;
  for (final word in words) {
    if (current.isNotEmpty && (current.length >= 8 || chars + word.length > 42)) {
      phrases.add(current.join(' '));
      current = [];
      chars = 0;
    }
    current.add(word);
    chars += word.length + 1;
  }
  if (current.isNotEmpty) phrases.add(current.join(' '));
  return phrases;
}

int _u16(List<int> b, int p) => b[p] | (b[p + 1] << 8);
int _u32(List<int> b, int p) =>
    b[p] | (b[p + 1] << 8) | (b[p + 2] << 16) | (b[p + 3] << 24);

String cuesToSrt(List<Cue> cues) {
  String stamp(Duration d) {
    final ms = d.inMilliseconds;
    final h = ms ~/ 3600000;
    final m = (ms ~/ 60000) % 60;
    final s = (ms ~/ 1000) % 60;
    final x = ms % 1000;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')},${x.toString().padLeft(3, '0')}';
  }
  return cues.asMap().entries.map((e) =>
    '${e.key + 1}\n${stamp(e.value.start)} --> ${stamp(e.value.end)}\n${e.value.text}\n'
  ).join('\n');
}

Future<sherpa.OfflineRecognizer> _createRecognizer(String encoderPath,
    String decoderPath, String tokensPath, String language, int threads) async {
  await sherpa.initBindingsAsync();
  final config = sherpa.OfflineRecognizerConfig(
    model: sherpa.OfflineModelConfig(
      whisper: sherpa.OfflineWhisperModelConfig(
        encoder: encoderPath,
        decoder: decoderPath,
        language: AutoSubtitleGenerator.safeLanguage(language),
        task: 'transcribe',
      ),
      tokens: tokensPath,
      modelType: 'whisper',
      numThreads: threads,
      debug: false,
      provider: 'cpu',
    ),
  );
  return sherpa.OfflineRecognizer(config);
}

/// Keeps the model loaded and transcribes one window per message; null quits.
/// args: [sendPort, encoder, decoder, tokens, language, threads, guardPath]
Future<void> _liveWorker(List<Object> args) async {
  final out = args[0] as SendPort;
  final threads = args[5] as int;
  final guardPath = args[6] as String;
  AsrGuard.mark(guardPath, 'model-load');
  final sherpa.OfflineRecognizer recognizer;
  try {
    recognizer = await _createRecognizer(
        args[1] as String, args[2] as String, args[3] as String, args[4] as String, threads);
  } catch (e) {
    AsrGuard.mark(guardPath, 'idle');
    out.send('Speech model could not start: $e');
    return;
  }
  AsrGuard.mark(guardPath, 'between');
  final inbox = ReceivePort();
  out.send(inbox.sendPort);
  await for (final message in inbox) {
    if (message == null) break;
    try {
      AsrGuard.mark(guardPath, 'decode');
      final result = await _transcribeFile(recognizer, message as String, null);
      AsrGuard.mark(guardPath, 'between');
      out.send(result);
    } catch (e) {
      AsrGuard.mark(guardPath, 'between');
      out.send('$e');
    }
  }
  recognizer.free();
  inbox.close();
  AsrGuard.mark(guardPath, 'idle');
}

/// Crash breadcrumbs for the speech engine. A native crash cannot be caught in Dart,
/// so the step is written to a tiny file BEFORE every risky native call. If the app
/// dies, the next start reads the file and switches to a gentler mode.
class AsrPlan {
  const AsrPlan({required this.threads, required this.path, this.note, this.refuse = false});
  final int threads;
  final String path;
  final String? note;
  final bool refuse;
}

class AsrGuard {
  static Future<String> _path() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/zeb_models');
    if (!await dir.exists()) await dir.create(recursive: true);
    return '${dir.path}/asr_guard.txt';
  }

  /// Synchronous on purpose: the write must reach the disk before native code runs.
  static void mark(String path, String stage) {
    try {
      File(path).writeAsStringSync('$stage|${DateTime.now().millisecondsSinceEpoch}', flush: true);
    } catch (_) {}
  }

  /// Forgets earlier crashes. Called after a damaged model file was replaced, because those
  /// crashes had that file as their cause and must not keep the "gentle mode" on.
  static Future<void> reset() async {
    try {
      final path = await _path();
      mark(path, 'idle');
      final counter = File('$path.crashes');
      if (await counter.exists()) await counter.writeAsString('0', flush: true);
    } catch (_) {}
  }

  static Future<AsrPlan> plan() async {
    final path = await _path();
    var previous = 'idle';
    try {
      final f = File(path);
      if (await f.exists()) previous = (await f.readAsString()).split('|').first;
    } catch (_) {}
    final counter = File('$path.crashes');
    var crashes = 0;
    try {
      if (await counter.exists()) crashes = int.tryParse((await counter.readAsString()).trim()) ?? 0;
    } catch (_) {}
    final died = previous == 'model-load' || previous == 'decode' || previous == 'extract';
    if (died) {
      crashes++;
      try { await counter.writeAsString('$crashes', flush: true); } catch (_) {}
    }

    final caps = await AutoSubtitleGenerator.capabilities();
    int num0(String k) => (caps[k] is num) ? (caps[k] as num).toInt() : 0;
    final totalMb = num0('totalMemMb');
    final freeMb = num0('availMemMb');
    final lowRam = caps['lowRam'] == true;
    // One thread on small phones: slower per window but far lower memory and heat,
    // and still faster than real time for tiny Whisper.
    final threads = (lowRam || crashes > 0 || (totalMb > 0 && totalMb <= 3800)) ? 1 : 2;

    String? note;
    var refuse = false;
    if (previous == 'model-load' && crashes >= 2) {
      refuse = true;
      note = 'Speech model crashed twice while loading (${caps['abi'] ?? 'unknown CPU'}, $totalMb MB RAM). '
          'Subtitles are paused. Tell the developer: step=model-load.';
      try { await counter.writeAsString('0', flush: true); } catch (_) {}
      mark(path, 'idle');
    } else if (freeMb > 0 && freeMb < 120) {
      refuse = true;
      note = 'Not enough free memory ($freeMb MB). Close other apps and try again.';
    } else if (died) {
      note = 'Subtitles stopped unexpectedly last time (step: $previous). Using gentle mode.';
    }
    return AsrPlan(threads: threads, path: path, note: note, refuse: refuse);
  }

  static Future<void> windowSucceeded(String path, int successes) async {
    if (successes != 3) return;
    try { await File('$path.crashes').writeAsString('0', flush: true); } catch (_) {}
  }
}

/// VLC-style live subtitles: the movie keeps playing while 20 s windows are
/// recognized from the current position up to about a minute ahead.
class LiveSubtitles {
  LiveSubtitles({
    required this.videoUri,
    required this.language,
    required this.position,
    required this.duration,
    required this.onCues,
    required this.onMessage,
    required this.onComplete,
  });

  final String videoUri, language;
  final Duration Function() position, duration;
  final void Function(List<Cue>) onCues;
  final void Function(String) onMessage;
  final void Function(List<Cue>) onComplete;

  static const _windowMs = 20000;
  bool _running = true;
  SendPort? _worker;

  void stop() {
    if (!_running) return;
    _running = false;
    _worker?.send(null);
    AutoSubtitleGenerator.cancel();
  }

  Future<void> run() async {
    final port = ReceivePort();
    Isolate? isolate;
    String guardPath = '';
    try {
      final plan = await AsrGuard.plan();
      guardPath = plan.path;
      if (plan.note != null) onMessage(plan.note!);
      if (plan.refuse) return;
      await AutoSubtitleGenerator.prepareModels();
      final dir = (await AutoSubtitleGenerator.modelDirectory()).path;
      isolate = await Isolate.spawn(_liveWorker, <Object>[
        port.sendPort,
        '$dir/tiny-encoder.int8.onnx',
        '$dir/tiny-decoder.int8.onnx',
        '$dir/tiny-tokens.txt',
        AutoSubtitleGenerator.safeLanguage(language),
        plan.threads,
        plan.path,
      ], onExit: port.sendPort);
      final replies = StreamIterator<Object?>(port);
      Future<Object?> next() async {
        if (!await replies.moveNext().timeout(const Duration(minutes: 3))) return null;
        return replies.current;
      }

      final first = await next();
      if (first is String) throw StateError(first);
      if (first is! SendPort) throw StateError('Speech model could not start.');
      _worker = first;
      final done = <int>{};
      var successes = 0;
      final all = <Cue>[];
      var finished = false;
      while (_running) {
        final total = duration().inMilliseconds;
        final here = position().inMilliseconds ~/ _windowMs;
        int? index;
        for (var i = here; i < here + 4; i++) {
          if (!done.contains(i) && i * _windowMs < total) {
            index = i;
            break;
          }
        }
        if (index == null) {
          if (!finished && total > 0 && done.length >= (total / _windowMs).ceil()) {
            finished = true;
            onComplete(all);
          }
          await Future<void>.delayed(const Duration(seconds: 1));
          continue;
        }
        final offset = index * _windowMs;
        AsrGuard.mark(guardPath, 'extract');
        final wav = await AutoSubtitleGenerator._native.invokeMethod<String>('extractWav', {
          'uri': AutoSubtitleGenerator._asUri(videoUri),
          'startMs': offset,
          'durationMs': _windowMs,
        });
        AsrGuard.mark(guardPath, 'between');
        if (!_running || wav == null) break;
        _worker!.send(wav);
        final reply = await next();
        try { await File(wav).delete(); } catch (_) {}
        if (reply is String) throw StateError(reply);
        if (reply is! List) throw StateError('Speech recognition stopped.');
        unawaited(AsrGuard.windowSucceeded(guardPath, ++successes));
        final segments = [for (final m in reply) Map<String, Object>.from(m as Map)];
        for (final seg in segments) {
          seg['startMs'] = (seg['startMs'] as int) + offset;
          seg['endMs'] = (seg['endMs'] as int) + offset;
        }
        done.add(index);
        all
          ..addAll(_toCues(segments))
          ..sort((a, b) => a.start.compareTo(b.start));
        if (_running) onCues(List<Cue>.of(all));
      }
    } catch (e) {
      if (_running) onMessage('Live subtitles stopped: $e');
    } finally {
      _running = false;
      _worker?.send(null);
      if (_worker == null) isolate?.kill();
      port.close();
      // Clean exit: not a crash. (A crash leaves the last step in the file.)
      if (guardPath.isNotEmpty && _worker == null) AsrGuard.mark(guardPath, 'idle');
    }
  }
}
