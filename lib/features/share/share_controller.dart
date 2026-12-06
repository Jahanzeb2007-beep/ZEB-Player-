// ZEB Share - ties the engines, discovery and the Android side together for the screen.
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/stability/ignored_error.dart';
import 'share_discovery.dart';
import 'share_io.dart';
import 'share_models.dart';
import 'share_native.dart';
import 'share_receiver.dart';
import 'share_sender.dart';
import 'zsp_protocol.dart';

class ShareController extends ChangeNotifier {
  static const MethodChannel _media = MethodChannel('zeb/media');

  String deviceId = '';
  String deviceName = 'ZEB phone';
  final List<ShareFile> files = <ShareFile>[];
  int _nextId = 0;

  final ShareDiscovery _disc = ShareDiscovery();
  List<ShareDevice> devices = <ShareDevice>[];
  List<P2pPeer> peers = <P2pPeer>[];
  P2pState? p2p;
  bool searching = false;
  bool directBusy = false;

  ShareSender? _tx;
  ShareReceiver? _rx;
  bool receiving = false;
  String pin = '';
  int port = 0;
  List<String> addresses = <String>[];
  ShareProgress? progress;
  bool get busy =>
      progress != null &&
      !progress!.finished &&
      progress!.phase != SharePhase.idle;

  ShareOffer? pendingOffer;
  Completer<bool>? _offerAnswer;

  StreamSubscription<List<ShareDevice>>? _devSub;
  StreamSubscription<List<P2pPeer>>? _peerSub;
  StreamSubscription<P2pState>? _stateSub;
  StreamSubscription<ShareProgress>? _progSub;
  DateTime _lastNote = DateTime.fromMillisecondsSinceEpoch(0);
  bool _disposed = false;

  Future<void> init() async {
    ShareNative.init();
    deviceName = await ShareNative.deviceName();
    final SharedPreferences p = await SharedPreferences.getInstance();
    String? id = p.getString('zeb_share_id');
    if (id == null || id.length < 8) {
      final Random r = Random.secure();
      id = List<String>.generate(12, (_) => r.nextInt(36).toRadixString(36))
          .join();
      await p.setString('zeb_share_id', id);
    }
    deviceId = id;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  // ------------------------------------------------------------ choosing files

  Future<void> pick(String kind) async {
    try {
      final List<Map<dynamic, dynamic>>? rows = await _media
          .invokeListMethod<Map<dynamic, dynamic>>(
              'pickMedia', <String, Object?>{'kind': kind});
      await addPicked(<({String uri, String name})>[
        for (final Map<dynamic, dynamic> r
            in rows ?? const <Map<dynamic, dynamic>>[])
          if (r['uri'] is String)
            (uri: r['uri'] as String, name: (r['name'] as String?) ?? 'file'),
      ]);
    } on PlatformException catch (e) {
      ignoredError('share.pick', e);
    }
  }

  Future<void> addPicked(List<({String uri, String name})> items) async {
    for (final ({String uri, String name}) it in items) {
      if (files.any((ShareFile f) => f.uri == it.uri)) continue;
      try {
        files.add(await ShareNative.open(_nextId++, it.uri, it.name));
      } on Object catch (e) {
        ignoredError('share.open', e);
      }
    }
    _notify();
  }

  void removeFile(ShareFile f) {
    files.remove(f);
    _notify();
  }

  int get totalBytes => files.fold<int>(0, (int a, ShareFile f) => a + f.size);

  // ------------------------------------------------------------ sender side

  Future<void> startSearching() async {
    if (searching) return;
    searching = true;
    await _disc.listen(selfId: deviceId);
    _devSub = _disc.devices.listen((List<ShareDevice> l) {
      devices = l;
      _notify();
    });
    addresses = await ShareDiscovery.localAddresses();
    _notify();
  }

  Future<void> startDirect({required bool asReceiver}) async {
    directBusy = true;
    _notify();
    _peerSub ??= ShareNative.peers.listen((List<P2pPeer> l) {
      peers = l;
      _notify();
    });
    _stateSub ??= ShareNative.p2pState.listen((P2pState s) {
      p2p = s;
      if (s.connected && !s.isOwner && s.ownerAddress.isNotEmpty) {
        final ShareDevice d = ShareDevice(
          id: 'direct',
          name: peers.isNotEmpty ? peers.first.name : 'Direct',
          address: InternetAddress(s.ownerAddress),
          port: Zsp.port,
        );
        if (!devices.contains(d)) devices = <ShareDevice>[d, ...devices];
      }
      _notify();
    });
    await ShareNative.p2pStart(receiver: asReceiver);
    directBusy = false;
    _notify();
  }

  Future<void> connectPeer(P2pPeer p) async {
    directBusy = true;
    _notify();
    await ShareNative.p2pConnect(p.address);
    directBusy = false;
    _notify();
  }

  Future<void> send(ShareDevice to, String pinText) async {
    if (busy || files.isEmpty) return;
    final ShareSender tx = ShareSender(
        source: const FileShareSource(),
        deviceId: deviceId,
        deviceName: deviceName);
    _tx = tx;
    progress = const ShareProgress(phase: SharePhase.connecting);
    _progSub = tx.progress.listen(_onProgress);
    await ShareNative.locks(true);
    await ShareNative.service('start', title: 'ZEB Share', text: deviceName);
    try {
      await tx.send(
          host: to.address,
          port: to.port,
          pin: pinText.trim(),
          files: List<ShareFile>.of(files));
    } on ShareException catch (e) {
      ignoredError('share.send', e);
    } on Object catch (e) {
      ignoredError('share.send.unexpected', e);
      progress = (progress ?? const ShareProgress())
          .copy(phase: SharePhase.failed, error: ShareException('io', '$e'));
    } finally {
      await _progSub?.cancel();
      _progSub = null;
      if (tx.current.phase == SharePhase.done) await ShareNative.releaseReads();
      progress = tx.current;
      _tx = null;
      await ShareNative.locks(false);
      await ShareNative.service('stop');
      _notify();
    }
  }

  void pauseResume() {
    final ShareSender? tx = _tx;
    if (tx == null) return;
    if (tx.paused) {
      tx.resume();
    } else {
      tx.pause();
    }
  }

  Future<void> cancel() async {
    await _tx?.cancel();
    await _rx?.cancelCurrent();
  }

  void clearFinished() {
    if (progress != null && progress!.finished) {
      progress = null;
      _notify();
    }
  }

  // ------------------------------------------------------------ receiver side

  Future<void> startReceiving({required bool direct}) async {
    if (receiving) return;
    pin = ZspAuth.newPin();
    final ShareReceiver rx = ShareReceiver(
      sink: const NativeShareSink(),
      deviceId: deviceId,
      deviceName: deviceName,
      pin: pin,
      onOffer: _askUser,
    );
    _rx = rx;
    port = await rx.start();
    _progSub = rx.progress.listen(_onProgress);
    await _disc.advertise(id: deviceId, name: deviceName, port: port);
    addresses = await ShareDiscovery.localAddresses();
    await ShareNative.locks(true);
    await ShareNative.service('start', title: 'ZEB Share', text: deviceName);
    receiving = true;
    _notify();
    if (direct) await startDirect(asReceiver: true);
  }

  Future<void> stopReceiving() async {
    receiving = false;
    _offerAnswer?.complete(false);
    await _progSub?.cancel();
    _progSub = null;
    await _rx?.stop();
    _rx = null;
    await ShareNative.p2pStop();
    await ShareNative.locks(false);
    await ShareNative.service('stop');
    progress = null;
    pendingOffer = null;
    _notify();
  }

  Future<bool> _askUser(ShareOffer o) {
    pendingOffer = o;
    _offerAnswer = Completer<bool>();
    _notify();
    return _offerAnswer!.future;
  }

  void answerOffer(bool accept) {
    pendingOffer = null;
    _offerAnswer?.complete(accept);
    _offerAnswer = null;
    _notify();
  }

  // ------------------------------------------------------------ shared

  void _onProgress(ShareProgress p) {
    progress = p;
    _notify();
    final DateTime now = DateTime.now();
    if (!p.finished && now.difference(_lastNote).inMilliseconds >= 1000) {
      _lastNote = now;
      unawaited(ShareNative.service('update',
          title: 'ZEB Share',
          text: '${p.filesDone}/${p.filesTotal}',
          progress: (p.fraction * 1000).round(),
          max: 1000));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _devSub?.cancel();
    _peerSub?.cancel();
    _stateSub?.cancel();
    _progSub?.cancel();
    unawaited(_tx?.cancel());
    unawaited(_rx?.stop());
    unawaited(_disc.stop());
    unawaited(ShareNative.p2pStop());
    unawaited(ShareNative.locks(false));
    unawaited(ShareNative.service('stop'));
    unawaited(ShareNative.releaseReads());
    super.dispose();
  }
}
