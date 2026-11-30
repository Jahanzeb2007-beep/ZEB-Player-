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

  static Future<Directory> modelDirectory() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/zeb_models/whisper_tiny_multilingual');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<bool> hasMultilingualModel() async {
    final d = await modelDirectory();
    final encoder = File('${d.path}/tiny-encoder.int8.onnx');
    final decoder = File('${d.path}/tiny-decoder.int8.onnx');
    final tokens = File('${d.path}/tiny-tokens.txt');
    return await encoder.exists() && await encoder.length() > 10 * 1024 * 1024 &&
        await decoder.exists() && await decoder.length() > 80 * 1024 * 1024 &&
        await tokens.exists() && await tokens.length() > 700 * 1024;
  }

  /// Download is an explicit one-time model installation. Recognition itself
  /// is fully offline and no media/audio is uploaded.
  static Future<void> installMultilingualModel({SubtitleProgress? onProgress}) async {
    final dir = await modelDirectory();
    const files = <String, String>{
      'tiny-encoder.int8.onnx':
          'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-tiny/resolve/main/tiny-encoder.int8.onnx',
      'tiny-decoder.int8.onnx':
          'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-tiny/resolve/main/tiny-decoder.int8.onnx',
      'tiny-tokens.txt':
          'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-tiny/resolve/main/tiny-tokens.txt',
    };
    const minimumBytes = <String, int>{
      'tiny-encoder.int8.onnx': 10 * 1024 * 1024,
      'tiny-decoder.int8.onnx': 80 * 1024 * 1024,
      'tiny-tokens.txt': 700 * 1024,
    };
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
    try {
      var completed = 0;
      for (final entry in files.entries) {
        final target = File('${dir.path}/${entry.key}');
        if (await target.exists() && await target.length() >= minimumBytes[entry.key]!) {
          completed++;
          continue;
        }
        final temp = File('${target.path}.part');
        if (await temp.exists()) await temp.delete();
        final request = await client.getUrl(Uri.parse(entry.value));
        request.followRedirects = true;
        request.headers.set(HttpHeaders.userAgentHeader, 'ZEB-Player-Offline-Subtitles');
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('Model download failed (${response.statusCode}) for ${entry.key}');
        }
        final expected = response.contentLength;
        var received = 0;
        final sink = temp.openWrite();
        try {
          await for (final chunk in response) {
            sink.add(chunk);
            received += chunk.length;
            final local = expected > 0 ? received / expected : 0.0;
            onProgress?.call('Downloading ${entry.key}', (completed + local) / files.length);
          }
          await sink.flush();
          await sink.close();
        } catch (_) {
          await sink.close();
          if (await temp.exists()) await temp.delete();
          rethrow;
        }
        if ((expected > 0 && received != expected) ||
            await temp.length() < minimumBytes[entry.key]!) {
          await temp.delete();
          throw HttpException('Downloaded model file is incomplete: ${entry.key}');
        }
        if (await target.exists()) await target.delete();
        await temp.rename(target.path);
        completed++;
      }
    } finally {
      client.close(force: true);
    }
    if (!await hasMultilingualModel()) {
      throw StateError('Multilingual Whisper model installation is incomplete.');
    }
  }

  /// [videoUri] can be a content:// or file:// URI. A plain file path is accepted.
  static Future<List<Cue>> generate({
    required String videoUri,
    String language = 'auto',
    SubtitleProgress? onProgress,
  }) async {
    if (!await hasMultilingualModel()) {
      throw StateError('Install the offline multilingual model first.');
    }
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
      onProgress?.call('Preparing subtitles', 1.0);
      return cues.map((m) => (
        start: Duration(milliseconds: (m['startMs'] as num).round()),
        end: Duration(milliseconds: (m['endMs'] as num).round()),
        text: m['text'] as String,
      )).toList(growable: false);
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
      numThreads: 2,
      debug: false,
      provider: 'cpu',
    ),
  );
  final recognizer = sherpa.OfflineRecognizer(config);
  final file = await RandomAccessFile(wavPath, 'r');
  final output = <Map<String, Object>>[];
  const audioEnhancer = AutoSubtitleAudioEnhancer();
  const qualityFilter = SubtitleConfidenceFilter();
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
      final count = math.min(chunkSamples, sampleCount - offset).toInt();
      final bytes = await file.read(count * 2);
      if (bytes.length < 2) break;
      final n = bytes.length ~/ 2;
      final samples = Float32List(n);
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
      final rms = math.sqrt(energy / math.max(1, n));
      final chunkStartMs = (offset / 16000 * 1000).round();
      final chunkEndMs = ((offset + n) / 16000 * 1000).round();
      offset += n;
      progress.send(offset / math.max(1, sampleCount));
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
        final text = recognizer.getResult(stream).text.trim();
        if (text.isEmpty) continue;
        final decision = qualityFilter.evaluate(
          text: text,
          speechFrameRatio: enhanced.speechFrameRatio,
          estimatedSnrDb: enhanced.estimatedSnrDb,
        );
        if (!decision.accepted) continue;
        final phrases = _captionPhrases(text);
        if (phrases.isEmpty) continue;
        final weights = phrases.map((p) => p.length.clamp(1, 1000).toInt()).toList();
        final total = weights.fold<int>(0, (a, b) => a + b);
        var cursor = chunkStartMs;
        for (var i = 0; i < phrases.length; i++) {
          final duration = (chunkEndMs - chunkStartMs) * weights[i] / total;
          final start = cursor;
          final end = i == phrases.length - 1
              ? chunkEndMs
              : math.max(start + 700, (cursor + duration).round()).toInt();
          output.add({
            'startMs': start,
            'endMs': math.min(chunkEndMs, end),
            'text': phrases[i],
          });
          cursor = math.min(chunkEndMs, end).toInt();
        }
      } finally {
        stream.free();
      }
    }
  } finally {
    await file.close();
    recognizer.free();
  }
  return output;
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
