// ZEB Share - bridge to the Android side (ShareNative.kt, channel "zeb/share").
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../core/stability/ignored_error.dart';
import 'share_io.dart';
import 'share_models.dart';
import 'zsp_protocol.dart';

class P2pPeer {
  const P2pPeer(this.name, this.address, this.status);
  final String name;
  final String address;
  final int status; // 3 = available
}

class P2pState {
  const P2pState(
      {required this.connected,
      required this.isOwner,
      required this.ownerAddress});
  final bool connected;
  final bool isOwner;
  final String ownerAddress;
}

class ShareNative {
  ShareNative._();

  static const MethodChannel _ch = MethodChannel('zeb/share');
  static bool _ready = false;
  static final StreamController<List<P2pPeer>> _peers =
      StreamController<List<P2pPeer>>.broadcast();
  static final StreamController<P2pState> _state =
      StreamController<P2pState>.broadcast();

  static Stream<List<P2pPeer>> get peers => _peers.stream;
  static Stream<P2pState> get p2pState => _state.stream;

  static void init() {
    if (_ready) return;
    _ready = true;
    _ch.setMethodCallHandler((MethodCall c) async {
      try {
        if (c.method == 'p2pPeers' && c.arguments is List) {
          _peers.add(<P2pPeer>[
            for (final Object? e in c.arguments as List<Object?>)
              if (e is Map)
                P2pPeer('${e['name']}', '${e['address']}',
                    (e['status'] as int?) ?? 0),
          ]);
        } else if (c.method == 'p2pState' && c.arguments is Map) {
          final Map<Object?, Object?> m = c.arguments as Map<Object?, Object?>;
          _state.add(P2pState(
            connected: m['connected'] == true,
            isOwner: m['isOwner'] == true,
            ownerAddress: '${m['ownerAddress'] ?? ''}',
          ));
        }
      } on Object catch (e) {
        ignoredError('share_native.callback', e);
      }
      return null;
    });
  }

  static Future<T?> _call<T>(String m, [Map<String, Object?>? a]) async {
    try {
      return await _ch.invokeMethod<T>(m, a);
    } on MissingPluginException {
      return null; // not Android (tests, desktop)
    }
  }

  static Future<String> deviceName() async =>
      (await _call<String>('deviceName')) ?? 'ZEB phone';

  static Future<int?> freeSpace() async {
    final int? v = await _call<int>('freeSpace');
    return (v == null || v < 0) ? null : v;
  }

  static Future<void> locks(bool on) =>
      _call<void>('locks', <String, Object?>{'on': on});

  static Future<void> service(String action,
          {String title = 'ZEB Share',
          String text = '',
          int progress = 0,
          int max = 0}) =>
      _call<void>('service', <String, Object?>{
        'action': action,
        'title': title,
        'text': text,
        'progress': progress,
        'max': max
      });

  /// Turns picked content:// items into files the sender can read without copying them.
  static Future<ShareFile> open(int id, String uri, String fallbackName) async {
    final Map<Object?, Object?>? m = await _call<Map<Object?, Object?>>(
        'openRead', <String, Object?>{'uri': uri});
    if (m == null) throw const ShareException('io', 'cannot open file');
    return ShareFile(
      id: id,
      name: ZspNames.safe('${m['name'] ?? fallbackName}'),
      size: (m['size'] as num?)?.toInt() ?? 0,
      mime: '${m['mime'] ?? 'application/octet-stream'}',
      mtimeMs: (m['mtime'] as num?)?.toInt() ?? 0,
      path: '${m['path']}',
      uri: uri,
    );
  }

  static Future<void> releaseReads() => _call<void>('releaseReads');

  static Future<bool> p2pStart({required bool receiver}) async {
    try {
      return (await _call<bool>(
              'p2pStart', <String, Object?>{'receiver': receiver})) ??
          false;
    } on PlatformException catch (e) {
      ignoredError('share_native.p2pStart', e);
      return false;
    }
  }

  static Future<void> p2pDiscover() async {
    try {
      await _call<bool>('p2pDiscover');
    } on PlatformException catch (e) {
      ignoredError('share_native.p2pDiscover', e);
    }
  }

  static Future<bool> p2pConnect(String address) async {
    try {
      return (await _call<bool>(
              'p2pConnect', <String, Object?>{'address': address})) ??
          false;
    } on PlatformException catch (e) {
      ignoredError('share_native.p2pConnect', e);
      return false;
    }
  }

  static Future<void> p2pStop() => _call<void>('p2pStop');

  // ---- used by NativeShareSink
  static Future<Map<Object?, Object?>?> openSink(String name, String mime) =>
      _call<Map<Object?, Object?>>(
          'openSink', <String, Object?>{'name': name, 'mime': mime});

  static Future<String> finishSink(String token, int mtimeMs) async =>
      (await _call<String>(
          'finishSink', <String, Object?>{'token': token, 'mtime': mtimeMs})) ??
      '';

  static Future<void> abortSink(String token) =>
      _call<void>('abortSink', <String, Object?>{'token': token});
}

/// Receiver storage on Android: the file is created straight in the gallery (MediaStore on
/// Android 10+, the Movies/Music/Pictures/Download "ZEB Share" folder before that) and written
/// in place, so there is no second copy and no waiting at the end.
/// Resume after the app was closed is not offered here (a retry inside one session always works).
class NativeShareSink implements ShareSink {
  const NativeShareSink();

  @override
  Future<int?> freeBytes() => ShareNative.freeSpace();

  @override
  Future<ShareSinkFile> begin(ShareFile f,
      {required String senderId, required int chunkCount}) async {
    final Map<Object?, Object?>? m = await ShareNative.openSink(f.name, f.mime);
    if (m == null) throw const ShareException('io', 'storage unavailable');
    final String token = '${m['token']}';
    try {
      final RandomAccessFile raf =
          await File('${m['path']}').open(mode: FileMode.append);
      if (f.size > 0) {
        try {
          await raf.truncate(f.size);
        } on Object catch (e) {
          ignoredError('native_sink.preallocate', e);
        }
      }
      return _NativeSinkFile(f, token, '${m['name'] ?? f.name}', raf);
    } on FileSystemException catch (e) {
      await ShareNative.abortSink(token);
      throw ShareException('io', e.osError?.message ?? e.message);
    }
  }
}

class _NativeSinkFile implements ShareSinkFile {
  _NativeSinkFile(this._file, this._token, this._name, this._raf);
  final ShareFile _file;
  final String _token;
  final String _name;
  final RandomAccessFile _raf;
  final ShareLock _lock = ShareLock();
  bool _closed = false;

  @override
  Uint8List? get resumeBitmap => null;

  @override
  String get savedName => _name;

  @override
  Future<void> writeAt(int offset, Uint8List data, int len) =>
      _lock.run<void>(() async {
        if (_closed) throw const ShareException('io', 'file already closed');
        await _raf.setPosition(offset);
        await _raf.writeFrom(data, 0, len);
      });

  @override
  Future<void> saveProgress(Uint8List bitmap) async {}

  Future<void> _close() => _lock.run<void>(() async {
        if (_closed) return;
        _closed = true;
        try {
          await _raf.flush();
          await _raf.close();
        } on Object catch (e) {
          ignoredError('native_sink.close', e);
        }
      });

  @override
  Future<String> finish() async {
    await _close();
    return ShareNative.finishSink(_token, _file.mtimeMs);
  }

  @override
  Future<void> abort({required bool keepPartial}) async {
    await _close();
    await ShareNative.abortSink(
        _token); // a half file in the gallery is worse than none
  }
}
