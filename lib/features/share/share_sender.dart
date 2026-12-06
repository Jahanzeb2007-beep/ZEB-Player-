// ZEB Share - sending side. Pure Dart.
//
// Speed design: several parallel TCP streams, 1 MiB chunks, every stream reads the next chunk
// from disk while the previous one is still being sent, TCP_NODELAY and no per-chunk round trip.
// Reliability design: every chunk carries a CRC-32, the receiver keeps a bitmap of what it has,
// and after any broken connection the sender asks for that bitmap and re-sends only what is missing.
import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'share_io.dart';
import 'share_models.dart';
import 'zsp_protocol.dart';

class _Job {
  _Job(this.file, this.index);
  final ShareFile file;
  final int index;
}

class ShareSender {
  ShareSender({
    required this.source,
    required this.deviceId,
    required this.deviceName,
    this.streams = Zsp.defaultStreams,
    this.chunk = Zsp.defaultChunk,
    this.maxRetries = 6,
    this.log,
  });

  final ShareSource source;
  final String deviceId;
  final String deviceName;
  final int streams;
  final int chunk;
  final int maxRetries;
  final void Function(String line)? log;

  final StreamController<ShareProgress> _prog =
      StreamController<ShareProgress>.broadcast();
  Stream<ShareProgress> get progress => _prog.stream;
  ShareProgress _last = const ShareProgress();
  ShareProgress get current => _last;

  final SpeedMeter _meter = SpeedMeter();
  bool _cancelled = false;
  Completer<void>? _pauseGate;
  _Conn? _conn;

  bool get paused => _pauseGate != null;

  void pause() {
    if (_pauseGate != null || _last.finished) return;
    _pauseGate = Completer<void>();
    _emit(_last.copy(phase: SharePhase.paused, speedBps: 0));
  }

  void resume() {
    final Completer<void>? g = _pauseGate;
    if (g == null) return;
    _pauseGate = null;
    _meter.reset(_last.doneBytes);
    _emit(_last.copy(phase: SharePhase.transferring));
    g.complete();
  }

  /// Stops the transfer. With [keepPartial] the receiver keeps what it has so a later try resumes.
  Future<void> cancel({bool keepPartial = false}) async {
    _cancelled = true;
    _pauseGate?.complete();
    _pauseGate = null;
    final _Conn? c = _conn;
    if (c != null) {
      try {
        c.control.add(
            zspJson(<String, Object?>{'t': 'cancel', 'keep': keepPartial}));
        await c.control.flush();
      } on Object {
        // Peer already gone.
      }
      c.destroy();
    }
  }

  void _emit(ShareProgress p) {
    _last = p;
    if (!_prog.isClosed) _prog.add(p);
  }

  /// Sends [files] to the receiver at [host]:[port]. Completes when the receiver confirmed every file.
  Future<void> send({
    required InternetAddress host,
    required int port,
    required String pin,
    required List<ShareFile> files,
  }) async {
    if (files.isEmpty) {
      throw const ShareException('protocol', 'nothing to send');
    }
    final int total = files.fold<int>(0, (int a, ShareFile f) => a + f.size);
    _emit(ShareProgress(
        phase: SharePhase.connecting,
        totalBytes: total,
        filesTotal: files.length));
    int attempt = 0;
    int lastDone = -1;
    while (true) {
      try {
        await _session(host, port, pin, files, total);
        _emit(_last.copy(
            phase: SharePhase.done,
            doneBytes: total,
            filesDone: files.length,
            speedBps: 0));
        return;
      } on ShareException catch (e) {
        if (_cancelled) {
          _emit(_last.copy(
              phase: SharePhase.cancelled,
              error: const ShareException('cancelled'),
              speedBps: 0));
          throw const ShareException('cancelled');
        }
        final bool progressed = _last.doneBytes > lastDone;
        lastDone = _last.doneBytes;
        if (progressed) {
          attempt = 0;
        } // making progress: the retry budget starts over
        if (!e.retryable || attempt >= maxRetries) {
          _emit(_last.copy(phase: SharePhase.failed, error: e, speedBps: 0));
          rethrow;
        }
        attempt++;
        log?.call('retry $attempt after $e');
        _emit(_last.copy(
            phase: SharePhase.connecting, retries: attempt, speedBps: 0));
        await Future<void>.delayed(
            Duration(milliseconds: min(4000, 400 * attempt * attempt)));
        if (_cancelled) {
          _emit(_last.copy(
              phase: SharePhase.cancelled,
              error: const ShareException('cancelled')));
          throw const ShareException('cancelled');
        }
      }
    }
  }

  // ------------------------------------------------------------ one session (connect .. allDone)

  Future<void> _session(InternetAddress host, int port, String pin,
      List<ShareFile> files, int total) async {
    final _Conn c = _Conn();
    _conn = c;
    try {
      // 1. control connection + authentication
      Socket sock;
      try {
        sock = await Socket.connect(host, port,
            timeout: const Duration(seconds: 8));
      } on SocketException catch (e) {
        throw ShareException('network', e.message);
      } on TimeoutException {
        throw const ShareException('timeout', 'connect');
      }
      c.control = sock;
      _tune(sock);
      final ZspReader r = ZspReader(sock);
      c.reader = r;
      _emit(_last.copy(phase: SharePhase.authenticating));

      final Uint8List nc = ZspAuth.nonce();
      sock.add(zspHello(Zsp.roleControl, <String, Object?>{
        'id': deviceId,
        'name': deviceName,
        'nc': ZspAuth.b64(nc),
        'v': Zsp.version,
      }));
      final Map<String, dynamic> ch =
          await _read(r, const Duration(seconds: 10));
      _throwIfErr(ch);
      if (ch['t'] != 'challenge') {
        throw const ShareException('protocol', 'no challenge');
      }
      final Uint8List ns = ZspAuth.unb64(ch['ns']);
      final String serverId = ch['id'] is String ? ch['id'] as String : '';
      final String serverName =
          ch['name'] is String ? ch['name'] as String : 'Phone';
      final Uint8List key = ZspAuth.pinKey(pin);
      sock.add(zspJson(<String, Object?>{
        't': 'auth',
        'mac':
            ZspAuth.b64(ZspAuth.clientProof(key, nc, ns, deviceId, serverId)),
      }));
      final Map<String, dynamic> ok =
          await _read(r, const Duration(seconds: 10));
      _throwIfErr(ok);
      if (ok['t'] != 'ok' ||
          !ZspAuth.same(ZspAuth.serverProof(key, nc, ns, deviceId, serverId),
              ZspAuth.unb64(ok['mac']))) {
        throw const ShareException('auth', 'receiver did not prove the PIN');
      }
      c.sid = ok['sid'] as String;
      c.sessionKey = ZspAuth.sessionKey(key, nc, ns);
      _emit(_last.copy(phase: SharePhase.waiting, peerName: serverName));

      // 2. offer
      final int useStreams = streams.clamp(1, Zsp.maxStreams);
      sock.add(zspJson(<String, Object?>{
        't': 'offer',
        'chunk': chunk,
        'streams': useStreams,
        'files': <Object?>[for (final ShareFile f in files) f.toJson()],
      }));

      // 3. control reader runs from now on and feeds [c]
      final Completer<void> finished = Completer<void>();
      final Completer<Map<String, dynamic>> accepted =
          Completer<Map<String, dynamic>>();
      c.accepted = accepted;
      c.finished = finished;
      // An error completed while nobody is listening yet must not become an "unhandled" error.
      accepted.future.ignore();
      finished.future.ignore();
      unawaited(_controlLoop(c, files, finished));

      final Map<String, dynamic> acc = await accepted.future.timeout(
          const Duration(minutes: 5),
          onTimeout: () =>
              throw const ShareException('timeout', 'receiver did not answer'));

      // 4. what is still missing
      c.havePerFile = _parseHave(acc, files);
      _rebuildQueue(c, files);
      c.baseBytes = _bytesHave(c, files);
      c.sentSinceBase = 0;
      _meter.reset(c.baseBytes);
      for (final ShareFile f in files) {
        if (f.chunkCount(chunk) == 0) {
          c.doneFiles.add(f.id);
        } // empty files are finished by the receiver
      }
      _publish(c, files, total);

      // 5. data streams
      c.workers = <Future<void>>[];
      c.startWorkers = () {
        if (c.queue.isEmpty) return;
        while (c.workers.length < min(useStreams, max(1, c.queue.length)) &&
            !c.closed) {
          c.workers.add(_worker(c, files, total, c.workers.length));
        }
      };
      c.startWorkers();

      // 6. wait for allDone / failure while recovering broken data streams
      int lastBase = c.baseBytes;
      int stalls = 0;
      while (!finished.isCompleted) {
        final Object? res = await Future.any<Object?>(<Future<Object?>>[
          finished.future.then<Object?>(
              (_) => 'done'), // a control failure is rethrown here
          c.workerFailure.future,
          Future<Object?>.delayed(
              const Duration(milliseconds: 250), () => 'tick'),
        ]);
        if (_cancelled) throw const ShareException('cancelled');
        if (res == 'done') break;
        if (res is ShareException) {
          // A broken stream is repaired; anything else (unreadable file, refusal ...) is final.
          if (!res.retryable) throw res;
          await _recover(c, files, total, useStreams);
          if (c.baseBytes > lastBase) {
            lastBase = c.baseBytes;
            stalls = 0;
          } else if (++stalls >= 5) {
            throw const ShareException('network', 'transfer stalled');
          }
        }
        _publish(c, files, total);
      }
      await finished.future; // rethrows a control failure
    } finally {
      c.destroy();
      if (identical(_conn, c)) _conn = null;
    }
  }

  void _tune(Socket s) {
    // A write that fails after the peer vanished reports through `done`; it must never go unhandled.
    s.done.ignore();
    try {
      s.setOption(SocketOption.tcpNoDelay, true);
    } on Object {
      // Optional.
    }
  }

  Future<Map<String, dynamic>> _read(ZspReader r, Duration t) async {
    try {
      return await r.readJson().timeout(t);
    } on TimeoutException {
      throw const ShareException('timeout', 'no answer');
    } on ZspEof {
      throw const ShareException('network', 'connection closed');
    } on SocketException catch (e) {
      throw ShareException('network', e.message);
    }
  }

  void _throwIfErr(Map<String, dynamic> m) {
    if (m['t'] == 'err') {
      final String code = (m['code'] as String?) ?? 'protocol';
      throw ShareException(code == 'auth' ? 'auth' : code);
    }
    if (m['t'] == 'reject') {
      final String why = (m['reason'] as String?) ?? 'declined';
      throw ShareException(why == 'space' ? 'space' : 'rejected', why);
    }
  }

  Map<int, ChunkMap> _parseHave(Map<String, dynamic> m, List<ShareFile> files) {
    final Map<int, ChunkMap> out = <int, ChunkMap>{};
    for (final ShareFile f in files) {
      out[f.id] = ChunkMap(f.chunkCount(chunk));
    }
    final Object? list = m['files'];
    if (list is List) {
      for (final Object? e in list) {
        if (e is Map<String, dynamic> &&
            e['id'] is int &&
            out.containsKey(e['id'])) {
          final ShareFile f =
              files.firstWhere((ShareFile x) => x.id == e['id']);
          out[f.id] =
              ChunkMap.fromBytes(f.chunkCount(chunk), ZspAuth.unb64(e['have']));
        }
      }
    }
    return out;
  }

  int _bytesHave(_Conn c, List<ShareFile> files) {
    int n = 0;
    for (final ShareFile f in files) {
      final ChunkMap? m = c.havePerFile[f.id];
      if (m == null) continue;
      for (int i = 0; i < m.count; i++) {
        if (m.has(i)) n += f.chunkLength(i, chunk);
      }
    }
    return n;
  }

  void _rebuildQueue(_Conn c, List<ShareFile> files) {
    c.queue.clear();
    for (final ShareFile f in files) {
      final ChunkMap m = c.havePerFile[f.id]!;
      for (int i = 0; i < m.count; i++) {
        if (!m.has(i)) c.queue.add(_Job(f, i));
      }
    }
  }

  void _publish(_Conn c, List<ShareFile> files, int total) {
    final int done = min(total, c.baseBytes + c.sentSinceBase);
    final double bps = _meter.update(done);
    _emit(_last.copy(
      phase: paused ? SharePhase.paused : SharePhase.transferring,
      doneBytes: done,
      totalBytes: total,
      speedBps: paused ? 0 : bps,
      filesDone: c.doneFiles.length,
      filesTotal: files.length,
      currentName: c.currentName.isEmpty ? _last.currentName : c.currentName,
      streams: c.liveWorkers,
    ));
  }

  // ------------------------------------------------------------ control messages

  Future<void> _controlLoop(
      _Conn c, List<ShareFile> files, Completer<void> finished) async {
    try {
      while (true) {
        final Map<String, dynamic> m = await c.reader.readJson();
        switch (m['t']) {
          case 'accept':
            if (!c.accepted.isCompleted) c.accepted.complete(m);
          case 'reject':
          case 'err':
            try {
              _throwIfErr(m);
            } on ShareException catch (e) {
              if (!c.accepted.isCompleted) c.accepted.completeError(e);
              if (!finished.isCompleted) finished.completeError(e);
              return;
            }
          case 'have':
            c.haveReply?.complete(m);
          case 'fileDone':
            final Object? id = m['id'];
            if (id is int) c.doneFiles.add(id);
          case 'nak':
            final Object? id = m['id'], ci = m['chunk'];
            if (id is int && ci is int) {
              final ShareFile? f = files.cast<ShareFile?>().firstWhere(
                  (ShareFile? x) => x!.id == id,
                  orElse: () => null);
              if (f != null && ci >= 0 && ci < f.chunkCount(chunk)) {
                c.queue.addFirst(_Job(f, ci));
                c.wake();
                c.startWorkers();
              }
            }
          case 'allDone':
            if (!finished.isCompleted) finished.complete();
            return;
          case 'cancel':
            if (!finished.isCompleted) {
              finished.completeError(
                  const ShareException('cancelled', 'receiver cancelled'));
            }
            return;
          default:
            break;
        }
      }
    } on ZspEof {
      if (!finished.isCompleted) {
        finished
            .completeError(const ShareException('network', 'connection lost'));
      }
      if (!c.accepted.isCompleted) {
        c.accepted
            .completeError(const ShareException('network', 'connection lost'));
      }
    } on SocketException catch (e) {
      if (!finished.isCompleted) {
        finished.completeError(ShareException('network', e.message));
      }
      if (!c.accepted.isCompleted) {
        c.accepted.completeError(ShareException('network', e.message));
      }
    } on ShareException catch (e) {
      if (!finished.isCompleted) finished.completeError(e);
      if (!c.accepted.isCompleted) c.accepted.completeError(e);
    }
  }

  // ------------------------------------------------------------ data streams

  Future<void> _worker(
      _Conn c, List<ShareFile> files, int total, int idx) async {
    c.liveWorkers++;
    Socket? sock;
    final Map<int, ShareReadHandle> handles = <int, ShareReadHandle>{};
    final List<Uint8List> bufs = <Uint8List>[
      Uint8List(chunk),
      Uint8List(chunk)
    ];
    final Uint8List header = Uint8List(Zsp.frameHeader);
    try {
      sock = await Socket.connect(c.control.remoteAddress, c.control.remotePort,
          timeout: const Duration(seconds: 8));
      c.dataSockets.add(sock);
      _tune(sock);
      final ZspReader dr = ZspReader(sock);
      sock.add(zspHello(Zsp.roleData, <String, Object?>{
        'sid': c.sid,
        'idx': idx,
        'mac': ZspAuth.b64(ZspAuth.dataProof(c.sessionKey, c.sid, idx)),
      }));
      final int ack = await dr.readU8().timeout(const Duration(seconds: 8));
      if (ack != 1) {
        throw const ShareException('network', 'data stream refused');
      }

      int flip = 0;
      Future<_Loaded?> load(_Job? j) async {
        if (j == null) return null;
        ShareReadHandle? h = handles[j.file.id];
        h ??= handles[j.file.id] = await source.open(j.file);
        final int len = j.file.chunkLength(j.index, chunk);
        final Uint8List b = bufs[flip];
        flip ^= 1;
        await h.readAt(j.index * chunk, b, len);
        return _Loaded(j, b, len);
      }

      Future<_Job?> next() async {
        while (!c.closed) {
          final Completer<void>? g = _pauseGate;
          if (g != null) {
            await g.future;
            continue;
          }
          if (c.queue.isNotEmpty) return c.queue.removeFirst();
          // Nothing to send right now: wait (a "nak" or a recovery may add jobs again).
          await c.waitForWork();
        }
        return null;
      }

      Future<_Loaded?> pending = next().then(load)..ignore();
      while (!c.closed) {
        final _Loaded? cur = await pending;
        if (cur == null) break;
        pending = next().then(load)
          ..ignore(); // read the next chunk while this one is on the wire
        putU32(header, 0, cur.job.file.id);
        putU32(header, 4, cur.job.index);
        putU32(header, 8, cur.len);
        putU32(header, 12, Crc32.of(cur.buf, 0, cur.len));
        c.currentName = cur.job.file.name;
        sock.add(header);
        sock.add(Uint8List.sublistView(cur.buf, 0, cur.len));
        await sock.flush();
        c.sentSinceBase += cur.len;
        _publish(c, files, total);
      }
    } on ShareException catch (e) {
      if (!c.closed && !c.workerFailure.isCompleted) {
        c.workerFailure.complete(e);
      }
    } on SocketException catch (e) {
      if (!c.closed && !c.workerFailure.isCompleted) {
        c.workerFailure.complete(ShareException('network', e.message));
      }
    } on TimeoutException {
      if (!c.closed && !c.workerFailure.isCompleted) {
        c.workerFailure.complete(const ShareException('timeout'));
      }
    } on ZspEof {
      if (!c.closed && !c.workerFailure.isCompleted) {
        c.workerFailure
            .complete(const ShareException('network', 'stream closed'));
      }
    } finally {
      c.liveWorkers--;
      for (final ShareReadHandle h in handles.values) {
        await h.close();
      }
      sock?.destroy();
      if (sock != null) c.dataSockets.remove(sock);
    }
  }

  /// A data stream broke: close all data streams, ask the receiver what it really has, re-queue the rest.
  Future<void> _recover(
      _Conn c, List<ShareFile> files, int total, int useStreams) async {
    log?.call('recovering data streams');
    c.closed = true; // makes workers leave their loops
    c.wake();
    for (final Socket s in c.dataSockets.toList()) {
      s.destroy();
    }
    await Future.wait<void>(
        c.workers.map((Future<void> w) => w.catchError((Object _) {})));
    c.workers = <Future<void>>[];
    c.closed = false;
    c.haveReply = Completer<Map<String, dynamic>>();
    c.control.add(zspJson(<String, Object?>{'t': 'sync'}));
    final Map<String, dynamic> have = await c.haveReply!.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw const ShareException('timeout', 'sync'));
    c.haveReply = null;
    c.havePerFile = _parseHave(have, files);
    _rebuildQueue(c, files);
    c.baseBytes = _bytesHave(c, files);
    c.sentSinceBase = 0;
    _meter.reset(c.baseBytes);
    c.workerFailure = Completer<Object?>();
    c.startWorkers();
  }
}

class _Loaded {
  _Loaded(this.job, this.buf, this.len);
  final _Job job;
  final Uint8List buf;
  final int len;
}

class _Conn {
  late Socket control;
  late ZspReader reader;
  late String sid;
  late Uint8List sessionKey;
  late Completer<Map<String, dynamic>> accepted;
  late Completer<void> finished;
  Completer<Map<String, dynamic>>? haveReply;
  Completer<Object?> workerFailure = Completer<Object?>();
  final Queue<_Job> queue = Queue<_Job>();
  final Set<int> doneFiles = <int>{};
  final Set<Socket> dataSockets = <Socket>{};
  Map<int, ChunkMap> havePerFile = <int, ChunkMap>{};
  List<Future<void>> workers = <Future<void>>[];
  void Function() startWorkers = () {};
  int baseBytes = 0;
  int sentSinceBase = 0;
  int liveWorkers = 0;
  String currentName = '';
  bool closed = false;
  Completer<void>? _work;

  Future<void> waitForWork() {
    _work ??= Completer<void>();
    return _work!.future
        .timeout(const Duration(milliseconds: 300), onTimeout: () {});
  }

  void wake() {
    final Completer<void>? w = _work;
    _work = null;
    if (w != null && !w.isCompleted) w.complete();
  }

  void destroy() {
    closed = true;
    wake();
    for (final Socket s in dataSockets.toList()) {
      s.destroy();
    }
    try {
      control.destroy();
    } on Object {
      // Never connected.
    }
  }
}
