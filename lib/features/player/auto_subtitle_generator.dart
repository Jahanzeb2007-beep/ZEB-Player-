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
import 'subtitle_translator.dart';
import 'auto_subtitle_audio_enhancer.dart';

typedef SubtitleProgress = void Function(String stage, double progress);

/// Offline subtitle pipeline:
/// MediaExtractor/MediaCodec -> mono 16 kHz WAV -> sherpa-onnx Whisper -> SRT cues.
/// The first downloadable model profile is multilingual Whisper tiny INT8. It can
/// detect the spoken language automatically; quality varies by language and recording.
class AutoSubtitleGenerator {
  static const MethodChannel _native = MethodChannel('zeb/auto_subtitle');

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

  static const _decoderName = 'tiny-decoder.int8.onnx';
  static const _decoderUrl =
      'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-tiny/resolve/65176e2deb88badc814a94058666cadccc29b61c/tiny-decoder.int8.onnx';
  static const _decoderSha256 = 'd2fece8dd42771f1df975c6c0445770d0c292bf7547c2cae04a6c0cc57540925';
  static const _bundled = ['tiny-tokens.txt'];

  // The encoder is checked byte-for-byte. A damaged copy used to be accepted because only
  // its size was compared, and the native speech engine then crashed the whole app while
  // loading it ("model-load"). Now a bad copy is replaced before it can ever be loaded.
  static const _encoderName = 'tiny-encoder.int8.onnx';
  static const _encoderBytes = 12937772;
  static const _encoderSha256 = 'd24fb083ae3b1041fc24e97971d60e280c9342201fbb67b0ab428a8b4a51a434';
  static const _encoderUrls = [
    'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-tiny/resolve/65176e2deb88badc814a94058666cadccc29b61c/tiny-encoder.int8.onnx',
    'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-tiny/resolve/main/tiny-encoder.int8.onnx',
  ];

  /// True only when the encoder on the phone has the exact, known-good content.
  static Future<bool> encoderVerified() async {
    try {
      final dir = await modelDirectory();
      final file = File('${dir.path}/$_encoderName');
      final marker = File('${file.path}.ok');
      if (!await file.exists() || await file.length() != _encoderBytes) return false;
      if (await marker.exists() && (await marker.readAsString()).trim() == _encoderSha256) return true;
      final digest = (await sha256.bind(file.openRead()).first).toString();
      if (digest != _encoderSha256) return false;
      await marker.writeAsString(_encoderSha256, flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Makes sure a good encoder is in place: the copy shipped inside the app if it is
  /// intact, otherwise a fresh download (about 13 MB, checked before use).
  static Future<void> _ensureEncoder(SubtitleProgress? onProgress) async {
    if (await encoderVerified()) return;
    final dir = await modelDirectory();
    final target = File('${dir.path}/$_encoderName');
    final marker = File('${target.path}.ok');
    if (await marker.exists()) await marker.delete();
    try {
      final data = await rootBundle.load('assets/models/$_encoderName');
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      if (bytes.length == _encoderBytes && sha256.convert(bytes).toString() == _encoderSha256) {
        final temp = File('${target.path}.tmp');
        await temp.writeAsBytes(bytes, flush: true);
        if (await target.exists()) await target.delete();
        await temp.rename(target.path);
        await marker.writeAsString(_encoderSha256, flush: true);
        await AsrGuard.reset();
        return;
      }
    } catch (_) {}
    // The shipped copy is damaged: never use it. Download the good one.
    if (await target.exists()) await target.delete();
    await _downloadEncoder(target, onProgress);
    await AsrGuard.reset();
  }

  static Future<void> _downloadEncoder(File target, SubtitleProgress? onProgress) async {
    final temp = File('${target.path}.part');
    Object? lastError;
    for (final url in _encoderUrls) {
      _downloadCancelled = false;
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
      _downloadClient = client;
      try {
        final request = await client.getUrl(Uri.parse(url));
        request.headers.set(HttpHeaders.userAgentHeader, 'ZEB-Player-Offline-Subtitles');
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('Download failed (${response.statusCode}).');
        }
        final total = response.contentLength;
        var received = 0, lastShown = -1;
        final sink = temp.openWrite();
        try {
          await for (final chunk in response.timeout(const Duration(seconds: 60))) {
            if (_downloadCancelled) throw StateError('Download cancelled.');
            sink.add(chunk);
            received += chunk.length;
            final mb = received ~/ (1024 * 1024);
            if (mb != lastShown) {
              lastShown = mb;
              onProgress?.call('Downloading speech file: $mb MB',
                  total > 0 ? received / total : 0.0);
            }
          }
        } finally {
          await sink.close();
        }
        final digest = (await sha256.bind(temp.openRead()).first).toString();
        if (digest != _encoderSha256) throw const HttpException('Downloaded file is damaged.');
        if (await target.exists()) await target.delete();
        await temp.rename(target.path);
        await File('${target.path}.ok').writeAsString(_encoderSha256, flush: true);
        return;
      } on SocketException {
        lastError = StateError('No internet connection. Connect and try again.');
      } catch (e) {
        if (_downloadCancelled) rethrow;
        lastError = e;
      } finally {
        _downloadClient = null;
        client.close(force: true);
        try { if (await temp.exists()) await temp.delete(); } catch (_) {}
      }
    }
    if (lastError is StateError) throw lastError;
    throw StateError('The speech file could not be downloaded. Check the internet and try again.');
  }
  static HttpClient? _downloadClient;
  static bool _downloadCancelled = false;

  /// Copies the two files shipped inside the app to private storage (sherpa-onnx
  /// needs real file paths). No internet is used.
  static Future<void> installBundledFiles({SubtitleProgress? onProgress}) async {
    final dir = await modelDirectory();
    await _ensureEncoder(onProgress);
    for (final name in _bundled) {
      final data = await rootBundle.load('assets/models/$name');
      final target = File('${dir.path}/$name');
      if (await target.exists() && await target.length() == data.lengthInBytes) continue;
      final temp = File('${target.path}.tmp');
      await temp.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      await temp.rename(target.path);
    }
  }

  /// The decoder is renamed into place only after its checksum passed.
  static Future<bool> hasMultilingualModel() async {
    final d = await modelDirectory();
    final decoder = File('${d.path}/$_decoderName');
    return await decoder.exists() &&
        await decoder.length() > 80 * 1024 * 1024 &&
        await encoderVerified();
  }

  static const _decoderAsset = 'assets/models/$_decoderName';

  /// True when the build shipped the ~85 MB decoder inside the app (no internet needed).
  static Future<bool> hasBundledDecoder() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      return manifest.listAssets().contains(_decoderAsset);
    } catch (_) {
      return false;
    }
  }

  /// Copies the shipped decoder to private storage. The checksum is checked on the copy
  /// (from disk, so the 85 MB are not hashed in memory). Returns false if anything is wrong,
  /// and the normal download is used instead.
  static Future<bool> _installBundledDecoder(SubtitleProgress? onProgress) async {
    try {
      if (!await hasBundledDecoder()) return false;
      onProgress?.call('Preparing the speech model (no internet needed)', 0.0);
      final dir = await modelDirectory();
      final target = File('${dir.path}/$_decoderName');
      final temp = File('${target.path}.copy');
      final data = await rootBundle.load(_decoderAsset);
      await temp.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      onProgress?.call('Checking the speech model', 0.9);
      final digest = (await sha256.bind(temp.openRead()).first).toString();
      if (digest != _decoderSha256) {
        await temp.delete();
        return false;
      }
      if (await target.exists()) await target.delete();
      await temp.rename(target.path);
      await AsrGuard.reset();
      return true;
    } catch (_) {
      return false;
    }
  }

  static void cancelDownload() {
    _downloadCancelled = true;
    _downloadClient?.close(force: true);
  }

  /// One-time decoder download, started only after the user taps Allow.
  /// An interrupted download continues from where it stopped.
  static Future<void> installMultilingualModel({SubtitleProgress? onProgress}) async {
    await installBundledFiles(onProgress: onProgress);
    if (await hasMultilingualModel()) return;
    if (await _installBundledDecoder(onProgress) && await hasMultilingualModel()) return;
    _downloadCancelled = false;
    final dir = await modelDirectory();
    final target = File('${dir.path}/$_decoderName');
    final temp = File('${target.path}.part');
    var have = await temp.exists() ? await temp.length() : 0;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
    _downloadClient = client;
    try {
      final request = await client.getUrl(Uri.parse(_decoderUrl));
      request.headers.set(HttpHeaders.userAgentHeader, 'ZEB-Player-Offline-Subtitles');
      if (have > 0) request.headers.set(HttpHeaders.rangeHeader, 'bytes=$have-');
      final response = await request.close();
      // 416: the partial file is already complete; the checksum below decides.
      if (response.statusCode != 416) {
        if (response.statusCode != HttpStatus.ok &&
            response.statusCode != HttpStatus.partialContent) {
          throw HttpException('Download failed (${response.statusCode}). Try again.');
        }
        final resumed = response.statusCode == HttpStatus.partialContent;
        if (!resumed) have = 0;
        final total = response.contentLength > 0 ? have + response.contentLength : 0;
        var received = have;
        var lastShown = -1;
        final sink = temp.openWrite(mode: resumed ? FileMode.append : FileMode.write);
        try {
          await for (final chunk in response.timeout(const Duration(seconds: 60))) {
            if (_downloadCancelled) throw StateError('Download cancelled.');
            sink.add(chunk);
            received += chunk.length;
            final mb = received ~/ (1024 * 1024);
            if (mb != lastShown) {
              lastShown = mb;
              final totalText = total > 0 ? ' of ${total ~/ (1024 * 1024)} MB' : ' MB';
              onProgress?.call('Downloading speech model: $mb$totalText',
                  total > 0 ? received / total : 0.0);
            }
          }
        } finally {
          await sink.close();
        }
      }
      onProgress?.call('Checking the downloaded file', 1.0);
      final digest = await sha256.bind(temp.openRead()).first;
      if (digest.toString() != _decoderSha256) {
        // Keep a short file for resume; delete a full-size file that is wrong.
        if (response.statusCode == 416 || await temp.length() > 85 * 1000 * 1000) {
          await temp.delete();
        }
        throw const HttpException('Downloaded file is incomplete or damaged. Try again.');
      }
      if (await target.exists()) await target.delete();
      await temp.rename(target.path);
    } on SocketException {
      throw StateError('No internet connection. Connect and try again.');
    } finally {
      _downloadClient = null;
      client.close(force: true);
    }
  }

  /// [videoUri] can be a content:// or file:// URI. A plain file path is accepted.
  static Future<List<Cue>> generate({
    required String videoUri,
    String language = 'auto',
    String translateTo = '',
    SubtitleProgress? onProgress,
  }) async {
    if (!await hasMultilingualModel()) {
      throw StateError('Install the offline multilingual model first.');
    }
    await installBundledFiles();
    onProgress?.call('Decoding audio on this phone', 0.03);
    final wavPath = await _native.invokeMethod<String>('extractWav', {'uri': _asUri(videoUri)});
    if (wavPath == null || wavPath.isEmpty) {
      throw StateError('The video audio could not be extracted.');
    }
    try {
      onProgress?.call('Recognizing speech offline', 0.15);
      final dir = await modelDirectory();
      final progressPort = ReceivePort();
      final progressSub = progressPort.listen((message) {
        if (message is num) onProgress?.call('Recognizing speech offline', 0.15 + 0.8 * message.toDouble());
      });
      late final List<Map<String, Object>> cues;
      try {
        cues = await Isolate.run(() => _transcribeInWorker(
          wavPath,
          '${dir.path}/tiny-encoder.int8.onnx',
          '${dir.path}/tiny-decoder.int8.onnx',
          '${dir.path}/tiny-tokens.txt',
          progressPort.sendPort,
          language,
        ));
      } finally {
        await progressSub.cancel();
        progressPort.close();
      }
      // Translate whole segments (better quality), then split into captions.
      if (translateTo.isNotEmpty && cues.isNotEmpty) {
        await SubtitleTranslator.translateSegments(cues,
            sourceHint: language, target: translateTo, onProgress: onProgress);
      }
      onProgress?.call('Preparing subtitles', 1.0);
      return _toCues(cues);
    } finally {
      try { await File(wavPath).delete(); } catch (_) {}
    }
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

/// Runs in a worker isolate so ONNX decoding does not freeze the player UI.
/// Multilingual Whisper tiny accepts 16 kHz mono audio. Chunks are capped at 20 seconds
/// to bound memory and thermal load on mobile devices.
Future<List<Map<String, Object>>> _transcribeInWorker(
  String wavPath, String encoderPath, String decoderPath, String tokensPath,
  SendPort progress,
  String language,
) async {
  final recognizer = await _createRecognizer(encoderPath, decoderPath, tokensPath, language, 2);
  try {
    return await _transcribeFile(recognizer, wavPath, progress);
  } finally {
    recognizer.free();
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
        language: language == 'auto' ? '' : language,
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
    required this.translateTo,
    required this.position,
    required this.duration,
    required this.onCues,
    required this.onMessage,
    required this.onComplete,
  });

  final String videoUri, language, translateTo;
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
      await AutoSubtitleGenerator.installBundledFiles();
      final dir = (await AutoSubtitleGenerator.modelDirectory()).path;
      isolate = await Isolate.spawn(_liveWorker, <Object>[
        port.sendPort,
        '$dir/tiny-encoder.int8.onnx',
        '$dir/tiny-decoder.int8.onnx',
        '$dir/tiny-tokens.txt',
        language,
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
      var translationFailed = false;
      String lastNote = '';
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
        if (translateTo.isNotEmpty && segments.isNotEmpty) {
          // Never waits for a language-pack download: original lines show at once and
          // switch to the translation as soon as the pack is ready.
          try {
            await SubtitleTranslator.translateSegments(segments,
                sourceHint: language,
                target: translateTo,
                background: true,
                onNote: (n) { if (_running && n != lastNote) { lastNote = n; onMessage(n); } });
          } catch (_) {
            if (!translationFailed) onMessage('Some lines could not be translated');
            translationFailed = true;
          }
        }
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
