// ZEB Share - receiving side. Pure Dart.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'share_io.dart';
import 'share_models.dart';
import 'zsp_protocol.dart';

class _FileState {
  _FileState(this.file, this.sink, this.map);
  final ShareFile file;
  final ShareSinkFile sink;
  final ChunkMap map;
  bool finishing = false;
  bool done = false;
  String savedTo = '';
}

class _Session {
  _Session({
    required this.socket,
    required this.reader,
    required this.sid,
    required this.sessionKey,
    required this.senderId,
    required this.senderName,
    required this.address,
  });

  final Socket socket;
  final ZspReader reader;
  final String sid;
  final Uint8List sessionKey;
  final String senderId;
  final String senderName;
  final InternetAddress address;

  ShareOffer? offer;
  final Map<int, _FileState> files = <int, _FileState>{};
  final Set<Socket> dataSockets = <Socket>{};
  int doneBytes = 0;
  int totalBytes = 0;
  int filesDone = 0;
  bool ended = false;
  bool allDoneSent = false;
  Completer<void>? idle;

  void send(Map<String, Object?> m) {
    if (ended && !allDoneSent) return;
    try {
      socket.add(zspJson(m));
    } on Object {
      // Peer is gone; the control loop will notice.
    }
  }
}

class ShareReceiver {
  ShareReceiver({
    required this.sink,
    required this.deviceId,
    required this.deviceName,
    String? pin,
    this.onOffer,
    this.log,
  }) : pin = pin ?? ZspAuth.newPin();

  final ShareSink sink;
  final String deviceId;
  final String deviceName;
  final String pin;

  /// Called when a sender wants to send files. Return false to refuse. Null = always accept.
  Future<bool> Function(ShareOffer offer)? onOffer;
  final void Function(String line)? log;

  final StreamController<ShareProgress> _prog =
      StreamController<ShareProgress>.broadcast();
  Stream<ShareProgress> get progress => _prog.stream;
  ShareProgress _last = const ShareProgress();
  ShareProgress get current => _last;

  ServerSocket? _server;
  int get port => _server?.port ?? 0;

  _Session? _session;
  final Map<String, ({int fails, DateTime until})> _guard =
      <String, ({int fails, DateTime until})>{};
  final SpeedMeter _meter = SpeedMeter();
  Timer? _ticker;

  Future<int> start({int port = Zsp.port, InternetAddress? bindAddress}) async {
    final InternetAddress addr = bindAddress ?? InternetAddress.anyIPv4;
    try {
      _server = await ServerSocket.bind(addr, port);
    } on SocketException {
      _server = await ServerSocket.bind(addr, 0);
    }
    _server!.listen(_onSocket,
        onError: (Object e) => log?.call('server error: $e'));
    _ticker = Timer.periodic(const Duration(seconds: 2), (_) => _saveAll());
    _emit(const ShareProgress(phase: SharePhase.idle));
    return _server!.port;
  }

  Future<void> stop() async {
    _ticker?.cancel();
    final _Session? s = _session;
    if (s != null) {
      await _endSession(s, keepPartial: true, phase: SharePhase.cancelled);
    }
    await _server?.close();
    _server = null;
    await _prog.close();
  }

  /// Receiver user cancels the running transfer.
  Future<void> cancelCurrent({bool keepPartial = false}) async {
    final _Session? s = _session;
    if (s == null) return;
    s.send(<String, Object?>{'t': 'cancel'});
    await _endSession(s, keepPartial: keepPartial, phase: SharePhase.cancelled);
  }

  void _emit(ShareProgress p) {
    _last = p;
    if (!_prog.isClosed) _prog.add(p);
  }

  void _tick(_Session s, {String current = ''}) {
    final double bps = _meter.update(s.doneBytes);
    _emit(_last.copy(
      phase: SharePhase.transferring,
      doneBytes: s.doneBytes,
      totalBytes: s.totalBytes,
      speedBps: bps,
      filesDone: s.filesDone,
      filesTotal: s.files.length,
      currentName: current.isEmpty ? _last.currentName : current,
      streams: s.dataSockets.length,
    ));
  }

  // ------------------------------------------------------------ connections

  void _onSocket(Socket s) {
    _handle(s).catchError((Object e) {
      log?.call('connection closed: $e');
      s.destroy();
    });
  }

  Future<void> _handle(Socket s) async {
    s.done.ignore(); // see ShareSender._tune
    try {
      s.setOption(SocketOption.tcpNoDelay, true);
    } on Object {
      // Not fatal.
    }
    final ZspReader r = ZspReader(s);
    final Uint8List head =
        await r.readExact(5).timeout(const Duration(seconds: 10));
    for (int i = 0; i < 4; i++) {
      if (head[i] != Zsp.magic[i]) {
        s.destroy();
        return;
      }
    }
    final Map<String, dynamic> hello =
        await r.readJson().timeout(const Duration(seconds: 10));
    if (head[4] == Zsp.roleControl) {
      await _control(s, r, hello);
    } else if (head[4] == Zsp.roleData) {
      await _data(s, r, hello);
    } else {
      s.destroy();
    }
  }

  bool _locked(InternetAddress a) {
    final g = _guard[a.address];
    return g != null && g.fails >= 5 && DateTime.now().isBefore(g.until);
  }

  void _fail(InternetAddress a) {
    final g = _guard[a.address];
    final int n = (g?.fails ?? 0) + 1;
    _guard[a.address] =
        (fails: n, until: DateTime.now().add(const Duration(seconds: 60)));
  }

  Future<void> _control(
      Socket s, ZspReader r, Map<String, dynamic> hello) async {
    final InternetAddress peer = s.remoteAddress;
    Future<void> refuse(String code) async {
      try {
        s.add(zspJson(<String, Object?>{'t': 'err', 'code': code}));
        await s.flush();
      } on Object {
        // Ignore.
      }
      s.destroy();
    }

    if (_locked(peer)) return refuse('locked');
    final Object? cid = hello['id'], cname = hello['name'], nc = hello['nc'];
    if (cid is! String || cid.isEmpty || cid.length > 80 || nc is! String) {
      return refuse('protocol');
    }
    final Uint8List ncBytes = ZspAuth.unb64(nc);

    final _Session? old = _session;
    if (old != null && !old.ended) {
      if (old.senderId == cid) {
        await _endSession(old,
            keepPartial: true,
            phase: SharePhase.failed,
            err: const ShareException('network'));
      } else {
        return refuse('busy');
      }
    }

    final Uint8List ns = ZspAuth.nonce();
    s.add(zspJson(<String, Object?>{
      't': 'challenge',
      'ns': ZspAuth.b64(ns),
      'id': deviceId,
      'name': deviceName,
      'v': Zsp.version,
    }));
    final Map<String, dynamic> auth =
        await r.readJson().timeout(const Duration(seconds: 15));
    final Uint8List key = ZspAuth.pinKey(pin);
    final Uint8List expect =
        ZspAuth.clientProof(key, ncBytes, ns, cid, deviceId);
    if (auth['t'] != 'auth' ||
        !ZspAuth.same(expect, ZspAuth.unb64(auth['mac']))) {
      _fail(peer);
      return refuse('auth');
    }
    _guard.remove(peer.address);

    final String sid = ZspAuth.b64(ZspAuth.nonce().sublist(0, 9))
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), 'x');
    final Uint8List sk = ZspAuth.sessionKey(key, ncBytes, ns);
    final _Session session = _Session(
      socket: s,
      reader: r,
      sid: sid,
      sessionKey: sk,
      senderId: cid,
      senderName: cname is String ? cname : 'Phone',
      address: peer,
    );
    _session = session;
    s.add(zspJson(<String, Object?>{
      't': 'ok',
      'mac': ZspAuth.b64(ZspAuth.serverProof(key, ncBytes, ns, cid, deviceId)),
      'sid': sid,
    }));
    _meter.reset(0);
    _emit(
        ShareProgress(phase: SharePhase.waiting, peerName: session.senderName));

    try {
      while (!session.ended) {
        final Map<String, dynamic> m = await r.readJson();
        switch (m['t']) {
          case 'offer':
            await _onOffer(session, m);
          case 'sync':
            await _onSync(session);
          case 'cancel':
            await _endSession(session,
                keepPartial: m['keep'] == true,
                phase: SharePhase.cancelled,
                err: const ShareException('cancelled'));
          case 'bye':
            session.ended = true;
          default:
            break;
        }
      }
    } on ZspEof {
      if (!session.ended) {
        await _endSession(session,
            keepPartial: true,
            phase: SharePhase.failed,
            err: const ShareException('network', 'connection lost'));
      }
    } on ShareException catch (e) {
      if (!session.ended) {
        session.send(<String, Object?>{'t': 'err', 'code': e.code});
        await _endSession(session,
            keepPartial: true, phase: SharePhase.failed, err: e);
      }
    } on SocketException {
      if (!session.ended) {
        await _endSession(session,
            keepPartial: true,
            phase: SharePhase.failed,
            err: const ShareException('network', 'connection lost'));
      }
    }
  }

  // ------------------------------------------------------------ offer / sync

  Future<void> _onOffer(_Session s, Map<String, dynamic> m) async {
    if (s.offer != null) throw const ShareException('protocol', 'second offer');
    final Object? chunk = m['chunk'], streams = m['streams'], list = m['files'];
    if (chunk is! int || chunk < Zsp.minChunk || chunk > Zsp.maxChunk) {
      throw const ShareException('protocol', 'bad chunk size');
    }
    if (streams is! int || streams < 1 || streams > Zsp.maxStreams) {
      throw const ShareException('protocol', 'bad stream count');
    }
    if (list is! List || list.isEmpty || list.length > Zsp.maxFiles) {
      throw const ShareException('protocol', 'bad file list');
    }
    final List<ShareFile> files = <ShareFile>[];
    final Set<int> ids = <int>{};
    for (final Object? e in list) {
      if (e is! Map<String, dynamic>) {
        throw const ShareException('protocol', 'bad file entry');
      }
      final ShareFile f = ShareFile.fromJson(e);
      if (!ids.add(f.id)) {
        throw const ShareException('protocol', 'duplicate file id');
      }
      files.add(f);
    }
    final ShareOffer offer = ShareOffer(
      senderId: s.senderId,
      senderName: s.senderName,
      files: files,
      chunk: chunk,
      streams: streams,
    );

    bool ok = true;
    if (onOffer != null) ok = await onOffer!(offer);
    if (!ok) {
      s.send(<String, Object?>{'t': 'reject', 'reason': 'declined'});
      await _endSession(s,
          keepPartial: false,
          phase: SharePhase.cancelled,
          err: const ShareException('rejected'));
      return;
    }
    final int? free = await sink.freeBytes();
    if (free != null && offer.totalBytes > free) {
      s.send(<String, Object?>{'t': 'reject', 'reason': 'space'});
      await _endSession(s,
          keepPartial: false,
          phase: SharePhase.failed,
          err: const ShareException('space'));
      return;
    }

    s.offer = offer;
    s.totalBytes = offer.totalBytes;
    try {
      for (final ShareFile f in files) {
        final int n = f.chunkCount(chunk);
        final ShareSinkFile sf =
            await sink.begin(f, senderId: s.senderId, chunkCount: n);
        final Uint8List? resume = sf.resumeBitmap;
        final ChunkMap map =
            resume == null ? ChunkMap(n) : ChunkMap.fromBytes(n, resume);
        final _FileState st = _FileState(f, sf, map);
        s.files[f.id] = st;
        for (int i = 0; i < n; i++) {
          if (map.has(i)) s.doneBytes += f.chunkLength(i, chunk);
        }
      }
    } on ShareException catch (e) {
      s.send(<String, Object?>{'t': 'reject', 'reason': e.code});
      await _endSession(s,
          keepPartial: false, phase: SharePhase.failed, err: e);
      return;
    }

    s.send(<String, Object?>{
      't': 'accept',
      'files': <Object?>[
        for (final _FileState st in s.files.values)
          <String, Object?>{
            'id': st.file.id,
            'have': ZspAuth.b64(st.map.bytes)
          },
      ],
    });
    _meter.reset(s.doneBytes);
    _tick(s);
    // Empty files and files that were already complete need no data at all.
    for (final _FileState st in s.files.values.toList()) {
      if (st.map.complete) await _finishFile(s, st);
    }
  }

  Future<void> _onSync(_Session s) async {
    // The sender closed its data connections before asking; wait until all of them are drained.
    final DateTime end = DateTime.now().add(const Duration(seconds: 8));
    while (s.dataSockets.isNotEmpty && DateTime.now().isBefore(end)) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    for (final Socket d in s.dataSockets.toList()) {
      d.destroy();
    }
    await _saveAll();
    s.send(<String, Object?>{
      't': 'have',
      'files': <Object?>[
        for (final _FileState st in s.files.values)
          <String, Object?>{
            'id': st.file.id,
            'have': ZspAuth.b64(st.map.bytes)
          },
      ],
    });
  }

  // ------------------------------------------------------------ data

  Future<void> _data(
      Socket sock, ZspReader r, Map<String, dynamic> hello) async {
    final _Session? s = _session;
    final Object? sid = hello['sid'], idx = hello['idx'], mac = hello['mac'];
    if (s == null ||
        s.ended ||
        sid != s.sid ||
        idx is! int ||
        s.offer == null ||
        s.dataSockets.length > Zsp.maxStreams + 2) {
      sock.destroy();
      return;
    }
    if (!ZspAuth.same(
        ZspAuth.dataProof(s.sessionKey, s.sid, idx), ZspAuth.unb64(mac))) {
      _fail(sock.remoteAddress);
      sock.destroy();
      return;
    }
    s.dataSockets.add(sock);
    sock.add(<int>[1]);
    final ShareOffer offer = s.offer!;
    final Uint8List buf = Uint8List(offer.chunk);
    try {
      while (!s.ended) {
        final Uint8List h = await r.readExact(Zsp.frameHeader);
        final int fid = getU32(h, 0),
            ci = getU32(h, 4),
            len = getU32(h, 8),
            crc = getU32(h, 12);
        final _FileState? st = s.files[fid];
        if (st == null ||
            ci >= st.map.count ||
            len != st.file.chunkLength(ci, offer.chunk)) {
          throw const ShareException('protocol', 'bad frame');
        }
        await r.readInto(buf, 0, len);
        if (Crc32.of(buf, 0, len) != crc) {
          log?.call('crc mismatch file $fid chunk $ci');
          s.send(<String, Object?>{'t': 'nak', 'id': fid, 'chunk': ci});
          continue;
        }
        if (st.done || st.map.has(ci)) continue;
        await st.sink.writeAt(ci * offer.chunk, buf, len);
        if (st.map.has(ci)) continue; // another stream delivered it meanwhile
        st.map.set(ci);
        s.doneBytes += len;
        _tick(s, current: st.file.name);
        if (st.map.complete) await _finishFile(s, st);
      }
    } on ZspEof {
      // Normal when the sender closes its data connections.
    } on ShareException catch (e) {
      log?.call('data stream: $e');
    } on SocketException {
      // Connection dropped; the sender will sync.
    } finally {
      s.dataSockets.remove(sock);
      sock.destroy();
    }
  }

  Future<void> _finishFile(_Session s, _FileState st) async {
    if (st.finishing || st.done) return;
    st.finishing = true;
    try {
      st.savedTo = await st.sink.finish();
      st.done = true;
      s.filesDone++;
      s.send(<String, Object?>{
        't': 'fileDone',
        'id': st.file.id,
        'name': st.sink.savedName
      });
      _tick(s, current: st.file.name);
    } on Object catch (e) {
      log?.call('finish failed: $e');
      s.send(<String, Object?>{'t': 'err', 'code': 'io'});
      await _endSession(s,
          keepPartial: true,
          phase: SharePhase.failed,
          err: ShareException('io', e.toString()));
      return;
    }
    if (s.filesDone == s.files.length && !s.ended) {
      s.allDoneSent = true;
      s.send(<String, Object?>{'t': 'allDone'});
      s.ended = true;
      _emit(_last.copy(
        phase: SharePhase.done,
        doneBytes: s.totalBytes,
        totalBytes: s.totalBytes,
        filesDone: s.filesDone,
        filesTotal: s.files.length,
        speedBps: 0,
      ));
      _closeLater(s);
    }
  }

  void _closeLater(_Session s) {
    Timer(const Duration(seconds: 3), () {
      try {
        s.socket.destroy();
      } on Object {
        // Ignore.
      }
      for (final Socket d in s.dataSockets.toList()) {
        d.destroy();
      }
    });
  }

  Future<void> _saveAll() async {
    final _Session? s = _session;
    if (s == null || s.ended) return;
    for (final _FileState st in s.files.values) {
      if (!st.done && !st.finishing) {
        try {
          await st.sink.saveProgress(st.map.bytes);
        } on Object catch (e) {
          log?.call('save progress: $e');
        }
      }
    }
  }

  Future<void> _endSession(_Session s,
      {required bool keepPartial,
      required SharePhase phase,
      ShareException? err}) async {
    if (s.allDoneSent && s.ended) return;
    final bool wasEnded = s.ended;
    s.ended = true;
    for (final _FileState st in s.files.values) {
      if (st.done) continue;
      try {
        if (keepPartial) await st.sink.saveProgress(st.map.bytes);
        await st.sink.abort(keepPartial: keepPartial);
      } on Object catch (e) {
        log?.call('abort: $e');
      }
    }
    for (final Socket d in s.dataSockets.toList()) {
      d.destroy();
    }
    try {
      await s.socket.flush();
    } on Object {
      // Ignore.
    }
    s.socket.destroy();
    if (!wasEnded || phase != SharePhase.failed) {
      _emit(_last.copy(phase: phase, error: err, speedBps: 0));
    }
    if (_session == s) _session = null;
  }
}
