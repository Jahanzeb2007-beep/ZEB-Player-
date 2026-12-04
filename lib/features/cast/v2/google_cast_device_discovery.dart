import 'dart:async';

/// Minimal boundary around the device-discovery API supplied by the host app.
abstract interface class GoogleCastDiscoveryTransport {
  Stream<List<GoogleCastDiscoveredDevice>> get deviceUpdates;
  Future<void> startDiscovery();
  Future<void> stopDiscovery();
}

class GoogleCastDiscoveredDevice {
  const GoogleCastDiscoveredDevice({
    required this.id,
    required this.name,
    this.model,
    this.ipAddress,
  });

  final String id;
  final String name;
  final String? model;
  final String? ipAddress;

  @override
  bool operator ==(Object other) =>
      other is GoogleCastDiscoveredDevice && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Keeps a de-duplicated, stable list of receivers reported by the SDK.
class GoogleCastDeviceDiscovery {
  GoogleCastDeviceDiscovery(this._transport) {
    _subscription = _transport.deviceUpdates.listen(_replaceDevices);
  }

  final GoogleCastDiscoveryTransport _transport;
  final _updates =
      StreamController<List<GoogleCastDiscoveredDevice>>.broadcast();
  StreamSubscription<List<GoogleCastDiscoveredDevice>>? _subscription;
  List<GoogleCastDiscoveredDevice> _devices = const [];
  bool _running = false;
  bool _disposed = false;

  List<GoogleCastDiscoveredDevice> get devices =>
      List.unmodifiable(_devices);
  Stream<List<GoogleCastDiscoveredDevice>> get updates => _updates.stream;
  bool get isDiscovering => _running;

  Future<void> start() async {
    _ensureAlive();
    if (_running) return;
    _running = true;
    try {
      await _transport.startDiscovery();
    } on Object catch (_) {
      _running = false;
      rethrow;
    }
  }

  Future<void> stop() async {
    if (_disposed || !_running) return;
    _running = false;
    await _transport.stopDiscovery();
  }

  void _replaceDevices(List<GoogleCastDiscoveredDevice> incoming) {
    if (_disposed) return;
    final byId = <String, GoogleCastDiscoveredDevice>{};
    for (final device in incoming) {
      if (device.id.trim().isEmpty || device.name.trim().isEmpty) continue;
      byId[device.id] = device;
    }
    final next = byId.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _devices = List.unmodifiable(next);
    if (!_updates.isClosed) _updates.add(devices);
  }

  void _ensureAlive() {
    if (_disposed) throw StateError('Device discovery is disposed');
  }

  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    await _subscription?.cancel();
    await _updates.close();
  }
}
