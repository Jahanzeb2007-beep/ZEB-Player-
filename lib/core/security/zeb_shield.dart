import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../stability/zeb_log.dart';

/// ZEB Shield - the app checks ITSELF, offline, at most once every 24 hours (so the battery is not used).
///
/// What it really does (and what it cannot do):
///  * Looks through the app's OWN private folders (never the user's videos / music / photos) for files that
///    must not be there: programs and code (ELF, DEX, APK/JAR, shell scripts, .exe/.bat ...) that something
///    dropped into the app's data. In the cache/temp folder they are moved to a quarantine folder.
///    In documents/support folders they are only REPORTED (a plugin may legitimately keep a library there).
///  * NEVER touches the vault / hidden files (owner rule: hidden files are never deleted or moved).
///  * Looks for warning signs on the phone: rooted device, Frida / Xposed hooks. These are reported only.
///  * Writes one short report (last result in SharedPreferences + a line in the health log).
///
/// What it cannot do: it is not an antivirus engine. It cannot see other apps, cannot remove malware that sits
/// outside this app, and a determined attacker who controls the phone can switch any app-side check off.
/// It runs only while the app process is alive (no background service, so no extra battery drain).
class ShieldFinding {
  const ShieldFinding(this.path, this.kind, this.action);
  final String path;
  final String
  kind; // e.g. "ELF program", "DEX code", "shell script", "dangerous file type"
  final String action; // "quarantined" | "reported"

  Map<String, Object?> toJson() => <String, Object?>{
    'path': path,
    'kind': kind,
    'action': action,
  };
  static ShieldFinding fromJson(Map<String, Object?> j) =>
      ShieldFinding('${j['path']}', '${j['kind']}', '${j['action']}');
}

class ShieldReport {
  const ShieldReport({
    required this.at,
    required this.scanned,
    required this.findings,
    required this.signals,
    required this.limited,
  });
  final DateTime at;
  final int scanned;
  final List<ShieldFinding> findings;
  final List<String> signals;
  final bool limited; // true when the scan stopped early (time or file limit)

  bool get clean => findings.isEmpty;

  Map<String, Object?> toJson() => <String, Object?>{
    'at': at.millisecondsSinceEpoch,
    'scanned': scanned,
    'limited': limited,
    'findings': findings.map((ShieldFinding f) => f.toJson()).toList(),
    'signals': signals,
  };

  static ShieldReport fromJson(Map<String, Object?> j) => ShieldReport(
    at: DateTime.fromMillisecondsSinceEpoch((j['at'] as num?)?.toInt() ?? 0),
    scanned: (j['scanned'] as num?)?.toInt() ?? 0,
    limited: j['limited'] == true,
    findings: ((j['findings'] as List<dynamic>?) ?? <dynamic>[])
        .map(
          (dynamic e) => ShieldFinding.fromJson(
            (e as Map<dynamic, dynamic>).cast<String, Object?>(),
          ),
        )
        .toList(),
    signals: ((j['signals'] as List<dynamic>?) ?? <dynamic>[])
        .map((dynamic e) => '$e')
        .toList(),
  );

  String summary() => clean
      ? 'Shield: clean ($scanned files checked${signals.isEmpty ? '' : ', ${signals.length} warning sign(s)'})'
      : 'Shield: ${findings.length} suspicious file(s) found in $scanned files';
}

/// One folder to scan and what to do with a suspicious file found in it.
class ShieldRoot {
  const ShieldRoot(this.dir, {required this.quarantine});
  final Directory dir;
  final bool quarantine;
}

class ZebShield {
  ZebShield._();

  static const Duration interval = Duration(hours: 24);
  static const String _lastKey = 'zeb_shield_last';
  static const String _reportKey = 'zeb_shield_report';
  static const int maxFiles = 20000;
  static const Duration maxTime = Duration(seconds: 12);
  static bool _running = false;
  static Timer? _timer;

  static const Set<String> _badExt = <String>{
    'apk',
    'dex',
    'jar',
    'so',
    'sh',
    'exe',
    'bat',
    'cmd',
    'scr',
    'vbs',
    'ps1',
    'msi',
    'dll',
    'elf',
    'bin',
  };
  // Folder names the shield never enters (owner rule: vault and hidden files are never touched).
  static const List<String> _neverEnter = <String>[
    'vault',
    'hidden',
    'zeb_quarantine',
  ];

  /// True when 24 hours have passed since the last scan (or there never was one).
  static bool shouldRun(DateTime? last, DateTime now) =>
      last == null || now.difference(last) >= interval;

  /// Call once at start-up. Scans now if 24 h have passed, and then re-checks every hour (a cheap
  /// date comparison) so a phone that keeps the app alive for days is still scanned once a day.
  static void start() {
    _timer?.cancel();
    unawaited(maybeRun());
    _timer = Timer.periodic(
      const Duration(hours: 1),
      (_) => unawaited(maybeRun()),
    );
  }

  static Future<ShieldReport?> lastReport() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final String? s = p.getString(_reportKey);
      if (s == null) return null;
      return ShieldReport.fromJson(
        (jsonDecode(s) as Map<dynamic, dynamic>).cast<String, Object?>(),
      );
    } on Object {
      return null;
    }
  }

  /// Runs the scan if due (or [force]). Never throws. Returns null when it was not due.
  static Future<ShieldReport?> maybeRun({
    bool force = false,
    DateTime? now,
    List<ShieldRoot>? roots,
    Directory? quarantineDir,
  }) async {
    if (_running) return null;
    _running = true;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final DateTime t = now ?? DateTime.now();
      final int? lastMs = p.getInt(_lastKey);
      final DateTime? last = lastMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastMs);
      if (!force && !shouldRun(last, t)) return null;
      final Directory q =
          quarantineDir ??
          Directory(
            '${(await getApplicationSupportDirectory()).path}/zeb_quarantine',
          );
      final List<ShieldRoot> r = roots ?? await _defaultRoots();
      final ShieldReport rep = await scan(roots: r, quarantine: q, now: t);
      await p.setInt(_lastKey, t.millisecondsSinceEpoch);
      await p.setString(_reportKey, jsonEncode(rep.toJson()));
      await ZebLog.add('shield', detail: rep.summary());
      return rep;
    } on Object catch (e) {
      debugPrint('ZEB shield: $e');
      return null;
    } finally {
      _running = false;
    }
  }

  static Future<List<ShieldRoot>> _defaultRoots() async {
    final List<ShieldRoot> out = <ShieldRoot>[];
    try {
      out.add(ShieldRoot(await getTemporaryDirectory(), quarantine: true));
    } on Object {
      /* not available */
    }
    try {
      out.add(
        ShieldRoot(await getApplicationDocumentsDirectory(), quarantine: false),
      );
    } on Object {
      /* not available */
    }
    try {
      out.add(
        ShieldRoot(await getApplicationSupportDirectory(), quarantine: false),
      );
    } on Object {
      /* not available */
    }
    return out;
  }

  /// The scan itself (public so it can be tested). Looks at file ends and first bytes only; reads no content.
  static Future<ShieldReport> scan({
    required List<ShieldRoot> roots,
    required Directory quarantine,
    DateTime? now,
    Future<List<String>> Function()? signals,
  }) async {
    final Stopwatch sw = Stopwatch()..start();
    final List<ShieldFinding> found = <ShieldFinding>[];
    int scanned = 0;
    bool limited = false;
    final Set<String> seen = <String>{};

    for (final ShieldRoot root in roots) {
      if (!await root.dir.exists()) continue;
      try {
        await for (final FileSystemEntity e in root.dir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (e is! File) continue;
          if (_inNeverEnter(e.path)) continue;
          if (!seen.add(e.path)) continue;
          scanned++;
          if (scanned >= maxFiles || sw.elapsed > maxTime) {
            limited = true;
            break;
          }
          if (scanned % 200 == 0)
            await Future<void>.delayed(Duration.zero); // let the UI breathe
          final String? kind = await _suspicious(e);
          if (kind == null) continue;
          String action = 'reported';
          if (root.quarantine) {
            try {
              action = await _quarantine(e, quarantine)
                  ? 'quarantined'
                  : 'reported';
            } on Object {
              action = 'reported';
            }
          }
          found.add(ShieldFinding(e.path, kind, action));
        }
      } on Object {
        /* a folder vanished or is not readable: skip it */
      }
      if (limited) break;
    }

    List<String> sig = <String>[];
    try {
      sig = await (signals ?? _signals)();
    } on Object {
      /* signals are optional */
    }
    return ShieldReport(
      at: now ?? DateTime.now(),
      scanned: scanned,
      findings: found,
      signals: sig,
      limited: limited,
    );
  }

  static bool _inNeverEnter(String path) {
    final List<String> parts = path
        .replaceAll('\\', '/')
        .toLowerCase()
        .split('/');
    // every folder name on the way (not the file name itself)
    for (int i = 0; i < parts.length - 1; i++) {
      for (final String n in _neverEnter) {
        if (parts[i].contains(n)) return true;
      }
    }
    return false;
  }

  static Future<String?> _suspicious(File f) async {
    final String name = f.path.split(RegExp(r'[\\/]')).last.toLowerCase();
    final int dot = name.lastIndexOf('.');
    final String ext = dot < 0 ? '' : name.substring(dot + 1);
    final String? byExt = _badExt.contains(ext)
        ? 'dangerous file type (.$ext)'
        : null;
    RandomAccessFile? raf;
    try {
      raf = await f.open();
      final List<int> h = await raf.read(8);
      if (h.length >= 4) {
        if (h[0] == 0x7F && h[1] == 0x45 && h[2] == 0x4C && h[3] == 0x46)
          return 'ELF program / native library';
        if (h[0] == 0x64 && h[1] == 0x65 && h[2] == 0x78 && h[3] == 0x0A)
          return 'DEX (Android code)';
        if (h[0] == 0x23 && h[1] == 0x21) return 'script with a #! start line';
        if (h[0] == 0x4D && h[1] == 0x5A) return 'Windows program (MZ)';
        // ZIP that is really an APK/JAR hiding under another name
        if (h[0] == 0x50 &&
            h[1] == 0x4B &&
            h[2] == 0x03 &&
            h[3] == 0x04 &&
            (ext == 'apk' || ext == 'jar'))
          return 'APK/JAR package';
      }
    } on Object {
      /* unreadable: ignore */
    } finally {
      try {
        await raf?.close();
      } on Object {
        /* ignore */
      }
    }
    return byExt;
  }

  static Future<bool> _quarantine(File f, Directory q) async {
    await q.create(recursive: true);
    final String base = f.path.split(RegExp(r'[\\/]')).last;
    final String target =
        '${q.path}/${DateTime.now().millisecondsSinceEpoch}_$base.quarantined';
    try {
      await f.rename(target);
    } on FileSystemException {
      await f.copy(target); // rename fails across volumes
      await f.delete();
    }
    return true;
  }

  static Future<List<String>> _signals() async {
    final List<String> out = <String>[];
    const List<String> suPaths = <String>[
      '/system/bin/su',
      '/system/xbin/su',
      '/sbin/su',
      '/system/su',
      '/data/local/xbin/su',
      '/data/local/bin/su',
      '/su/bin/su',
      '/data/adb/magisk',
      '/sbin/.magisk',
    ];
    for (final String s in suPaths) {
      try {
        if (await File(s).exists() || await Directory(s).exists()) {
          out.add(
            'rooted device (found $s): other apps with root can read this app\'s data',
          );
          break;
        }
      } on Object {
        /* ignore */
      }
    }
    try {
      final File maps = File('/proc/self/maps');
      if (await maps.exists()) {
        final String m = (await maps.readAsString()).toLowerCase();
        if (m.contains('frida') || m.contains('gadget'))
          out.add('Frida-style hooking library is loaded in this app');
        if (m.contains('xposed') ||
            m.contains('lsposed') ||
            m.contains('substrate'))
          out.add(
            'Xposed/Substrate-style hooking framework is loaded in this app',
          );
      }
    } on Object {
      /* ignore */
    }
    try {
      final Socket s = await Socket.connect(
        '127.0.0.1',
        27042,
        timeout: const Duration(milliseconds: 300),
      );
      s.destroy();
      out.add('a Frida server is listening on this phone (port 27042)');
    } on Object {
      /* nothing listening: good */
    }
    return out;
  }
}
