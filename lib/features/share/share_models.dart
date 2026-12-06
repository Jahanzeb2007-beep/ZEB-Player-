import 'dart:typed_data';

import 'zsp_protocol.dart';

/// One file in a transfer. On the sender [path] is where the bytes can be read
/// (a normal path, or a /proc/self/fd/N path handed out by the native side for content:// files).
class ShareFile {
  const ShareFile({
    required this.id,
    required this.name,
    required this.size,
    this.mime = 'application/octet-stream',
    this.mtimeMs = 0,
    this.path = '',
    this.uri = '',
  });

  final int id;
  final String name;
  final int size;
  final String mime;
  final int mtimeMs;
  final String path;
  final String uri;

  int chunkCount(int chunk) => size == 0 ? 0 : ((size + chunk - 1) ~/ chunk);

  int chunkLength(int index, int chunk) {
    final int start = index * chunk;
    final int left = size - start;
    return left < chunk ? left : chunk;
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'size': size,
        'mime': mime,
        'mtime': mtimeMs,
      };

  static ShareFile fromJson(Map<String, dynamic> j) {
    final Object? id = j['id'], name = j['name'], size = j['size'];
    if (id is! int || name is! String || size is! int || size < 0 || id < 0) {
      throw const ShareException('protocol', 'bad file entry');
    }
    return ShareFile(
      id: id,
      name: ZspNames.safe(name),
      size: size,
      mime: (j['mime'] is String)
          ? j['mime'] as String
          : 'application/octet-stream',
      mtimeMs: (j['mtime'] is int) ? j['mtime'] as int : 0,
    );
  }
}

class ShareOffer {
  const ShareOffer({
    required this.senderId,
    required this.senderName,
    required this.files,
    required this.chunk,
    required this.streams,
  });

  final String senderId;
  final String senderName;
  final List<ShareFile> files;
  final int chunk;
  final int streams;

  int get totalBytes => files.fold<int>(0, (int a, ShareFile f) => a + f.size);
}

enum SharePhase {
  idle,
  connecting,
  authenticating,
  waiting,
  transferring,
  paused,
  verifying,
  done,
  failed,
  cancelled
}

class ShareProgress {
  const ShareProgress({
    this.phase = SharePhase.idle,
    this.totalBytes = 0,
    this.doneBytes = 0,
    this.speedBps = 0,
    this.filesTotal = 0,
    this.filesDone = 0,
    this.currentName = '',
    this.error,
    this.retries = 0,
    this.peerName = '',
    this.streams = 0,
  });

  final SharePhase phase;
  final int totalBytes;
  final int doneBytes;
  final double speedBps;
  final int filesTotal;
  final int filesDone;
  final String currentName;
  final ShareException? error;
  final int retries;
  final String peerName;
  final int streams;

  double get fraction =>
      totalBytes <= 0 ? 0 : (doneBytes / totalBytes).clamp(0.0, 1.0);

  int get etaSeconds => (speedBps < 1 || totalBytes <= doneBytes)
      ? 0
      : ((totalBytes - doneBytes) / speedBps).ceil();

  bool get finished =>
      phase == SharePhase.done ||
      phase == SharePhase.failed ||
      phase == SharePhase.cancelled;

  ShareProgress copy({
    SharePhase? phase,
    int? totalBytes,
    int? doneBytes,
    double? speedBps,
    int? filesTotal,
    int? filesDone,
    String? currentName,
    ShareException? error,
    int? retries,
    String? peerName,
    int? streams,
  }) =>
      ShareProgress(
        phase: phase ?? this.phase,
        totalBytes: totalBytes ?? this.totalBytes,
        doneBytes: doneBytes ?? this.doneBytes,
        speedBps: speedBps ?? this.speedBps,
        filesTotal: filesTotal ?? this.filesTotal,
        filesDone: filesDone ?? this.filesDone,
        currentName: currentName ?? this.currentName,
        error: error ?? this.error,
        retries: retries ?? this.retries,
        peerName: peerName ?? this.peerName,
        streams: streams ?? this.streams,
      );
}

/// Smoothed transfer speed (exponential average over about two seconds).
class SpeedMeter {
  final Stopwatch _sw = Stopwatch()..start();
  int _lastMs = 0;
  int _lastBytes = 0;
  double bps = 0;

  /// Call often with the running total of bytes; returns the current speed.
  double update(int totalBytes) {
    final int now = _sw.elapsedMilliseconds;
    final int dt = now - _lastMs;
    if (dt >= 400) {
      final double inst = (totalBytes - _lastBytes) * 1000.0 / dt;
      bps = bps == 0 ? inst : (bps * 0.6 + inst * 0.4);
      _lastMs = now;
      _lastBytes = totalBytes;
    }
    return bps;
  }

  void reset(int totalBytes) {
    _lastMs = _sw.elapsedMilliseconds;
    _lastBytes = totalBytes;
  }
}

/// Which chunks of a file are already stored. One bit per chunk.
class ChunkMap {
  ChunkMap(this.count) : bytes = Uint8List((count + 7) >> 3);

  ChunkMap.fromBytes(this.count, Uint8List raw)
      : bytes = Uint8List((count + 7) >> 3) {
    final int n = raw.length < bytes.length ? raw.length : bytes.length;
    bytes.setRange(0, n, raw);
    // Clear any stray bits beyond the last chunk.
    for (int i = count; i < bytes.length * 8; i++) {
      bytes[i >> 3] &= ~(1 << (i & 7));
    }
  }

  final int count;
  final Uint8List bytes;
  int _have = -1;

  bool has(int i) => (bytes[i >> 3] & (1 << (i & 7))) != 0;

  void set(int i) {
    if (!has(i)) {
      bytes[i >> 3] |= 1 << (i & 7);
      if (_have >= 0) _have++;
    }
  }

  int get have {
    if (_have < 0) {
      int n = 0;
      for (int i = 0; i < count; i++) {
        if (has(i)) n++;
      }
      _have = n;
    }
    return _have;
  }

  bool get complete => have == count;

  List<int> missing() => <int>[
        for (int i = 0; i < count; i++)
          if (!has(i)) i,
      ];
}
