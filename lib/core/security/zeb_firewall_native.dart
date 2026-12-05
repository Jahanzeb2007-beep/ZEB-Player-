import 'dart:ffi' as ffi;
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import '../stability/ignored_error.dart';

/// What the C probe learned about this phone (read once, cheap).
class FwProbe {
  const FwProbe({
    required this.sdk,
    required this.cores,
    required this.ramMb,
    required this.battery,
    required this.is64,
    required this.tier,
    required this.abi,
  });
  final int sdk; // Android API level, 0 = unknown
  final int cores;
  final int ramMb; // 0 = unknown
  final int battery; // 0..100, -1 = unknown
  final bool is64;
  final int tier; // 0 low, 1 mid, 2 high: how hard the scans may work
  final String abi;
}

final class _ZebProbe extends ffi.Struct {
  @ffi.Int32()
  external int sdkLevel;
  @ffi.Int32()
  external int cpuCores;
  @ffi.Int32()
  external int ramMb;
  @ffi.Int32()
  external int batteryPct;
  @ffi.Int32()
  external int is64bit;
  @ffi.Int32()
  external int tier;
  @ffi.Array(16)
  external ffi.Array<ffi.Uint8> abi;
}

typedef _VerC = ffi.Int32 Function();
typedef _VerD = int Function();
typedef _ProbeC = ffi.Int32 Function(ffi.Pointer<_ZebProbe>);
typedef _ProbeD = int Function(ffi.Pointer<_ZebProbe>);
typedef _ScanC = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.Size);
typedef _ScanD = int Function(ffi.Pointer<ffi.Uint8>, int);
typedef _CheckC = ffi.Int32 Function(ffi.Pointer<Utf8>, ffi.Int32);
typedef _CheckD = int Function(ffi.Pointer<Utf8>, int);

/// Loads the two native libraries of the ZEB Firewall:
///  * libzebfw_c.so    (C):    device probe + byte scanner
///  * libzebfw_rust.so (Rust): address rule engine
/// Each one is optional. If a library is missing, has the wrong version or fails to load, that part
/// is simply null and the pure-Dart twin is used. Nothing here can stop the app from starting.
class ZebFwNative {
  ZebFwNative._(this._probe, this._scan, this._check);

  final _ProbeD? _probe;
  final _ScanD? _scan;
  final _CheckD? _check;

  /// ABI of libzebfw_c.so (unchanged in V6).
  static const int abiVersion = 1;

  /// ABI of libzebfw_rust.so. V6 changed the rules, so the version is 2: an old (V1) library is
  /// refused at load time and the identical Dart rules are used until the library is rebuilt.
  static const int rustAbiVersion = 2;
  static ZebFwNative? _instance;
  static bool _tried = false;

  static ZebFwNative? get instance {
    if (!_tried) {
      _tried = true;
      try {
        _instance = _load();
      } on Object catch (_) {
        _instance = null;
      }
    }
    return _instance;
  }

  bool get hasC => _probe != null && _scan != null;
  bool get hasRust => _check != null;

  static ZebFwNative? _load() {
    if (!Platform.isAndroid) return null;
    _ProbeD? probe;
    _ScanD? scan;
    _CheckD? check;
    try {
      final lib = ffi.DynamicLibrary.open('libzebfw_c.so');
      final ver = lib.lookupFunction<_VerC, _VerD>('zebfw_abi_version');
      if (ver() == abiVersion) {
        probe = lib.lookupFunction<_ProbeC, _ProbeD>('zebfw_probe');
        scan = lib.lookupFunction<_ScanC, _ScanD>('zebfw_scan_bytes');
      }
    } on Object catch (caught) {
      ignoredError('zeb_firewall_native._load', caught);
    }
    try {
      final lib = ffi.DynamicLibrary.open('libzebfw_rust.so');
      final ver = lib.lookupFunction<_VerC, _VerD>('zebfw_rs_abi_version');
      if (ver() == rustAbiVersion) {
        check = lib.lookupFunction<_CheckC, _CheckD>('zebfw_rs_check_url');
      }
    } on Object catch (caught) {
      ignoredError('zeb_firewall_native._load', caught);
    }
    if (probe == null && scan == null && check == null) return null;
    return ZebFwNative._(probe, scan, check);
  }

  FwProbe? probe() {
    final f = _probe;
    if (f == null) return null;
    final ptr = calloc<_ZebProbe>();
    try {
      if (f(ptr) != 0) return null;
      final r = ptr.ref;
      final chars = <int>[];
      for (var i = 0; i < 16; i++) {
        final ch = r.abi[i];
        if (ch == 0) break;
        chars.add(ch);
      }
      return FwProbe(
        sdk: r.sdkLevel,
        cores: r.cpuCores,
        ramMb: r.ramMb,
        battery: r.batteryPct,
        is64: r.is64bit == 1,
        tier: r.tier,
        abi: chars.isEmpty ? 'unknown' : String.fromCharCodes(chars),
      );
    } finally {
      calloc.free(ptr);
    }
  }

  /// null = the C library is not available.
  int? scanBytes(Uint8List bytes) {
    final f = _scan;
    if (f == null) return null;
    if (bytes.isEmpty) return 0;
    final p = calloc<ffi.Uint8>(bytes.length);
    try {
      p.asTypedList(bytes.length).setAll(0, bytes);
      return f(p, bytes.length);
    } finally {
      calloc.free(p);
    }
  }

  /// null = the Rust library is not available. The caller must already have refused addresses with
  /// spaces / control characters (a NUL byte would cut the text short on the native side).
  int? checkUrl(String url, bool allowLan) {
    final f = _check;
    if (f == null) return null;
    final p = url.toNativeUtf8(allocator: calloc);
    try {
      return f(p, allowLan ? 1 : 0);
    } finally {
      calloc.free(p);
    }
  }
}
