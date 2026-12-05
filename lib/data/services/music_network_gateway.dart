// =============================================================================
// ZEB Music Module — Guarded Network Gateway & Privacy Proof Counter
// Zero background network calls. Off by default. Only increments when user
// explicitly starts an Internet Radio stream or Cast session.
// =============================================================================

import 'package:flutter/foundation.dart';

class NetworkAuditRecord {
  final int timestampMs;
  final String purpose;
  final String destinationHost;

  const NetworkAuditRecord({
    required this.timestampMs,
    required this.purpose,
    required this.destinationHost,
  });
}

class MusicNetworkGateway extends ChangeNotifier {
  static final MusicNetworkGateway instance = MusicNetworkGateway();

  // ON by default (owner decision). Still only ever used for a stream the user starts.
  bool _internetRadioOptIn = true;
  int _networkRequestCount = 0;
  final List<NetworkAuditRecord> _records = <NetworkAuditRecord>[];

  bool get internetRadioOptIn => _internetRadioOptIn;
  int get networkRequestCount => _networkRequestCount;
  List<NetworkAuditRecord> get records =>
      List<NetworkAuditRecord>.unmodifiable(_records);

  void setInternetRadioOptIn(bool enabled) {
    _internetRadioOptIn = enabled;
    notifyListeners();
  }

  /// Validates and logs an explicit user-started stream or local LAN Cast.
  /// Throws StateError if user has not opted in for internet streams.
  Uri authorizeUserStream(String rawUrl) {
    if (!_internetRadioOptIn) {
      throw StateError(
        'Internet Radio is disabled. Enable it in Settings before playing remote URLs.',
      );
    }
    final Uri parsed = Uri.parse(rawUrl.trim());
    if (!parsed.hasScheme ||
        !(parsed.scheme == 'http' ||
            parsed.scheme == 'https' ||
            parsed.scheme == 'rtsp' ||
            parsed.scheme == 'rtmp' ||
            parsed.scheme == 'udp' ||
            parsed.scheme == 'srt')) {
      throw ArgumentError('Unsupported stream scheme: ${parsed.scheme}');
    }
    _networkRequestCount++;
    _records.insert(
      0,
      NetworkAuditRecord(
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        purpose: 'User-started stream playback',
        destinationHost: parsed.host.isEmpty ? rawUrl : parsed.host,
      ),
    );
    if (_records.length > 50) _records.removeLast();
    notifyListeners();
    return parsed;
  }

  void recordLocalCastSession(String deviceName) {
    _networkRequestCount++;
    _records.insert(
      0,
      NetworkAuditRecord(
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        purpose: 'Local LAN Chromecast handoff',
        destinationHost: deviceName,
      ),
    );
    if (_records.length > 50) _records.removeLast();
    notifyListeners();
  }
}
