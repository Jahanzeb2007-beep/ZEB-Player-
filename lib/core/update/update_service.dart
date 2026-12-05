import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../stability/ignored_error.dart';

/// Where the app looks for a new version. The GitHub workflow publishes version.json and the APK
/// to this public release every time a signed release is built (see .github/workflows/android-build.yml).
const String kZebUpdateManifestUrl =
    'https://github.com/Jahanzeb2007-beep/zeb-player-info/releases/latest/download/version.json';

/// Only APK links on this account are accepted (a wrong link in version.json can never send users elsewhere).
const String kZebUpdateAllowedPrefix = 'https://github.com/Jahanzeb2007-beep/';

/// Set with --dart-define=ZEB_PLAY_BUILD=true for the Google Play bundle: Play does its own updates,
/// so the self-update feature is hidden there.
const bool kZebStoreBuild = bool.fromEnvironment('ZEB_PLAY_BUILD');

class ZebUpdateInfo {
  const ZebUpdateInfo({
    required this.versionName,
    required this.buildNumber,
    required this.apkUrl,
    required this.sha256,
    required this.notes,
    required this.sizeBytes,
  });

  final String versionName;
  final int buildNumber;
  final String apkUrl;
  final String sha256;
  final String notes;
  final int sizeBytes;

  static ZebUpdateInfo? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final String name = '${raw['versionName'] ?? ''}'.trim();
    final int build = int.tryParse('${raw['buildNumber'] ?? ''}') ?? 0;
    final String url = '${raw['apkUrl'] ?? ''}'.trim();
    final String hash = '${raw['sha256'] ?? ''}'.trim().toLowerCase();
    if (name.isEmpty || build <= 0 || url.isEmpty || hash.length != 64)
      return null;
    if (!url.startsWith(kZebUpdateAllowedPrefix)) return null;
    final Object? n = raw['notes'];
    final String notes = n is List
        ? n.map((Object? e) => '• $e').join('\n')
        : '${n ?? ''}'.trim();
    return ZebUpdateInfo(
      versionName: name,
      buildNumber: build,
      apkUrl: url,
      sha256: hash,
      notes: notes,
      sizeBytes: int.tryParse('${raw['sizeBytes'] ?? ''}') ?? 0,
    );
  }
}

enum ZebUpdateState {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  verifying,
  installing,
  needPermission,
  error,
}

enum ZebUpdateError { none, network, badFile, failed }

/// Checks for a new version, downloads the APK, verifies it (SHA-256) and hands it to Android's installer.
/// Android always asks the user before installing, and only accepts an APK signed with the SAME key.
class ZebUpdateService extends ChangeNotifier {
  ZebUpdateService._();
  static final ZebUpdateService instance = ZebUpdateService._();

  ZebUpdateState state = ZebUpdateState.idle;
  ZebUpdateError error = ZebUpdateError.none;
  ZebUpdateInfo? info;
  double progress = 0;
  String installedName = '';
  int installedBuild = 0;
  DateTime? lastChecked;
  bool _busy = false;

  bool get hasUpdate => info != null && info!.buildNumber > installedBuild;

  void _set(ZebUpdateState s, {ZebUpdateError e = ZebUpdateError.none}) {
    state = s;
    error = e;
    notifyListeners();
  }

  Future<void> loadInstalled() async {
    if (installedBuild > 0) return;
    try {
      final PackageInfo p = await PackageInfo.fromPlatform();
      installedName = p.version;
      installedBuild = int.tryParse(p.buildNumber) ?? 0;
      await _cleanOldApks();
    } on Object catch (caught) {
      ignoredError('update_service.loadInstalled', caught);
    }
  }

  /// Looks for a newer version. Never throws.
  Future<void> check() async {
    if (kZebStoreBuild || _busy) return;
    _busy = true;
    try {
      await loadInstalled();
      _set(ZebUpdateState.checking);
      final HttpClient client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8);
      try {
        final HttpClientRequest req = await client.getUrl(
          Uri.parse(kZebUpdateManifestUrl),
        );
        req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
        final HttpClientResponse res = await req.close().timeout(
          const Duration(seconds: 12),
        );
        if (res.statusCode != 200) {
          await res.drain<void>();
          _set(ZebUpdateState.error, e: ZebUpdateError.network);
          return;
        }
        final String body = await res
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 12));
        final ZebUpdateInfo? parsed = ZebUpdateInfo.tryParse(jsonDecode(body));
        lastChecked = DateTime.now();
        if (parsed != null && parsed.buildNumber > installedBuild) {
          info = parsed;
          _set(ZebUpdateState.available);
        } else {
          info = null;
          _set(ZebUpdateState.upToDate);
        }
      } finally {
        client.close(force: true);
      }
    } on SocketException {
      _set(ZebUpdateState.error, e: ZebUpdateError.network);
    } on TimeoutException {
      _set(ZebUpdateState.error, e: ZebUpdateError.network);
    } on HandshakeException {
      _set(ZebUpdateState.error, e: ZebUpdateError.network);
    } on HttpException {
      _set(ZebUpdateState.error, e: ZebUpdateError.network);
    } on Object catch (_) {
      _set(ZebUpdateState.error, e: ZebUpdateError.failed);
    } finally {
      _busy = false;
    }
  }

  /// Deletes downloaded update files that are not needed any more (an APK is 100 MB or more).
  /// Anything for a build that is already installed, and any half-finished download, goes.
  Future<void> _cleanOldApks({int? keepBuild}) async {
    try {
      final Directory dir = await getTemporaryDirectory();
      final RegExp name = RegExp(r'^zeb_player_(\d+)\.apk(\.part)?$');
      await for (final FileSystemEntity e in dir.list()) {
        if (e is! File) continue;
        final RegExpMatch? m = name.firstMatch(e.uri.pathSegments.last);
        if (m == null) continue;
        final int build = int.tryParse(m.group(1) ?? '') ?? 0;
        final bool partial = m.group(2) != null;
        final bool stale = build <= installedBuild;
        if (stale || (build != keepBuild && keepBuild != null) || partial) {
          try {
            await e.delete();
          } on Object catch (caught) {
            ignoredError('update_service.cleanOldApks', caught);
          }
        }
      }
    } on Object catch (caught) {
      ignoredError('update_service.cleanOldApks', caught);
    }
  }

  Future<File> _apkFile(ZebUpdateInfo i) async {
    final Directory dir = await getTemporaryDirectory();
    return File('${dir.path}/zeb_player_${i.buildNumber}.apk');
  }

  Future<bool> _hashOk(File f, String expected) async {
    try {
      final Digest d = await sha256.bind(f.openRead()).first;
      return d.toString().toLowerCase() == expected;
    } on Object catch (_) {
      return false;
    }
  }

  /// Downloads (if not already downloaded), verifies and opens the Android installer.
  Future<void> downloadAndInstall() async {
    final ZebUpdateInfo? i = info;
    if (i == null || _busy) return;
    _busy = true;
    try {
      await _cleanOldApks(keepBuild: i.buildNumber);
      final File apk = await _apkFile(i);
      bool have = await apk.exists() && await _hashOk(apk, i.sha256);
      if (!have) {
        progress = 0;
        _set(ZebUpdateState.downloading);
        final File part = File('${apk.path}.part');
        if (await part.exists()) await part.delete();
        final HttpClient client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 10);
        try {
          final HttpClientRequest req = await client.getUrl(
            Uri.parse(i.apkUrl),
          );
          final HttpClientResponse res = await req.close();
          if (res.statusCode != 200) {
            await res.drain<void>();
            _set(ZebUpdateState.error, e: ZebUpdateError.network);
            return;
          }
          final int total = res.contentLength > 0
              ? res.contentLength
              : i.sizeBytes;
          final IOSink sink = part.openWrite();
          int got = 0;
          DateTime lastTick = DateTime.now();
          try {
            await for (final List<int> chunk in res.timeout(
              const Duration(seconds: 30),
            )) {
              sink.add(chunk);
              got += chunk.length;
              if (total > 0 &&
                  DateTime.now().difference(lastTick).inMilliseconds > 120) {
                lastTick = DateTime.now();
                progress = (got / total).clamp(0.0, 1.0);
                notifyListeners();
              }
            }
          } finally {
            await sink.flush();
            await sink.close();
          }
        } finally {
          client.close(force: true);
        }
        progress = 1;
        _set(ZebUpdateState.verifying);
        if (!await _hashOk(part, i.sha256)) {
          try {
            await part.delete();
          } on Object catch (caught) {
            ignoredError('update_service.downloadAndInstall', caught);
          }
          _set(ZebUpdateState.error, e: ZebUpdateError.badFile);
          return;
        }
        if (await apk.exists()) await apk.delete();
        await part.rename(apk.path);
        have = true;
      }
      _set(ZebUpdateState.installing);
      final OpenResult r = await OpenFilex.open(
        apk.path,
        type: 'application/vnd.android.package-archive',
      );
      if (r.type == ResultType.permissionDenied) {
        _set(ZebUpdateState.needPermission);
      } else if (r.type == ResultType.done) {
        // The installer is on screen. The state goes back to "available" so Update now can be tapped again.
        _set(ZebUpdateState.available);
      } else {
        _set(ZebUpdateState.error, e: ZebUpdateError.failed);
      }
    } on FileSystemException {
      // Phone storage full or not writable: this is not a network problem.
      _set(ZebUpdateState.error, e: ZebUpdateError.failed);
    } on SocketException {
      _set(ZebUpdateState.error, e: ZebUpdateError.network);
    } on TimeoutException {
      _set(ZebUpdateState.error, e: ZebUpdateError.network);
    } on HandshakeException {
      _set(ZebUpdateState.error, e: ZebUpdateError.network);
    } on HttpException {
      _set(ZebUpdateState.error, e: ZebUpdateError.network);
    } on Object catch (_) {
      _set(ZebUpdateState.error, e: ZebUpdateError.failed);
    } finally {
      _busy = false;
    }
  }
}
