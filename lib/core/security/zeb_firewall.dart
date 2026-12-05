import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../stability/zeb_log.dart';
import 'zeb_firewall_native.dart';
import 'zeb_firewall_rules.dart';
import '../stability/ignored_error.dart';

/// The answer of [ZebFirewall.checkUrl].
class FwResult {
  const FwResult(this.code);
  final int code;
  bool get allowed => code == FwCode.allowed;
  String get reason => FwCode.text(code);
}

/// ZEB Firewall (software side) - honest description.
///
/// What it is: an address gate (Rust, with a pure-Dart twin), a file-header scanner (C, with a Dart
/// twin), a phone probe (C) that tells how hard the checks may work on THIS phone, and a guard on
/// every Dart-level web connection the app opens.
///
/// Three kinds of checking, all inside the running app (no background service, no wake-ups):
///  1. LIGHT watch   - tiny and always on while the app is open (every 15-30 min by phone class):
///                     is the guard still installed, does the native engine still agree with the
///                     reference rules (4-sample self-test).
///  2. DEEP scan     - once every 24 h, with or without internet: full self-test + a look at the first
///                     bytes of files in the app's cache/temp folders. REPORT ONLY, nothing is moved
///                     or deleted (the quarantine job belongs to ZebShield). Skipped when the battery
///                     is very low. Sized by phone class so a small phone is never slowed down.
///  3. NET check     - when the app opens web connections: a stronger check right then (full
///                     self-test, burst and bad-certificate counters), at most once per 5-20 min.
///
/// What it cannot do (so nobody is misled): it sees only connections made through dart:io (casting,
/// link checks, playlists). Video decoders (libVLC, mpv, ExoPlayer) open their own sockets, which no
/// Dart code can see; those links are checked by StreamSecurity before they are handed over.
/// It is not a network-level (VPN-style) firewall and it is not a hardware firewall.
class ZebFirewall {
  ZebFirewall._();

  /// V6: fewer false alarms (spaces in paths, normal logins, long signed links, zip/html in the cache
  /// are no longer treated as trouble) and more real checks (hidden IPv4 inside IPv6, wildcard-DNS
  /// names, fake hosts, database/admin ports).
  static const String version = 'v6';

  static const String _prefLastDeep = 'zeb_fw_last_deep';
  static const String _prefReport = 'zeb_fw_report';

  static bool _started = false;
  static bool _nativeDisabled = false;
  static Timer? _lightTimer;
  static Timer? _deepTimer;
  static bool _deepRunning = false;
  static DateTime _lastAdvanced = DateTime.fromMillisecondsSinceEpoch(0);
  static DateTime _windowStart = DateTime.now();
  static int _windowClients = 0;

  static int clientsOpened = 0;
  static int badCertificates = 0;
  static int blockedChecks = 0;
  static FwProbe? profile;

  static bool get usingRust =>
      !_nativeDisabled && (ZebFwNative.instance?.hasRust ?? false);
  static bool get usingC =>
      !_nativeDisabled && (ZebFwNative.instance?.hasC ?? false);

  // ------------------------------------------------------------------ the gate

  /// May this address be opened? Use [allowLan] for casting to a TV on the home network.
  static FwResult checkUrl(String url, {bool allowLan = false}) {
    int code;
    try {
      if (ZebFwRules.hasBadChars(url)) {
        code = FwCode.badChars;
      } else {
        int? native;
        if (!_nativeDisabled)
          native = ZebFwNative.instance?.checkUrl(url, allowLan);
        code = native ?? ZebFwRules.checkUrl(url, allowLan: allowLan);
      }
    } on Object catch (_) {
      code = ZebFwRules.checkUrl(url, allowLan: allowLan);
    }
    if (code != FwCode.allowed) blockedChecks++;
    return FwResult(code);
  }

  /// Class of the first bytes of a file (0 = clean). Uses C when present, Dart otherwise.
  static int scanHeader(Uint8List head) {
    try {
      if (!_nativeDisabled) {
        final n = ZebFwNative.instance?.scanBytes(head);
        if (n != null) return n;
      }
    } on Object catch (caught) {
      ignoredError('zeb_firewall.scanHeader', caught);
    }
    return ZebFwRules.scanBytes(head);
  }

  // ------------------------------------------------------------------ start

  /// Call as early as possible (it only swaps one settings object, no work).
  static void installGuard() {
    try {
      final current = HttpOverrides.current;
      if (current is ZebHttpOverrides) return;
      HttpOverrides.global = ZebHttpOverrides(current);
    } on Object catch (e) {
      debugPrint('ZEB firewall guard: $e');
    }
  }

  /// Starts the three kinds of checking. Safe to call twice. Never throws.
  static Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      installGuard();
      await _refreshProfile();
      _lightTimer?.cancel();
      _lightTimer = Timer.periodic(
        Duration(minutes: _lightMinutes()),
        (_) => unawaited(_lightTick()),
      );
      unawaited(_scheduleDeep());
      unawaited(
        ZebLog.add(
          'firewall-start',
          engine: '${usingRust ? 'rust' : 'dart'}+${usingC ? 'c' : 'dart'}',
          detail: 'tier ${profile?.tier ?? 1}',
        ),
      );
    } on Object catch (e) {
      debugPrint('ZEB firewall start: $e');
    }
  }

  static int get _tier => profile?.tier ?? 1;
  static int _lightMinutes() => _tier == 0 ? 30 : (_tier == 1 ? 20 : 15);
  static int _advancedMinutes() => _tier == 0 ? 20 : (_tier == 1 ? 10 : 5);
  static int _maxFiles() => _tier == 0 ? 300 : (_tier == 1 ? 1000 : 3000);
  static bool get _batteryVeryLow {
    final b = profile?.battery ?? -1;
    return b >= 0 && b <= 15;
  }

  static Future<void> _refreshProfile() async {
    try {
      final p = ZebFwNative.instance?.probe();
      if (p != null) profile = p;
    } on Object catch (caught) {
      ignoredError('zeb_firewall._refreshProfile', caught);
    }
  }

  // ------------------------------------------------------------------ 1. light watch

  static Future<void> _lightTick() async {
    try {
      installGuard(); // a plugin may have replaced the settings object
      await _refreshProfile();
      if (!_selfTest(full: false)) {
        _nativeDisabled = true;
        unawaited(
          ZebLog.add(
            'firewall-selftest',
            engine: 'native',
            detail: 'mismatch, using Dart rules',
          ),
        );
      }
    } on Object catch (caught) {
      ignoredError('zeb_firewall._lightTick', caught);
    }
  }

  // ------------------------------------------------------------------ 2. deep scan (24 h)

  static Future<void> _scheduleDeep() async {
    try {
      final p = await SharedPreferences.getInstance();
      final last = p.getInt(_prefLastDeep) ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - last;
      const day = 24 * 60 * 60 * 1000;
      var wait = Duration(milliseconds: age >= day ? 0 : day - age);
      if (wait < const Duration(seconds: 45))
        wait = const Duration(seconds: 45);
      _deepTimer?.cancel();
      _deepTimer = Timer(wait, () => unawaited(_deepThenReschedule()));
    } on Object catch (caught) {
      ignoredError('zeb_firewall._scheduleDeep', caught);
    }
  }

  static Future<void> _deepThenReschedule() async {
    await runDeepScan();
    _deepTimer?.cancel();
    _deepTimer = Timer(
      const Duration(hours: 24),
      () => unawaited(_deepThenReschedule()),
    );
  }

  /// The strong check. Public so an owner screen or a test can start it by hand.
  static Future<void> runDeepScan() async {
    if (_deepRunning) return;
    _deepRunning = true;
    final sw = Stopwatch()..start();
    var scanned = 0;
    final findings = <String>[];
    var skipped = '';
    try {
      installGuard();
      await _refreshProfile();
      final selfOk = _selfTest(full: true);
      if (!selfOk) {
        _nativeDisabled = true;
        unawaited(
          ZebLog.add(
            'firewall-selftest',
            engine: 'native',
            detail: 'mismatch in deep scan',
          ),
        );
      }
      if (_batteryVeryLow) {
        skipped = 'battery low, file look skipped';
      } else {
        final limit = _maxFiles();
        final dirs = <Directory>[];
        try {
          dirs.add(await getTemporaryDirectory());
        } on Object catch (caught) {
          ignoredError('zeb_firewall.runDeepScan', caught);
        }
        for (final dir in dirs) {
          if (scanned >= limit) break;
          if (!await dir.exists()) continue;
          try {
            await for (final e in dir.list(
              recursive: true,
              followLinks: false,
            )) {
              if (scanned >= limit) break;
              if (e is! File) continue;
              final name = e.uri.pathSegments.isEmpty
                  ? ''
                  : e.uri.pathSegments.last;
              if (name.startsWith('.'))
                continue; // hidden files are never touched
              scanned++;
              if (scanned % 25 == 0)
                await Future<void>.delayed(Duration.zero); // stay light
              try {
                final raf = await e.open();
                final Uint8List head = await raf
                    .read(16)
                    .whenComplete(raf.close);
                final kind = scanHeader(head);
                // V6: only real program code in the cache is worth a finding. A zip or an html page
                // there is normal (subtitles, guides, cached pages); a zip is reported only if it is an .apk.
                final lower = name.toLowerCase();
                final worrying =
                    kind == 1 ||
                    kind == 2 ||
                    kind == 4 ||
                    kind == 5 ||
                    kind == 6 ||
                    (kind == 3 && lower.endsWith('.apk'));
                if (worrying && findings.length < 20) {
                  findings.add('${ZebFwRules.scanKind(kind)}: $name');
                }
              } on Object catch (caught) {
                ignoredError('zeb_firewall.runDeepScan', caught);
              }
            }
          } on Object catch (caught) {
            ignoredError('zeb_firewall.runDeepScan', caught);
          }
        }
      }
      final report = <String, Object?>{
        'at': DateTime.now().millisecondsSinceEpoch,
        'version': version,
        'selfTestOk': selfOk,
        'rust': usingRust,
        'c': usingC,
        'tier': _tier,
        'scanned': scanned,
        'findings': findings,
        'skipped': skipped,
        'badCertificates': badCertificates,
        'blockedChecks': blockedChecks,
        'ms': sw.elapsedMilliseconds,
      };
      final p = await SharedPreferences.getInstance();
      await p.setString(_prefReport, jsonEncode(report));
      await p.setInt(_prefLastDeep, DateTime.now().millisecondsSinceEpoch);
      unawaited(
        ZebLog.add(
          'firewall-deep',
          engine: '${usingRust ? 'rust' : 'dart'}+${usingC ? 'c' : 'dart'}',
          detail:
              'files $scanned, found ${findings.length}, ${sw.elapsedMilliseconds} ms',
        ),
      );
    } on Object catch (e) {
      debugPrint('ZEB firewall deep scan: $e');
    } finally {
      _deepRunning = false;
    }
  }

  /// The last deep-scan report as text, or an empty string if none ran yet.
  static Future<String> lastReport() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getString(_prefReport) ?? '';
    } on Object catch (_) {
      return '';
    }
  }

  // ------------------------------------------------------------------ 3. net check

  /// Called by the guard each time the app opens a web client.
  static void noteNetworkUse() {
    try {
      clientsOpened++;
      final now = DateTime.now();
      if (now.difference(_windowStart).inSeconds >= 60) {
        _windowStart = now;
        _windowClients = 0;
      }
      _windowClients++;
      if (_windowClients == 200) {
        unawaited(
          ZebLog.add('firewall-burst', detail: '200 web clients in one minute'),
        );
      }
      if (now.difference(_lastAdvanced) >=
          Duration(minutes: _advancedMinutes())) {
        _lastAdvanced = now;
        // Two seconds later, so the connection that triggered it is never delayed.
        unawaited(
          Future<void>.delayed(const Duration(seconds: 2), _advancedCheck),
        );
      }
    } on Object catch (caught) {
      ignoredError('zeb_firewall.noteNetworkUse', caught);
    }
  }

  static void noteBadCertificate() {
    badCertificates++;
  }

  static Future<void> _advancedCheck() async {
    try {
      installGuard();
      final ok = _selfTest(full: true);
      if (!ok) {
        _nativeDisabled = true;
        unawaited(
          ZebLog.add(
            'firewall-selftest',
            engine: 'native',
            detail: 'mismatch on net check',
          ),
        );
      }
      unawaited(
        ZebLog.add(
          'firewall-net',
          engine: usingRust ? 'rust' : 'dart',
          detail:
              'clients $clientsOpened, bad certs $badCertificates, blocked $blockedChecks',
        ),
      );
    } on Object catch (caught) {
      ignoredError('zeb_firewall._advancedCheck', caught);
    }
  }

  // ------------------------------------------------------------------ self-test

  /// Compares the active engine with the Dart reference. false = they disagree.
  static bool _selfTest({required bool full}) {
    try {
      const list = ZebFwRules.vectors;
      final count = full ? list.length : 4;
      final step = full ? 1 : (list.length ~/ 4);
      for (var k = 0; k < count; k++) {
        final v = list[(k * step) % list.length];
        final reference =
            ZebFwRules.checkUrl(v.url, allowLan: v.allowLan) == FwCode.allowed;
        if (reference != v.mustAllow)
          return false; // the reference list itself must be right
        if (!_nativeDisabled) {
          final n = ZebFwNative.instance?.checkUrl(v.url, v.allowLan);
          if (n != null && ((n == FwCode.allowed) != v.mustAllow)) return false;
        }
      }
      if (!_nativeDisabled) {
        final elf = Uint8List.fromList(<int>[0x7f, 0x45, 0x4c, 0x46, 2, 1, 1]);
        final mp4 = Uint8List.fromList(<int>[
          0,
          0,
          0,
          0x18,
          0x66,
          0x74,
          0x79,
          0x70,
        ]);
        final a = ZebFwNative.instance?.scanBytes(elf);
        final b = ZebFwNative.instance?.scanBytes(mp4);
        if (a != null && a != 1) return false;
        if (b != null && b != 0) return false;
      }
      return true;
    } on Object catch (_) {
      return false;
    }
  }
}

/// Sits under every `HttpClient` the app creates. It never blocks or changes a request. It
///  * counts web clients and bad certificates (to see bursts and trouble),
///  * keeps the safe default that a bad certificate is refused (only when no other overrides
///    were installed before, so another component's own setting is never replaced),
///  * wakes the NET check when the internet is actually being used.
class ZebHttpOverrides extends HttpOverrides {
  ZebHttpOverrides(this._previous);
  final HttpOverrides? _previous;

  static bool _busy = false;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    // zeb-ignore: factory: the caller owns and closes this client
    // If the previous settings object itself calls HttpClient(), do not loop back into ourselves.
    if (_busy) return super.createHttpClient(context);
    _busy = true;
    try {
      final prev = _previous;
      final HttpClient client = prev != null
          ? prev.createHttpClient(context)
          : super.createHttpClient(context);
      if (prev == null) {
        client.badCertificateCallback =
            (X509Certificate cert, String host, int port) {
              ZebFirewall.noteBadCertificate();
              return false;
            };
      }
      ZebFirewall.noteNetworkUse();
      return client;
    } finally {
      _busy = false;
    }
  }
}
