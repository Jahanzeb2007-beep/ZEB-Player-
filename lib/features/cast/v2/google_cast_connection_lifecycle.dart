import 'dart:async';

/// Minimal transport boundary. Adapt this to the app's existing Cast SDK.
abstract interface class GoogleCastConnectionTransport {
  Stream<GoogleCastConnectionEvent> get connectionEvents;
  Future<void> connect(String deviceId);
  Future<void> disconnect();
}

enum GoogleCastConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
  failed,
}

class GoogleCastConnectionEvent {
  const GoogleCastConnectionEvent(this.connected, {this.reason});

  final bool connected;
  final String? reason;
}

/// Coordinates connection state and bounded reconnect attempts.
///
/// This class deliberately does not depend on a specific Cast SDK. The host
/// app must provide a [GoogleCastConnectionTransport] adapter.
class GoogleCastConnectionLifecycle {
  GoogleCastConnectionLifecycle({
    required GoogleCastConnectionTransport transport,
    this.maxReconnectAttempts = 3,
    this.retryDelay = const Duration(seconds: 2),
  }) : _transport = transport {
    _subscription = _transport.connectionEvents.listen(_onConnectionEvent);
  }

  final GoogleCastConnectionTransport _transport;
  final int maxReconnectAttempts;
  final Duration retryDelay;

  final _states = StreamController<GoogleCastConnectionState>.broadcast();
  StreamSubscription<GoogleCastConnectionEvent>? _subscription;
  GoogleCastConnectionState _state = GoogleCastConnectionState.disconnected;
  String? _lastDeviceId;
  int _reconnectAttempts = 0;
  bool _closed = false;
  Timer? _retryTimer;

  GoogleCastConnectionState get state => _state;
  Stream<GoogleCastConnectionState> get states => _states.stream;
  int get reconnectAttempts => _reconnectAttempts;

  void _setState(GoogleCastConnectionState next) {
    if (_closed || next == _state) return;
    _state = next;
    if (!_states.isClosed) _states.add(next);
  }

  Future<void> connect(String deviceId) async {
    if (_closed) throw StateError('Connection lifecycle is closed');
    if (deviceId.trim().isEmpty) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Must not be empty');
    }
    _lastDeviceId = deviceId;
    _reconnectAttempts = 0;
    _retryTimer?.cancel();
    _setState(GoogleCastConnectionState.connecting);
    try {
      await _transport.connect(deviceId);
    } on Object catch (_) {
      _setState(GoogleCastConnectionState.failed);
      rethrow;
    }
  }

  Future<void> disconnect() async {
    _retryTimer?.cancel();
    _lastDeviceId = null;
    _reconnectAttempts = 0;
    try {
      await _transport.disconnect();
    } finally {
      _setState(GoogleCastConnectionState.disconnected);
    }
  }

  void _onConnectionEvent(GoogleCastConnectionEvent event) {
    if (_closed) return;
    if (event.connected) {
      _retryTimer?.cancel();
      _reconnectAttempts = 0;
      _setState(GoogleCastConnectionState.connected);
      return;
    }

    if (_lastDeviceId == null) {
      _setState(GoogleCastConnectionState.disconnected);
      return;
    }
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_closed || _lastDeviceId == null) return;
    if (_reconnectAttempts >= maxReconnectAttempts) {
      _setState(GoogleCastConnectionState.failed);
      return;
    }
    if (_retryTimer?.isActive ?? false) return;

    _setState(GoogleCastConnectionState.reconnecting);
    _reconnectAttempts++;
    _retryTimer = Timer(retryDelay, () async {
      final deviceId = _lastDeviceId;
      if (_closed || deviceId == null) return;
      try {
        await _transport.connect(deviceId);
      } on Object catch (_) {
        _scheduleReconnect();
      }
    });
  }

  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    _retryTimer?.cancel();
    await _subscription?.cancel();
    await _states.close();
  }
}
