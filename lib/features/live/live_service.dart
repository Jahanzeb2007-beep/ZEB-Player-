import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'live_channel.dart';
import 'live_verifier.dart';

/// Where the app reads the live list from. The live-hub robot rewrites this file every
/// 30 minutes, so the app never needs a new APK to show new channels.
class LiveConfig {
  LiveConfig._();

  static const String url =
      'https://raw.githubusercontent.com/Jahanzeb2007-beep/zeb-live-hub-/main/data/live_now.json';

  /// Bundled copy: shown on the very first start without internet.
  static const String fallbackAsset = 'assets/live/live_fallback.json';
  static const String cacheFile = 'live_now_cache.json';
  static const Duration timeout = Duration(seconds: 10);
  static const int maxBytes = 12 * 1024 * 1024;
}

/// Loads the live list fast: the saved copy is shown at once, then the fresh one replaces it.
class LiveController extends ChangeNotifier {
  LiveController();

  /// Kept in memory so leaving and re-opening the screen is instant.
  static LiveSnapshot? _memo;
  static DateTime? _memoFetchedAt;

  LiveSnapshot snapshot = LiveSnapshot.empty;
  bool loading = true;
  bool refreshing = false;
  bool offline = false;
  DateTime? fetchedAt;

  Set<String> favorites = <String>{};
  List<String> recents = <String>[];

  bool _disposed = false;

  /// The phone's country (for example "PK"), used to hide streams that are blocked there.
  String? get deviceCountry {
    final code = ui.PlatformDispatcher.instance.locale.countryCode;
    return (code == null || code.isEmpty) ? null : code.toUpperCase();
  }

  /// Channels that may be shown on this phone.
  List<LiveChannel> get channels {
    final cc = deviceCountry;
    return snapshot.channels
        .where((c) => c.visibleIn(cc))
        .toList(growable: false);
  }

  static String keyOf(LiveChannel c) => c.url.isNotEmpty ? c.url : c.id;

  bool isFavorite(LiveChannel c) => favorites.contains(keyOf(c));

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> start() async {
    await _loadPrefs();
    if (_memo != null) {
      snapshot = _memo!;
      fetchedAt = _memoFetchedAt;
      loading = false;
      _notify();
    } else {
      final cached = await _readCache();
      if (cached != null) {
        snapshot = cached;
        loading = false;
        _notify();
      }
    }
    final stale =
        fetchedAt == null ||
        DateTime.now().difference(fetchedAt!) > const Duration(minutes: 3);
    if (stale) await refresh();
    if (loading) {
      loading = false;
      _notify();
    }
  }

  Future<void> refresh() async {
    if (refreshing) return;
    refreshing = true;
    _notify();
    var fresh = await _fetch();
    // Ask the official YouTube Data API which streams are really live and playable here.
    if (fresh != null) fresh = await LiveVerifier.verify(fresh, deviceCountry);
    if (fresh != null) {
      snapshot = fresh;
      offline = false;
      fetchedAt = DateTime.now();
      _memo = fresh;
      _memoFetchedAt = fetchedAt;
    } else {
      offline = true;
      if (snapshot.channels.isEmpty) {
        final fallback = await _readAssetFallback();
        if (fallback != null) snapshot = fallback;
      }
    }
    refreshing = false;
    loading = false;
    _notify();
  }

  // ------------------------------------------------------------------ network
  Future<LiveSnapshot?> _fetch() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..autoUncompress = true;
    try {
      final bucket = DateTime.now().millisecondsSinceEpoch ~/ 60000;
      final uri = Uri.parse('${LiveConfig.url}?v=$bucket');
      final req = await client.getUrl(uri).timeout(LiveConfig.timeout);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final resp = await req.close().timeout(LiveConfig.timeout);
      if (resp.statusCode != 200) {
        await resp.drain<void>();
        return null;
      }
      if (resp.contentLength > LiveConfig.maxBytes) {
        await resp.drain<void>();
        return null;
      }
      final body = await resp
          .transform(utf8.decoder)
          .join()
          .timeout(LiveConfig.timeout);
      if (body.length > LiveConfig.maxBytes) return null;
      final parsed = LiveSnapshot.parse(jsonDecode(body));
      unawaited(_writeCache(body));
      return parsed;
    } on Object catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  // -------------------------------------------------------------------- cache
  Future<File?> _cacheFile() async {
    try {
      final dir = await getApplicationSupportDirectory();
      return File(
        '${dir.path}${Platform.pathSeparator}${LiveConfig.cacheFile}',
      );
    } on Object catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(String body) async {
    try {
      final f = await _cacheFile();
      if (f != null) await f.writeAsString(body, flush: true);
    } on Object catch (_) {
      // Not saving the copy only means a slower next start.
    }
  }

  Future<LiveSnapshot?> _readCache() async {
    try {
      final f = await _cacheFile();
      if (f == null || !f.existsSync()) return null;
      final snap = LiveSnapshot.parse(jsonDecode(await f.readAsString()));
      return snap.channels.isEmpty ? null : snap;
    } on Object catch (_) {
      return null;
    }
  }

  Future<LiveSnapshot?> _readAssetFallback() async {
    try {
      return LiveSnapshot.parse(
        jsonDecode(await rootBundle.loadString(LiveConfig.fallbackAsset)),
      );
    } on Object catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------- favourites / recent
  static const _favKey = 'live.fav.v1';
  static const _recentKey = 'live.recent.v1';

  Future<void> _loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      favorites = (p.getStringList(_favKey) ?? const <String>[]).toSet();
      recents = p.getStringList(_recentKey) ?? <String>[];
    } on Object catch (_) {
      favorites = <String>{};
      recents = <String>[];
    }
  }

  Future<void> toggleFavorite(LiveChannel c) async {
    final k = keyOf(c);
    if (!favorites.remove(k)) favorites.add(k);
    _notify();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_favKey, favorites.toList());
    } on Object catch (_) {
      // The star stays for this session even if saving fails.
    }
  }

  Future<void> markWatched(LiveChannel c) async {
    final k = keyOf(c);
    recents = [k, ...recents.where((e) => e != k)].take(12).toList();
    _notify();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_recentKey, recents);
    } on Object catch (_) {
      // Not saving history is harmless.
    }
  }

  List<LiveChannel> get favoriteChannels {
    final all = channels;
    return all
        .where((c) => favorites.contains(keyOf(c)))
        .toList(growable: false);
  }

  List<LiveChannel> get recentChannels {
    final byKey = {for (final c in channels) keyOf(c): c};
    return recents
        .map((k) => byKey[k])
        .whereType<LiveChannel>()
        .toList(growable: false);
  }
}
